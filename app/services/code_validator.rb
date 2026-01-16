# Code Validator Service
# Validates syntax and runs linters on generated code

require 'open3'
require 'tempfile'

class CodeValidator
  class ValidationResult
    attr_reader :valid, :errors, :enhanced_errors, :warnings, :formatted_code, :lint_output

    def initialize(valid:, errors: [], enhanced_errors: [], warnings: [], formatted_code: nil, lint_output: nil)
      @valid = valid
      @errors = errors
      @enhanced_errors = enhanced_errors
      @warnings = warnings
      @formatted_code = formatted_code
      @lint_output = lint_output
    end

    def to_h
      {
        valid: @valid,
        errors: @errors,
        enhanced_errors: @enhanced_errors,
        warnings: @warnings,
        formatted_code: @formatted_code,
        lint_output: @lint_output
      }
    end
  end

  def self.validate(code, language)
    new.validate(code, language)
  end

  def validate(code, language)
    result = case language.to_s.downcase
    when 'go', 'golang'
      validate_go(code)
    when 'python', 'py'
      validate_python(code)
    when 'swift'
      validate_swift(code)
    when 'crystal'
      validate_crystal(code)
    else
      ValidationResult.new(valid: true, warnings: ["No validator available for #{language}"])
    end

    # Enhance errors with line numbers, suggestions, and documentation links
    enhanced_errors = result.errors.map { |error| ErrorEnhancer.enhance_error(error, language) }
    
    ValidationResult.new(
      valid: result.valid,
      errors: result.errors,
      enhanced_errors: enhanced_errors,
      warnings: result.warnings,
      formatted_code: result.formatted_code,
      lint_output: result.lint_output
    )
  end

  private

  def validate_go(code)
    errors = []
    warnings = []
    formatted_code = nil
    lint_output = nil

    # Check if gofmt is available
    unless command_available?('gofmt')
      warnings << "gofmt not found - install Go to format code"
      return ValidationResult.new(valid: true, warnings: warnings)
    end

    # Write code to temp file
    Tempfile.create(['go_code', '.go']) do |f|
      f.write(code)
      f.flush

      # Run gofmt to format and check syntax
      stdout, stderr, status = Open3.capture3("gofmt -e #{f.path}")
      
      if status.success?
        formatted_code = stdout
        # Check if formatted code differs from original (indicates formatting issues)
        if formatted_code != code
          warnings << "Code formatting differs from gofmt standard"
        end
      else
        errors << "Syntax error: #{stderr.strip}"
        formatted_code = code # Return original if formatting fails
      end

      # Run go vet for additional checks (if available)
      if command_available?('go')
        vet_stdout, vet_stderr, vet_status = Open3.capture3("go vet #{f.path} 2>&1", chdir: File.dirname(f.path))
        unless vet_status.success?
          warnings << "go vet warnings: #{vet_stderr.strip}" unless vet_stderr.strip.empty?
        end
        lint_output = vet_stderr unless vet_stderr.strip.empty?
      end
    end

    ValidationResult.new(
      valid: errors.empty?,
      errors: errors,
      warnings: warnings,
      formatted_code: formatted_code,
      lint_output: lint_output
    )
  rescue => e
    ValidationResult.new(valid: false, errors: ["Validation error: #{e.message}"])
  end

  def validate_python(code)
    errors = []
    warnings = []
    formatted_code = nil
    lint_output = nil

    # Check if python3 is available
    unless command_available?('python3')
      warnings << "python3 not found - cannot validate syntax"
      return ValidationResult.new(valid: true, warnings: warnings)
    end

    # Write code to temp file
    Tempfile.create(['python_code', '.py']) do |f|
      f.write(code)
      f.flush

      # Check syntax with python3 -m py_compile
      stdout, stderr, status = Open3.capture3("python3 -m py_compile #{f.path} 2>&1")
      
      unless status.success?
        errors << "Syntax error: #{stderr.strip}"
      end

      # Try to format with black (if available)
      if command_available?('black')
        black_stdout, black_stderr, black_status = Open3.capture3("black --check --diff #{f.path} 2>&1")
        if black_status.success?
          # Extract formatted code from diff if available
          if black_stdout.include?('---') && black_stdout.include?('+++')
            # Parse diff to get formatted version
            warnings << "Code formatting differs from black standard"
          end
        else
          # Try to format it
          format_stdout, format_stderr, format_status = Open3.capture3("black #{f.path} 2>&1")
          if format_status.success?
            formatted_code = File.read(f.path)
          end
        end
        lint_output = black_stderr unless black_stderr.strip.empty?
      else
        warnings << "black not found - install with: pip install black"
      end

      # Run pylint for additional checks (if available)
      if command_available?('pylint')
        lint_stdout, lint_stderr, lint_status = Open3.capture3("pylint --errors-only #{f.path} 2>&1")
        unless lint_stdout.strip.empty?
          warnings << "pylint issues detected"
          lint_output = (lint_output || "") + "\n" + lint_stdout unless lint_stdout.strip.empty?
        end
      end
    end

    ValidationResult.new(
      valid: errors.empty?,
      errors: errors,
      warnings: warnings,
      formatted_code: formatted_code,
      lint_output: lint_output
    )
  rescue => e
    ValidationResult.new(valid: false, errors: ["Validation error: #{e.message}"])
  end

  def validate_swift(code)
    errors = []
    warnings = []
    formatted_code = nil
    lint_output = nil

    # Check if swift is available
    unless command_available?('swift')
      warnings << "swift not found - cannot validate syntax"
      return ValidationResult.new(valid: true, warnings: warnings)
    end

    # Write code to temp file
    Tempfile.create(['swift_code', '.swift']) do |f|
      f.write(code)
      f.flush

      # Check syntax with swiftc (compiler)
      stdout, stderr, status = Open3.capture3("swiftc -parse #{f.path} 2>&1")
      
      unless status.success?
        errors << "Syntax error: #{stderr.strip}"
      end

      # Try to format with swift-format (if available)
      if command_available?('swift-format')
        format_stdout, format_stderr, format_status = Open3.capture3("swift-format format #{f.path} 2>&1")
        if format_status.success?
          formatted_code = File.read(f.path)
        else
          warnings << "swift-format error: #{format_stderr.strip}" unless format_stderr.strip.empty?
        end
        lint_output = format_stderr unless format_stderr.strip.empty?
      else
        warnings << "swift-format not found - install with: brew install swift-format"
      end
    end

    ValidationResult.new(
      valid: errors.empty?,
      errors: errors,
      warnings: warnings,
      formatted_code: formatted_code,
      lint_output: lint_output
    )
  rescue => e
    ValidationResult.new(valid: false, errors: ["Validation error: #{e.message}"])
  end

  def validate_crystal(code)
    errors = []
    warnings = []
    formatted_code = nil
    lint_output = nil

    # Check if crystal is available
    unless command_available?('crystal')
      warnings << "crystal not found - cannot validate syntax"
      return ValidationResult.new(valid: true, warnings: warnings)
    end

    # Write code to temp file
    Tempfile.create(['crystal_code', '.cr']) do |f|
      f.write(code)
      f.flush

      # Check syntax with crystal tool format
      stdout, stderr, status = Open3.capture3("crystal tool format --check #{f.path} 2>&1")
      
      if status.success?
        # Code is properly formatted
      else
        # Try to format it
        format_stdout, format_stderr, format_status = Open3.capture3("crystal tool format #{f.path} 2>&1")
        if format_status.success?
          formatted_code = File.read(f.path)
          warnings << "Code formatting differs from crystal standard"
        else
          warnings << "Formatting check failed: #{stderr.strip}" unless stderr.strip.empty?
        end
      end

      # Check syntax with crystal build
      build_stdout, build_stderr, build_status = Open3.capture3("crystal build --no-codegen #{f.path} 2>&1")
      unless build_status.success?
        # Extract meaningful error messages
        error_lines = build_stderr.split("\n").select { |line| line.include?("Error") || line.include?("error") }
        if error_lines.any?
          errors << "Syntax errors detected: #{error_lines.first(3).join('; ')}"
        end
      end

      lint_output = build_stderr unless build_stderr.strip.empty?
    end

    ValidationResult.new(
      valid: errors.empty?,
      errors: errors,
      warnings: warnings,
      formatted_code: formatted_code,
      lint_output: lint_output
    )
  rescue => e
    ValidationResult.new(valid: false, errors: ["Validation error: #{e.message}"])
  end

  def command_available?(command)
    system("which #{command} > /dev/null 2>&1")
  end

  # Generate warnings for potential issues in translated code
  def self.generate_warnings(code, language)
    warnings = []

    case language.to_s.downcase
    when 'go', 'golang'
      warnings += go_warnings(code)
    when 'python', 'py'
      warnings += python_warnings(code)
    when 'swift'
      warnings += swift_warnings(code)
    when 'crystal'
      warnings += crystal_warnings(code)
    end

    warnings
  end

  def self.go_warnings(code)
    warnings = []

    # Check for common issues
    warnings << "Missing error handling - consider adding error checks" if code.include?('recover()') && !code.include?('if err != nil')
    warnings << "Using interface{} - consider using specific types" if code.include?('interface{}')
    warnings << "Missing package declaration" unless code.include?('package ')
    warnings << "Missing main function" if code.include?('package main') && !code.include?('func main()')

    warnings
  end

  def self.python_warnings(code)
    warnings = []

    # Check for common issues
    warnings << "Using bare except - consider specifying exception types" if code.match(/except\s*:/)
    warnings << "Missing type hints - consider adding type annotations" if code.include?('def ') && !code.include?('->')
    warnings << "Using print() - consider using logging for production" if code.include?('print(') && !code.include?('import logging')
    warnings << "Missing docstrings" if code.include?('def ') && !code.match(/""".*"""/)

    warnings
  end

  def self.swift_warnings(code)
    warnings = []

    # Check for common issues
    warnings << "Using Any type - consider using specific types" if code.include?(': Any')
    warnings << "Missing error handling in catch blocks" if code.include?('catch') && !code.include?('error')
    warnings << "Missing Foundation import" if code.include?('print(') && !code.include?('import Foundation')

    warnings
  end

  def self.crystal_warnings(code)
    warnings = []

    # Check for common issues
    warnings << "Missing type annotations - consider adding explicit types" if code.include?('def ') && !code.match(/def\s+\w+.*:\s*\w+/)
    warnings << "Using puts - consider using Logger for production" if code.include?('puts') && !code.include?('require "logger"')

    warnings
  end
end
