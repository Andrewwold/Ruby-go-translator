class InstructionsController < ApplicationController
  def go
    @content = File.read(Rails.root.join('INSTRUCTIONS_GO.md'))
    @language = 'Go'
    render :show
  end

  def python
    @content = File.read(Rails.root.join('INSTRUCTIONS_PYTHON.md'))
    @language = 'Python'
    render :show
  end

  def swift
    @content = File.read(Rails.root.join('INSTRUCTIONS_SWIFT.md'))
    @language = 'Swift'
    render :show
  end

  def crystal
    @content = File.read(Rails.root.join('INSTRUCTIONS_CRYSTAL.md'))
    @language = 'Crystal'
    render :show
  end
end
