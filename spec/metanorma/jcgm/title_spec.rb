# frozen_string_literal: true

require "metanorma-jcgm"
require "metanorma/core/document_html_converter"
require "tmpdir"

RSpec.describe "JCGM HTML document titles" do
  def temperature(number, unit)
    <<~XML.delete("\n")
      <stem type="MathML">
        <math xmlns="http://www.w3.org/1998/Math/MathML">
          <mn>#{number}</mn><mo>&#x2062;</mo><mi>#{unit}</mi>
        </math>
        <asciimath>#{number} "unitsml(#{unit})"</asciimath>
      </stem>
    XML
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

  it "adds sepia title contrast without replacing inherited ISO body styles" do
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

      html = render_html("Guide")
      expect(theme.load(:jcgm).theme_css_path).to eq(File.join(iso, "custom.css"))
      expect(html).to include(headings, notes)
      expect(html).to include(".title-section h1.cover-title { color: #fff; }")
    end
  end

  it "preserves the plain JCGM guide title and leaves the page body unchanged" do
    guide = "Guide to the expression of uncertainty in measurement"
    html = render_html(guide)
    expect_title(html, guide)

    body = %r{<div id="scope">.*?</div>}m
    expect(html[body]).to include("<h2>Scope</h2>", "Measure <em>temperature</em>",
                                  "<math", "<mn>1</mn>", "<mi>K</mi>")
    expect(render_html(scale)[body]).to eq(html[body])
  end
end

RSpec.describe Metanorma::Jcgm::Document::Metadata::AbstractTitle do
  it "round-trips a plain title with the original JSON, YAML and hash fields" do
    bibdata = Metanorma::Jcgm::Document::Metadata::IsoBibliographicItem.from_xml(<<~XML)
      <bibdata>
        <title type="title-main" language="en" format="text/plain" semx-id="t1">Guide &amp; more</title>
      </bibdata>
    XML
    title = bibdata.titles.items.first
    json = { "_type" => "title-main", "language" => "en", "value" => "Guide & more" }
    fields = json.merge("format" => "text/plain", "semx_id" => "t1")
    expect(JSON.parse(title.to_json)).to eq(json)
    expect(YAML.safe_load(title.to_yaml)).to eq(fields)
    expect(title.to_hash).to eq(fields)
    expect(described_class.from_json(title.to_json).value).to eq("Guide & more")
    expect(described_class.from_yaml(title.to_yaml).value).to eq("Guide & more")
    expect(described_class.from_hash(title.to_hash).value).to eq("Guide & more")
  end
end
