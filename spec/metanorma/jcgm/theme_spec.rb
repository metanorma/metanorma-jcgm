require "spec_helper"
require "kaleidl"
require "metanorma/html"

RSpec.describe "JCGM HTML theme" do
  it "resolves from the gem's data/jcgm directory" do
    theme = Metanorma::Html::Theme.load(:jcgm)

    expect(theme.theme_dir).to eq(Metanorma::Jcgm::DATA_DIR)
  end

  it "loads a label style with labellers" do
    path = File.join(Metanorma::Jcgm::DATA_DIR, "jcgm_label_style.lml")
    instances = Kaleidl.load_profile(path).to_h["instances"]
    style = instances.find { |i| i["type"] == "LabelStyle" }

    expect(style["properties"]["labellers"]).not_to be_empty
  end

  it "places the JCGM mark once on the cover and once in the header" do
    html = render_html

    expect(cover(html).scan('aria-label="JCGM logo"').size).to eq(1)
    expect(html[%r{<header class="doc-header".*?</header>}m]
      .scan('aria-label="JCGM logo"').size).to eq(1)
    ids = html.scan(/<[a-z][^<>]*\sid="([^"]+)"/).flatten
    expect(ids).to eq(ids.uniq)
  end

  it "appends the JCGM style adjustments to the page" do
    css = File.read(File.join(Metanorma::Jcgm::DATA_DIR, "reader.css"),
                    encoding: "UTF-8")

    expect(render_html).to include(css)
  end

  def cover(html)
    html[%r{<section class="title-section".*?</section>}m]
  end

  def render_html
    File.write("test.presentation.xml", <<~XML)
      <metanorma xmlns="https://www.metanorma.org/ns/standoc" type="presentation" flavor="jcgm">
        <bibdata type="standard">
          <title language="en" type="main">Evaluation of measurement data</title>
          <docidentifier primary="true" type="JCGM">JCGM 106</docidentifier>
          <language current="true">en</language>
        </bibdata>
        <sections><clause id="scope"><fmt-title>Scope</fmt-title><p id="p1">Text</p></clause></sections>
      </metanorma>
    XML
    Metanorma::Core::Isodoc.create(:jcgm, presxml: false, html_engine: :document,
                                          lang: "en", script: "Latn")
      .convert("test.presentation.xml", nil, false, "out.html")
    File.read(Dir["*.html"].first, encoding: "UTF-8")
  end
end
