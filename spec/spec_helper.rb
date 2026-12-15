require "simplecov"
SimpleCov.start do
  add_filter "/spec/"
end

require "bundler/setup"
require "moxml"
Moxml.configure { |c| c.adapter = :nokogiri }
require "metanorma-jcgm"
require "metanorma/jcgm"
require "rspec/matchers"
require "canon/rspec_matchers"
require "canon"

Canon::Config.instance.profile = :metanorma

RSpec.configure do |config|
  config.example_status_persistence_file_path = ".rspec_status"
  config.disable_monkey_patching!

  config.expect_with :rspec do |c|
    c.syntax = :expect
  end

  config.around do |example|
    Dir.mktmpdir("rspec-") do |dir|
      Dir.chdir(dir) { example.run }
    end
  end
end

OPTIONS = [{ backend: :jcgm, header_footer: true }].freeze

def presxml_options
  { semanticxmlinsert: "false" }
end
