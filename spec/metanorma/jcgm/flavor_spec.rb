# frozen_string_literal: true

require "spec_helper"
require "metanorma-taste"

RSpec.describe "the JCGM direct flavor" do
  let(:flavor) { Metanorma::Core::Flavors.find(:jcgm) }
  let(:processor) { Metanorma::Registry.instance.find_processor(:jcgm) }

  it "is registered as a direct flavor with its own model root and processor" do
    expect(flavor).not_to be_nil
    expect(flavor.taste?).to be(false)
    expect(flavor.model_root_class).to eq(Metanorma::Jcgm::Document::Root)
    expect(flavor.processor).to eq(Metanorma::Jcgm::Processor)
    expect(flavor.publisher_abbr).to eq("JCGM")
  end

  it "has its own processor registered" do
    expect(processor).to be_a(Metanorma::Jcgm::Processor)
  end

  it "loads its flavor data from the gem's own data directory" do
    data = processor.flavor_data
    expect(data).to be_a(Metanorma::Taste::Base)
    expect(data.directory).to end_with(File.join("data", "jcgm"))
    expect(Metanorma::Jcgm::FlavorData.publisher_abbr).to eq("JCGM")
  end

  it "applies the flavor's input header overrides from config.yaml" do
    attrs = [":doctype: guide", ":title: Guide"]
    options = {}
    expect(processor.process_input_adoc_overrides(attrs, options)).to be(true)
    expect(attrs).to include(":publisher_abbr: JCGM")
    expect(attrs.join("\n")).to include(":number-authority: iso-80000-1")
    expect(attrs.join("\n"))
      .to include(File.join("data", "jcgm", "logo-jcgm.svg"))
  end

  it "leaves the publisher name to the per-language organization_name_long" do
    attrs = [":doctype: guide", ":language: fr"]
    processor.process_input_adoc_overrides(attrs, {})
    expect(attrs.grep(/\A:publisher:/)).to be_empty
  end

  it "resolves the flavor theme home from the gem's data directory" do
    theme = Metanorma::Html::Theme.load("jcgm")
    expect(theme.theme_dir).to eq(Metanorma::Jcgm::DATA_DIR)
    expect(Metanorma::Html::Theme.single_theme_dirs)
      .to include(Metanorma::Jcgm::DATA_DIR)
  end
end
