require "spec_helper"

RSpec.describe Metanorma::Jcgm::Processor do
  registry = Metanorma::Registry.instance
  registry.register(Metanorma::Jcgm::Processor)

  let(:processor) { registry.find_processor(:jcgm) }

  it "registers against metanorma" do
    expect(processor).not_to be nil
  end

  it "registers output formats against metanorma" do
    expected = "[[:html, \"html\"], [:pdf, \"pdf\"], " \
               "[:presentation, \"presentation.xml\"], [:rxl, \"rxl\"], [:xml, \"xml\"]]"
    expect(processor.output_formats.sort.to_s).to eq(expected)
  end

  it "registers version against metanorma" do
    expect(processor.version.to_s).to match(%r{^Metanorma::Jcgm })
  end
end
