# SimpleCov configuration for RSpec
if ENV['COVERAGE']
  require 'simplecov'
  SimpleCov.start 'rails' do
    add_filter '/spec/'
    add_filter '/config/'
    add_filter '/vendor/'
    add_filter '/app/channels/'
    add_filter '/app/jobs/'
    add_filter '/app/mailers/'
    minimum_coverage 70
  end
end
