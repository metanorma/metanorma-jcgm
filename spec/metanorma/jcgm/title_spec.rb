# frozen_string_literal: true

require "metanorma-jcgm"
require "metanorma/core/document_html_converter"

RSpec.describe "JCGM HTML document titles" do
  def render_html(title)
    xml = <<~XML
      <metanorma xmlns="https://www.metanorma.org/ns/standoc" type="presentation" flavor="jcgm">
        <bibdata type="standard">
          <title language="en" type="title-main">#{title}</title>
          <language current="true">en</language>
        </bibdata>
        <sections/>
      </metanorma>
    XML
    Metanorma::Core::DocumentHtmlConverter.new(:jcgm)
      .convert("document.presentation.xml", xml, true)
  end

  def temperature(number, unit)
    <<~XML.delete("\n")
      <stem type="MathML">
        <math xmlns="http://www.w3.org/1998/Math/MathML">
          <mn>#{number}</mn><mi>#{unit}</mi>
        </math>
        <asciimath>#{number} "unitsml(#{unit})"</asciimath>
      </stem>
    XML
  end

  def formula(math, source = nil)
    ascii = "<asciimath>#{source}</asciimath>" if source
    %(<stem type="MathML"><math>#{math}</math>#{ascii}</stem>)
  end

  def expect_title(xml, expected)
    html = render_html(xml).lines.grep(/<title>|class="cover-title"|id="header-doc-title"/).join
    expect(html).to include(
      %(<h1 class="cover-title">#{expected}</h1>),
      "<title>#{expected}</title>",
      %(<span class="header-doc-title" id="header-doc-title">#{expected}</span>),
    )
  end

  it "preserves powers, fractions and roots in MathML without AsciiMath" do
    power = formula("<msup><mn>10</mn><mrow><mo>-</mo><mn>3</mn></mrow></msup>")
    half = formula("<mfrac><mn>1</mn><mn>2</mn></mfrac>")
    root = formula("<msqrt><mn>2</mn></msqrt>")

    expect_title("A #{power} B #{half} C #{root} D", "A 10⁻³ B ½ C √2 D")
  end

  it "uses the displayed equation once when the stem also contains AsciiMath" do
    frequency = formula("<mi>f</mi><mo>≈</mo><mn>1121</mn><mi>THz</mi>",
                        'f ~~ 1121 "unitsml(THz)"')
    expect_title("Laser #{frequency}", "Laser f ≈ 1121 THz")
  end

  it "keeps mathematical structure when source notation is also present" do
    power = formula("<msup><mn>10</mn><mn>−3</mn></msup>", "10^(-3)")
    sub = formula("<msub><mi>k</mi><mi>B</mi></msub>", "k_B")
    half = formula("<mfrac><mn>1</mn><mn>2</mn></mfrac>", "1/2")
    root = formula("<msqrt><mn>2</mn></msqrt>", "sqrt 2")

    expect_title("Values #{power}, #{sub}, #{half}, #{root}",
                 "Values 10⁻³, k (subscript B), ½, √2")
  end

  it "displays the formula when AsciiMath is the only representation" do
    stem = '<stem type="AsciiMath"><asciimath>sqrt 2</asciimath></stem>'
    expect_title("Root #{stem}", "Root √2")
  end

  it "keeps the ISO inline title elements in reading order" do
    title = "The <em>mise</em> en <strong>pratique</strong> of x<sup>2</sup> " \
      "and H<sub>2</sub>O <tt>SI</tt> <fn reference='1'><p>note</p></fn>"
    expect_title(title, "The mise en pratique of x2 and H2O SI note")
  end

  it "renders the BIPM temperatures in order and preserves the plain JCGM guide title" do
    scale = "The Provisional Low Temperature Scale from " \
      "#{temperature('0.9', 'mK')} to #{temperature('1', 'K')}, PLTS-2000"
    guide = "Guide to the expression of uncertainty in measurement"

    expected = "The Provisional Low Temperature Scale from 0.9 mK to 1 K, PLTS-2000"
    expect(render_html(scale)).to include(%(<h1 class="cover-title">#{expected}</h1>))
    expect(render_html(guide)).to include(%(<h1 class="cover-title">#{guide}</h1>))
  end
end
