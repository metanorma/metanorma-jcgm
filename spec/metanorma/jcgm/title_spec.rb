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

  it "reads isotope mass numbers and chemical symbols from Standoc text runs" do
    hydrogen = formula("<msup><mtext/><mn>1</mn></msup><mtext>H</mtext>", '""^{1} "H"')
    rubidium = formula("<msup><mtext/><mn>87</mn></msup><mtext>Rb</mtext>", '""^87 "Rb"')
    carbon = formula("<msub><mtext>CO</mtext><mn>2</mn></msub>", '"CO"_2')
    water = formula("<msub><mtext>H</mtext><mn>2</mn></msub><mtext>O</mtext>", '"H"_2 "O"')
    relative = formula("<msub><mi>u</mi><mtext>rel</mtext></msub>", 'u_("rel")')

    expect_title("#{hydrogen}, #{rubidium}, #{carbon}, #{water}, #{relative}",
                 "¹H, ⁸⁷Rb, CO₂, H₂O, uᵣₑₗ")
  end

  it "displays upright units on an identifier or its enclosing style" do
    kelvin = formula('<mn>0.9</mn><mo>&#x2062;</mo><mi mathvariant="normal">mK</mi>')
    hertz = formula('<mn>1121</mn><mstyle mathvariant="normal"><mi>THz</mi></mstyle>')

    expect_title("T #{kelvin}; f #{hertz}", "T 0.9 mK; f 1121 THz")
  end

  it "displays symbolic scripts, fractions and upright letter groups" do
    power = formula("<msup><mi>x</mi><mi>n</mi></msup>")
    index = formula("<msub><mi>x</mi><mrow><mi>i</mi><mo>+</mo><mn>1</mn></mrow></msub>")
    ratio = formula("<mfrac><mi>a</mi><mi>b</mi></mfrac>")
    ten = formula("<msup><mn>10</mn><mi>n</mi></msup>", "10^n")
    rb = formula('<mrow mathvariant="normal"><mrow><mi>R</mi><mi>b</mi></mrow></mrow>', "rm(Rb)")

    expect_title("#{power}, #{index}, #{ratio}, #{ten}, #{rb}",
                 "xⁿ, xᵢ₊₁, a/b, 10ⁿ, Rb")
  end

  it "keeps an isotope prescript ahead of the symbol with no empty subscript" do
    isotope = formula("<mmultiscripts><mi>H</mi><mprescripts/><none/>" \
                      "<mn>1</mn></mmultiscripts>")
    expect_title("Hydrogen #{isotope} Atom", "Hydrogen ¹H Atom")
  end

  it "keeps a symbolic power attached to the whole base" do
    base = "<mrow><mi>a</mi><mo>+</mo><mi>b</mi></mrow>"
    expect_title(formula("<msup>#{base}<mi>n</mi></msup>"), "(a + b)ⁿ")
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
