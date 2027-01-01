# frozen_string_literal: true

require "metanorma-jcgm"
require "metanorma/core/document_html_converter"
require "tmpdir"

RSpec.describe "JCGM HTML document titles" do
  def formula(math, source)
    '<stem type="MathML"><math xmlns="http://www.w3.org/1998/Math/MathML">' \
      "#{math}</math><asciimath>#{source}</asciimath></stem>"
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
            <p id="measurement">Measure <em>temperature</em> at #{temperature("1", "K")}.</p>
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
    "Low Temperature Scale from #{temperature('0.9', 'mK')} to #{temperature('1', 'K')}, PLTS-2000"
  end

  it "reads each BIPM temperature once and in order in all three title locations" do
    expect_title(render_html(scale),
                 "Low Temperature Scale from 0.9 mK to 1 K, PLTS-2000")
  end

  it "keeps both temperatures when the shared header shortens the full title" do
    html = render_html("The Provisional #{scale}")
    expect_title(html, "The Provisional Low Temperature Scale from 0.9 mK to 1 K, PLTS-2000",
                 header: "The Provisional Low Temperature Scale from 0.9 mK to 1 K,...")
  end

  it "keeps the fraction bar between numeric operands" do
    ratio = formula("<mfrac><mn>1</mn><mn>273.16</mn></mfrac>", "1/273.16")
    expect_title(render_html("Defined as #{ratio} of it"), "Defined as 1/273.16 of it")
  end

  it "keeps a negative exponent attached to its base" do
    power = formula("<msup><mn>10</mn><mrow><mo>−</mo><mn>9</mn></mrow></msup>",
                    "10^(-9)")
    expect_title(render_html("Defined as #{power} of it"), "Defined as 10^(-9) of it")
  end

  it "keeps a nested root without exposing the other formula's source" do
    symbol = formula("<msub><mi>M</mi><mi>r</mi></msub>", "ii(M)_r")
    root = formula("<mstyle><mrow><msqrt><mn>2</mn></msqrt></mrow></mstyle>", "sqrt(2)")
    html = render_html("Multiply #{symbol} by #{root}")
    expect_title(html, "Multiply Mr by sqrt(2)")
  end

  it "reads the two WPN-238 symbols from indented MathML in order" do
    symbols = [%w[M r], %w[B j]].map do |base, index|
      formula(<<~XML, "ii(#{base})_#{index}")
        <mstyle displaystyle="false">
          <msub>
            <mstyle mathvariant="italic"><mi>#{base}</mi></mstyle>
            <mi>#{index}</mi>
          </msub>
        </mstyle>
      XML
    end
    html = render_html("The relation between the numbers #{symbols.join(' and ')}")
    expect_title(html, "The relation between the numbers Mr and Bj")
  end

  it "keeps the subscript next to the chemical symbol in Rapport 2019/04" do
    symbol = formula("<msub>\n  <mi>d</mi>\n  <mn>6</mn>\n</msub>", "d_6")
    html = render_html("Sulfonic acid-#{symbol} [ISRD-07]")
    expect_title(html, "Sulfonic acid-d6 [ISRD-07]")
  end

  it "shows the wavelength and unit without AsciiMath commands" do
    wavelength = formula("<mrow><mi>λ</mi></mrow><mo>≈</mo><mn>515</mn>" \
                         "<mo>&#x2062;</mo><mi>nm</mi>", 'ii(lambda) ~~ 515 "unitsml(nm)"')
    expect_title(render_html("Iodine (#{wavelength})"), "Iodine (λ≈515 nm)")
  end

  it "reads the isotope and frequency once without source markup" do
    isotope = formula('<msup><mtext/><mn>1</mn></msup><mtext>H</mtext>', '""^{1} "H"')
    frequency = formula("<mi>f</mi><mo>≈</mo><mn>1267</mn><mo>&#x2062;</mo><mi>THz</mi>",
                        'f ~~ 1267 "unitsml(THz)"')
    html = render_html("Hydrogen #{isotope} Atom (#{frequency})")
    expect_title(html, "Hydrogen 1H Atom (f≈1267 THz)")
  end

  it "uses the same displayed formula in joined titles and retains source-only stems" do
    symbol = formula("<msub><mi>M</mi><mi>r</mi></msub>", "ii(M)_r")
    bibdata = Metanorma::Jcgm::Document::Metadata::IsoBibliographicItem.from_xml(<<~XML)
      <bibdata>
        <title language="en" type="title-main">Numbers</title>
        <title language="en" type="title-part">#{symbol} and <stem><asciimath>x</asciimath></stem></title>
      </bibdata>
    XML
    expect(Metanorma::Html::StandardRenderer.new.extract_display_title(bibdata))
      .to eq("Numbers — Mr and x")
    expect(bibdata.title_for("en").to_s).to eq("Numbers — Mr and x")
    expect(bibdata.to_xml).to include("ii(M)_r")
  end

  it "keeps the separator and prefix before a part containing a formula" do
    bibdata = Metanorma::Jcgm::Document::Metadata::IsoBibliographicItem.from_xml(<<~XML)
      <bibdata>
        <title language="en" type="title-intro">Guide</title>
        <title language="en" type="title-main">Temperature</title>
        <title language="en" type="title-part-prefix">Part&#160;2:</title>
        <title language="en" type="title-part">At #{temperature("1", "K")}</title>
      </bibdata>
    XML
    renderer = Metanorma::Html::StandardRenderer.new
    expect(renderer.extract_display_title(bibdata))
      .to eq("Guide — Temperature — Part 2: At 1 K")
    expect(bibdata.title_for("en").to_s)
      .to eq("Guide — Temperature — Part\u00a02: At 1 K")
  end

  it "keeps inline text in reading order" do
    html = render_html("The <em>mise</em> en pratique of x<sup>2</sup> and H<sub>2</sub>O")
    expect_title(html, "The mise en pratique of x2 and H2O")
  end

  it "keeps the sepia cover and inherited ISO styles with and without a formula" do
    # The ISO gem supplies custom.css, while the bundled ISO theme uses extra_css.
    Dir.mktmpdir do |dir|
      iso = File.join(dir, "iso")
      Dir.mkdir(iso)
      headings = ".main-section h2 { font-size: 1.15625em; }"
      notes = ".main-section .note-block { border: 0; }"
      File.write(File.join(iso, "theme.yaml"), { "extra_css" => headings }.to_yaml)
      File.write(File.join(iso, "custom.css"), notes)
      theme = Metanorma::Html::Theme
      allow(theme).to receive(:single_theme_dirs).and_return([iso, *theme.single_theme_dirs])

      plain = render_html("Guide")
      mixed = render_html("Guide at #{temperature('0.9', 'mK')}")
      expect(theme.load(:jcgm).theme_css_path).to eq(File.join(iso, "custom.css"))
      [plain, mixed].each do |html|
        expect(html).to include(headings, notes)
        expect(html).to include(".title-section h1.cover-title { color: #fff; }")
      end
      expect_title(plain, "Guide")
      expect_title(mixed, "Guide at 0.9 mK")
    end
  end

  it "preserves the plain JCGM guide and its body when adding a title formula" do
    guide = "Guide to the expression of uncertainty in measurement"
    html = render_html(guide)
    expect_title(html, guide)

    body = %r{<div id="scope">.*?</div>}m
    expect(html[body]).to include("<h2>Scope</h2>", "Measure <em>temperature</em>",
                                  "<math", "<mn>1</mn>", "<mi>K</mi>")
    expect(render_html(scale)[body]).to eq(html[body])

    with_formula = render_html("#{guide} at #{temperature('1', 'K')}")
    expect(with_formula[body]).to eq(html[body])
    expect_title(with_formula, "#{guide} at 1 K")
  end
end

RSpec.describe Metanorma::Jcgm::Document::Metadata::AbstractTitle do
  def parse_title(text)
    bibdata = Metanorma::Jcgm::Document::Metadata::IsoBibliographicItem.from_xml(<<~XML)
      <bibdata>
        <title type="title-main" language="en" format="text/plain" semx-id="t1">#{text}</title>
      </bibdata>
    XML
    bibdata.titles.items.first
  end

  it "round-trips plain and emphasized titles through the same JSON, YAML and hash fields" do
    json = { "_type" => "title-main", "language" => "en", "value" => "Guide & more" }
    fields = json.merge("format" => "text/plain", "semx_id" => "t1")
    ["Guide &amp; more", "Guide &amp; <em>more</em>"].each do |text|
      title = parse_title(text)
      expect(JSON.parse(title.to_json)).to eq(json)
      expect(YAML.safe_load(title.to_yaml)).to eq(fields)
      expect(title.to_hash).to eq(fields)
      expect(described_class.from_json(title.to_json).value).to eq("Guide & more")
      expect(described_class.from_yaml(title.to_yaml).value).to eq("Guide & more")
      expect(described_class.from_hash(title.to_hash).value).to eq("Guide & more")
    end
  end
end
