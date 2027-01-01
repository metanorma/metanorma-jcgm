# frozen_string_literal: true

require "metanorma-jcgm"
require "metanorma/core/document_html_converter"
require "tmpdir"

RSpec.describe Metanorma::Jcgm::Document::Metadata::AbstractTitle do
  def formula(math, source = nil)
    alternative = "<asciimath>#{source}</asciimath>" if source
    '<stem type="MathML"><math xmlns="http://www.w3.org/1998/Math/MathML">' \
      "#{math}</math>#{alternative}</stem>"
  end

  def temperature(number, unit)
    formula("<mn>#{number}</mn><mo>&#x2062;</mo><mi>#{unit}</mi>",
            %(#{number} "unitsml(#{unit})"))
  end

  def render_html(title)
    xml = <<~XML
      <metanorma xmlns="https://www.metanorma.org/ns/standoc" type="presentation" flavor="jcgm">
        <bibdata type="standard">
          <title language="en" type="title-main">#{title}</title>
          <language current="true">en</language>
        </bibdata>
        <sections>
          <clause id="scope">
            <fmt-title>Scope</fmt-title>
            <p id="measurement">Measure <em>temperature</em> at #{temperature('1', 'K')}.</p>
          </clause>
        </sections>
      </metanorma>
    XML
    Metanorma::Core::DocumentHtmlConverter.new(:jcgm)
      .convert("document.presentation.xml", xml, true)
  end

  def expect_title(html, title, header: title)
    expect(html[%r{<h1 class="cover-title">(.*?)</h1>}m, 1]).to eq(title)
    expect(html[%r{<title>(.*?)</title>}m, 1]).to eq(title)
    expect(html[%r{id="header-doc-title">(.*?)</span>}m, 1]).to eq(header)
  end

  let(:scale) do
    "Low Temperature Scale from #{temperature('0.9', 'mK')} " \
      "to #{temperature('1', 'K')}, PLTS-2000"
  end

  def frequency
    formula("<mi>f</mi><mo>≈</mo><mn>1267</mn><mo>&#x2062;</mo><mi>THz</mi>",
            'f ~~ 1267 "unitsml(THz)"')
  end

  it "keeps both BIPM temperatures in order in all three title locations" do
    expect_title(render_html(scale),
                 "Low Temperature Scale from 0.9 mK to 1 K, PLTS-2000")
  end

  it "keeps both temperatures when the shared header shortens the full title" do
    html = render_html("The Provisional #{scale}")
    title = "The Provisional Low Temperature Scale from 0.9 mK to 1 K,"
    expect_title(html, "#{title} PLTS-2000", header: "#{title}...")
  end

  it "keeps the fraction bar between numeric operands" do
    ratio = formula("<mfrac><mn>1</mn><mn>273.16</mn></mfrac>", "1/273.16")
    expect_title(render_html("Defined as #{ratio} of it"),
                 "Defined as 1/273.16 of it")
  end

  it "keeps the fraction bar when only MathML is available" do
    ratio = formula("<mfrac><mn>1</mn><mn>273.16</mn></mfrac>")
    expect_title(render_html("Defined as #{ratio} of it"),
                 "Defined as (1)/(273.16) of it")
  end

  it "keeps the source grouping of a compound subscript" do
    index = "<mrow><mi>i</mi><mo>+</mo><mn>1</mn></mrow>"
    term = formula("<msub><mi>x</mi>#{index}</msub>", "x_(i+1)")
    expect_title(render_html("Term #{term}"), "Term x_(i+1)")
  end

  it "groups a compound subscript when only MathML is available" do
    index = "<mrow><mi>i</mi><mo>+</mo><mn>1</mn></mrow>"
    term = formula("<msub><mi>x</mi>#{index}</msub>")
    expect_title(render_html("Term #{term}"), "Term x_(i + 1)")
  end

  it "keeps a negative exponent attached to its base" do
    power = formula("<msup><mn>10</mn><mrow><mo>−</mo><mn>9</mn></mrow></msup>",
                    "10^(-9)")
    expect_title(render_html("Defined as #{power} of it"),
                 "Defined as 10^(-9) of it")
  end

  it "keeps a nested root without exposing the other formula's source" do
    symbol = formula("<msub><mi>M</mi><mi>r</mi></msub>", "ii(M)_r")
    root = formula("<mstyle><mrow><msqrt><mn>2</mn></msqrt></mrow></mstyle>",
                   "sqrt(2)")
    html = render_html("Multiply #{symbol} by #{root}")
    expect_title(html, "Multiply Mr by sqrt(2)")
  end

  def indexed_symbol(base, index)
    formula(<<~XML, "ii(#{base})_#{index}")
      <mstyle displaystyle="false">
        <msub>
          <mstyle mathvariant="italic"><mi>#{base}</mi></mstyle>
          <mi>#{index}</mi>
        </msub>
      </mstyle>
    XML
  end

  it "reads the two WPN-238 symbols from indented MathML in order" do
    symbols = [indexed_symbol("M", "r"), indexed_symbol("B", "j")]
    text = symbols.join(" and ")
    html = render_html("The relation between the numbers #{text}")
    expect_title(html, "The relation between the numbers Mr and Bj")
  end

  it "keeps the subscript next to the chemical symbol in Rapport 2019/04" do
    symbol = formula("<msub>\n  <mi>d</mi>\n  <mn>6</mn>\n</msub>", "d_6")
    html = render_html("Sulfonic acid-#{symbol} [ISRD-07]")
    expect_title(html, "Sulfonic acid-d6 [ISRD-07]")
  end

  it "shows the wavelength and unit without AsciiMath commands" do
    math = "<mrow><mi>λ</mi></mrow><mo>≈</mo><mn>515</mn>" \
           "<mo>&#x2062;</mo><mi>nm</mi>"
    wavelength = formula(math, 'ii(lambda) ~~ 515 "unitsml(nm)"')
    expect_title(render_html("Iodine (#{wavelength})"), "Iodine (λ≈515 nm)")
  end

  it "reads the isotope and frequency once without source markup" do
    isotope = formula("<msup><mtext/><mn>1</mn></msup><mtext>H</mtext>",
                      '""^{1} "H"')
    html = render_html("Hydrogen #{isotope} Atom (#{frequency})")
    expect_title(html, "Hydrogen 1H Atom (f≈1267 THz)")
  end

  context "with multiple title parts" do
    let(:multipart) do
      Metanorma::Jcgm::Document::Metadata::IsoBibliographicItem.from_xml(<<~XML)
        <bibdata>
          <title language="en" type="title-intro">Guide</title>
          <title language="en" type="title-main">Temperature</title>
          <title language="en" type="title-part-prefix">Part&#160;2:</title>
          <title language="en" type="title-part">At #{temperature('1', 'K')}</title>
        </bibdata>
      XML
    end

    let(:numbers) do
      symbol = formula("<msub><mi>M</mi><mi>r</mi></msub>", "ii(M)_r")
      Metanorma::Jcgm::Document::Metadata::IsoBibliographicItem.from_xml(<<~XML)
        <bibdata>
          <title language="en" type="title-main">Numbers</title>
          <title language="en" type="title-part">#{symbol} and <stem><asciimath>x</asciimath></stem></title>
        </bibdata>
      XML
    end

    it "joins rendered and source-only stems", :aggregate_failures do
      renderer = Metanorma::Html::StandardRenderer.new
      expect(renderer.extract_display_title(numbers))
        .to eq("Numbers — Mr and x")
      expect(numbers.title_for("en").to_s).to eq("Numbers — Mr and x")
      expect(numbers.to_xml).to include("ii(M)_r")
    end

    it "keeps part separators and prefixes", :aggregate_failures do
      renderer = Metanorma::Html::StandardRenderer.new
      expect(renderer.extract_display_title(multipart))
        .to eq("Guide — Temperature — Part 2: At 1 K")
      expect(multipart.title_for("en").to_s)
        .to eq("Guide — Temperature — Part\u00a02: At 1 K")
    end
  end

  it "keeps inline text in reading order" do
    html = render_html("The <em>mise</em> en pratique of " \
                       "x<sup>2</sup> and H<sub>2</sub>O")
    expect_title(html, "The mise en pratique of x2 and H2O")
  end

  context "with an inherited ISO theme" do
    let(:theme) { Metanorma::Html::Theme }
    let(:headings) { ".main-section h2 { font-size: 1.15625em; }" }
    let(:notes) { ".main-section .note-block { border: 0; }" }
    let(:cover) { ".title-section h1.cover-title { color: #fff; }" }

    # The ISO gem supplies custom.css and the bundled theme uses extra_css.
    def with_iso_theme
      Dir.mktmpdir do |dir|
        iso = File.join(dir, "iso")
        Dir.mkdir(iso)
        config = { "extra_css" => headings }
        File.write(File.join(iso, "theme.yaml"), config.to_yaml)
        File.write(File.join(iso, "custom.css"), notes)
        register_theme(iso)
        yield File.join(iso, "custom.css")
      end
    end

    def register_theme(iso)
      dirs = [iso, *theme.single_theme_dirs]
      allow(theme).to receive(:single_theme_dirs).and_return(dirs)
    end

    def expect_guide_styles
      plain = render_html("Guide")
      mixed = render_html("Guide at #{temperature('0.9', 'mK')}")
      expect([plain, mixed]).to all(include(headings, notes, cover))
      expect_title(plain, "Guide")
      expect_title(mixed, "Guide at 0.9 mK")
    end

    it "keeps the sepia cover and ISO body styles", :aggregate_failures do
      with_iso_theme do |path|
        expect(theme.load(:jcgm).theme_css_path).to eq(path)
        expect_guide_styles
      end
    end
  end

  context "with a JCGM guide" do
    let(:guide) { "Guide to the expression of uncertainty in measurement" }
    let(:plain) { render_html(guide) }
    let(:mixed) { render_html("#{guide} at #{temperature('1', 'K')}") }

    def scope(html)
      html[%r{<div id="scope">.*?</div>}m]
    end

    def expect_measurement(body)
      expect(body).to include("<h2>Scope</h2>", "Measure <em>temperature</em>",
                              "<math", "<mn>1</mn>", "<mi>K</mi>")
    end

    it "preserves the plain title and body", :aggregate_failures do
      expect_title(plain, guide)
      expect_measurement(scope(plain))
      expect([scope(render_html(scale)), scope(mixed)]).to all(eq(scope(plain)))
      expect_title(mixed, "#{guide} at 1 K")
    end
  end

  describe "serialization" do
    let(:json) do
      { "_type" => "title-main", "language" => "en", "value" => "Guide & more" }
    end

    let(:fields) { json.merge("format" => "text/plain", "semx_id" => "t1") }

    def parse_title(text)
      item = Metanorma::Jcgm::Document::Metadata::IsoBibliographicItem
      bibdata = item.from_xml(<<~XML)
        <bibdata>
          <title type="title-main" language="en" format="text/plain" semx-id="t1">#{text}</title>
        </bibdata>
      XML
      bibdata.titles.items.first
    end

    def expect_title_fields(title)
      expect(JSON.parse(title.to_json)).to eq(json)
      expect([YAML.safe_load(title.to_yaml), title.to_hash]).to all(eq(fields))
    end

    def expect_title_round_trip(title)
      expect_title_fields(title)
      copies = [described_class.from_json(title.to_json),
                described_class.from_yaml(title.to_yaml),
                described_class.from_hash(title.to_hash)]
      expect(copies).to all(have_attributes(value: "Guide & more"))
    end

    it "round-trips plain and emphasized titles in JSON, YAML and hashes" do
      expect_title_round_trip(parse_title("Guide &amp; more"))
      expect_title_round_trip(parse_title("Guide &amp; <em>more</em>"))
    end
  end
end
