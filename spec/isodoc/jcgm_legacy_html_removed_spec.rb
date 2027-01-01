require "spec_helper"

# Port of the JCGM flavor to the Metanorma presentation namespaces
# (metanorma/mxg #66): the legacy lib/isodoc tree is deleted, the flavor
# loads without Asciidoctor or IsoDoc, and its processor registers.
RSpec.describe "JCGM flavor port" do
  let(:root) { File.expand_path("../..", __dir__) }

  it "deletes the legacy lib/isodoc tree and HTML assets" do
    expect(File.exist?(File.join(root, "lib/isodoc"))).to be(false)
    expect(Dir.glob(File.join(root, "lib/isodoc/**/*"))).to be_empty
  end

  it "relocates the i18n tables, XSL and presentation SVG marks" do
    %w(i18n-en.yaml i18n-fr.yaml).each do |file|
      expect(File.file?(File.join(root, "lib/metanorma/jcgm/i18n", file)))
        .to be(true), file
    end
    expect(File.file?(File.join(root, "lib/metanorma/jcgm/xsl",
                                "jcgm.standard.xsl"))).to be(true)
    expect(File.file?(File.join(root, "lib/metanorma/jcgm/assets/logo",
                                "bipm-logo_jcgm.svg"))).to be(true)
    expect(File.file?(File.join(root, "lib/metanorma/jcgm/assets/si-aspect",
                                "si-circle-units_full.svg"))).to be(true)
    expect(File.file?(File.join(root, "lib/metanorma/jcgm/presentation.rb")))
      .to be(true)
  end

  it "loads without Asciidoctor or IsoDoc and registers its processor" do
    expect(defined?(Asciidoctor)).to be_nil
    expect(defined?(IsoDoc)).to be_nil
    expect(Metanorma::Registry.instance.find_processor(:jcgm))
      .to be_a(Metanorma::Jcgm::Processor)
    expect(Metanorma::Jcgm::Presentation::XMLConvert.ancestors)
      .to include(Metanorma::Generic::PresentationXMLConvert)
    expect(Metanorma::Jcgm::PdfConvert.ancestors)
      .to include(Metanorma::Generic::PdfConvert)
    expect(Metanorma::Jcgm::I18n.ancestors)
      .to include(Metanorma::Generic::I18n)
    expect(Metanorma::Jcgm::Presentation::Xref.ancestors)
      .to include(Metanorma::Presentation::Xref)
  end

  it "resolves its i18n labels from the relocated tables" do
    labels = Metanorma::Jcgm::I18n.new("en", "Latn").get
    expect(labels["clause_jcgm"]).to eq("Clause")
    expect(labels["level2_ancillary"]).to eq("Annex")
    expect(Metanorma::Jcgm.configuration.i18nyaml["en"])
      .to end_with("lib/metanorma/jcgm/i18n/i18n-en.yaml")
  end

  it "leaves no legacy IsoDoc or Asciidoctor require in lib or config" do
    hits = (Dir.glob(File.join(root, "lib/**/*.rb")) +
      [File.join(root, "metanorma-jcgm.gemspec"),
       File.join(root, "Rakefile"), File.join(root, "metanorma.yml")]).select do |f|
      File.read(f, encoding: "UTF-8").match?(
        /require ["'](?:isodoc|asciidoctor)|isodoc\/jcgm|add_dependency "asciidoctor"/,
      )
    end
    expect(hits).to be_empty
  end

  it "contains no Nokogiri dependency or reference" do
    files = Dir.glob(File.join(root, "lib/**/*.{rb,rng}")) +
      [File.join(root, "metanorma-jcgm.gemspec"),
       File.join(root, "Rakefile"), File.join(root, "metanorma.yml")]
    expect(files.select { |f| File.read(f, encoding: "UTF-8").match?(/nokogiri/i) })
      .to be_empty
    specs = Dir.glob(File.join(root, "spec/**/*.rb")).reject do |f|
      f.end_with?("jcgm_legacy_html_removed_spec.rb")
    end
    expect(specs.select { |f| File.read(f, encoding: "UTF-8").match?(/nokogiri/i) })
      .to be_empty
  end

  it "drops the asciidoctor and nokogiri dependencies from the gemspec" do
    spec = Gem::Specification.load(File.join(root, "metanorma-jcgm.gemspec"))
    expect(spec.dependencies.map(&:name))
      .not_to include("asciidoctor", "nokogiri")
  end
end
