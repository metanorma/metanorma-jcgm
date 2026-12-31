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

  {
    "root(3)" => "<mroot><mn>3</mn></mroot>",
    "frac" => "<mfrac/>",
    "bar" => "<mover/>",
    "x^" => "<msup><mi>x</mi></msup>",
  }.each do |source, math|
    it "keeps the source of an incomplete #{source} without losing the page" do
      expect_title("A #{formula(math, source)} B", "A #{source} B")
    end
  end

  it "renders the surrounding title when incomplete math has no source" do
    expect_title("A #{formula('<mover/>')} B", "A B")
  end

  it "displays the AsciiMath degree superscript as a degree sign" do
    degrees = formula("<msup><mn>20</mn><mi>∘</mi></msup><mi>C</mi>", "20^@C")
    expect_title("A #{degrees} B", "A 20°C B")
  end

  it "separates named functions from bare arguments and keeps parentheses" do
    sine = formula("<mrow><mi>sin</mi><mi>x</mi></mrow>", "sin x")
    cosine = formula("<mrow><mi>cos</mi><mi>θ</mi></mrow>", "cos theta")
    log = formula("<mi>ln</mi><mn>10</mn>", "ln 10")
    call = formula("<mi>sin</mi><mrow><mo>(</mo><mi>x</mi><mo>)</mo></mrow>")
    expect_title("#{sine}, #{cosine}, #{log}, #{call}", "sin x, cos θ, ln 10, sin(x)")
  end

  it "separates a powered function and an explicit function application" do
    squared = formula(<<~XML, "sin^2 x")
      <msup><mrow><mo rspace="0.2778em"/><mi>sin</mi></mrow><mn>2</mn></msup><mi>x</mi>
    XML
    applied = formula("<mi>cos</mi><mo>&#x2061;</mo><mi>θ</mi>")
    expect_title("#{squared}, #{applied}", "sin² x, cos θ")
  end

  it "keeps MathML fences around expressions and function arguments" do
    product = formula("<mn>2</mn><mfenced><mrow><mi>a</mi><mo>+</mo><mi>b</mi></mrow></mfenced>")
    call = formula("<mi>f</mi><mfenced><mi>x</mi></mfenced>")
    pair = formula("<mi>f</mi><mfenced><mi>x</mi><mi>y</mi></mfenced>")
    absolute = formula('<mfenced open="|" close="|"><mi>x</mi></mfenced>')
    expect_title("#{product}, #{call}, #{pair}, #{absolute}",
                 "2(a + b), f(x), f(x, y), |x|")
  end

  it "honors custom and empty fences and repeats the final separator" do
    list = formula(<<~XML)
      <mfenced open="[" close="]" separators="; ,">
        <mi>a</mi><mi>b</mi><mi>c</mi><mi>d</mi>
      </mfenced>
    XML
    bare = formula('<mfenced open="" close="" separators=""><mi>a</mi><mi>b</mi></mfenced>')
    expect_title("#{list}, #{bare}", "[a; b, c, d], ab")
  end

  it "retains a fenced base once when applying a power" do
    base = '<mfenced open="[" close="]"><mrow><mi>a</mi><mo>+</mo><mi>b</mi></mrow></mfenced>'
    expect_title(formula("<msup>#{base}<mn>2</mn></msup>"), "[a + b]²")
  end

  it "keeps the next numeric factor outside the radical" do
    product = formula("<msqrt><mn>2</mn></msqrt><mn>3</mn>", "sqrt(2) 3")
    root = formula("<msqrt><mn>23</mn></msqrt>", "sqrt(23)")
    expect_title("#{product}, #{root}", "√2 3, √23")
  end

  it "separates powers from units and subsequent factors" do
    hz = formula("<msup><mn>10</mn><mn>6</mn></msup><mtext>Hz</mtext>")
    metres = formula(<<~XML)
      <msup><mn>10</mn><mrow><mo>−</mo><mn>3</mn></mrow></msup><mtext>m</mtext>
    XML
    product = formula("<mi>m</mi><msup><mi>c</mi><mn>2</mn></msup><mi>t</mi>")
    expect_title("#{hz}, #{metres}, #{product}", "10⁶ Hz, 10⁻³ m, mc² t")
  end

  it "separates subscripted factors and fractions from the next term" do
    index = formula("<msub><mi>x</mi><mi>i</mi></msub><mi>y</mi>")
    term = formula("<msub><mi>x</mi><mn>2</mn></msub><mi>y</mi>")
    kelvin = formula("<msub><mi>T</mi><mn>2</mn></msub><mtext>K</mtext>")
    mass = formula("<mfrac><mn>1</mn><mn>2</mn></mfrac><mtext>kg</mtext>")
    expect_title("#{index}, #{term}, #{kelvin}, #{mass}", "xᵢ y, x₂ y, T₂ K, ½ kg")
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

  it "groups separate factors under one power, radical or fraction bar" do
    product = "<mrow><mi>a</mi><mi>b</mi></mrow>"
    power = formula("<msup>#{product}<mn>2</mn></msup>")
    indexed = formula("<mmultiscripts>#{product}<mi>i</mi><mn>2</mn></mmultiscripts>")
    root = formula("<msqrt>#{product}</msqrt>")
    ratio = formula("<mfrac><mn>1</mn>#{product}</mfrac>")
    expect_title("#{power}, #{indexed}, #{root}, #{ratio}",
                 "(ab)², (ab)ᵢ², √(ab), 1/(ab)")
  end

  it "distinguishes a product in an exponent from a multi-digit number" do
    product = "<mrow><mn>2</mn><mo>&#x2062;</mo><mn>3</mn></mrow>"
    multiplied = formula("<msup><mi>x</mi>#{product}</msup>")
    number = formula("<msup><mi>x</mi><mn>23</mn></msup>")
    expect_title("#{multiplied}, #{number}", "x^(2 × 3), x²³")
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
                 "Values 10⁻³, k_B, ½, √2")
  end

  it "keeps the root index and matrix row and column boundaries" do
    root = formula("<mroot><mn>8</mn><mn>3</mn></mroot>", "root(3)(8)")
    matrix = formula(<<~XML, "[[1,0],[0,1]]")
      <mrow><mo>[</mo><mtable>
        <mtr><mtd><mn>1</mn></mtd><mtd><mn>0</mn></mtd></mtr>
        <mtr><mtd><mn>0</mn></mtd><mtd><mn>1</mn></mtd></mtr>
      </mtable><mo>]</mo></mrow>
    XML
    expect_title("I #{root} P #{matrix}", "I ∛8 P [1, 0; 0, 1]")
  end

  it "keeps accents on the symbols they modify" do
    bar = formula("<mover><mi>x</mi><mo>¯</mo></mover>", "bar x")
    vector = formula("<mover><mi>v</mi><mo>→</mo></mover>", "vec v")
    hat = formula("<mover><mi>H</mi><mo>^</mo></mover>", "hat H")
    expect_title("#{bar}, #{vector}, #{hat}", "x̄, v⃗, Ĥ")
  end

  it "uses unambiguous notation for scripts without Unicode equivalents" do
    product = formula("<msub><mi>k</mi><mi>B</mi></msub><mi>T</mi>")
    frequency = formula(<<~XML)
      <msub><mrow><mo>|</mo><mi>Δ</mi><mi>ν</mi><mo>|</mo></mrow><mtext>Cs</mtext></msub>
    XML
    power = formula("<msup><mi>x</mi><mrow><mi>N</mi><mo>+</mo><mn>1</mn></mrow></msup>")
    expect_title("#{product}, #{frequency}, #{power}", "k_B T, |Δν|_Cs, x^(N + 1)")
  end

  it "distinguishes signed temperatures from subtraction" do
    cold = formula("<mo>−</mo><mn>5</mn><mo>&#x2062;</mo><mi>°C</mi>")
    equation = formula("<mi>t</mi><mo>=</mo><mo>−</mo><mn>40</mn><mo>−</mo><mi>x</mi>")
    expect_title("#{cold}, #{equation}", "−5 °C, t = −40 − x")
  end

  it "separates summation and integration limits from their operands" do
    sum = formula(<<~XML)
      <munderover><mo>∑</mo><mrow><mi>i</mi><mo>=</mo><mn>1</mn></mrow><mi>n</mi></munderover>
      <msub><mi>x</mi><mi>i</mi></msub>
    XML
    integral = formula(<<~XML)
      <mrow><msubsup><mo>∫</mo><mn>0</mn><mn>1</mn></msubsup><mi>f</mi></mrow>
      <mrow><mo>(</mo><mi>x</mi><mo>)</mo></mrow><mrow><mi>d</mi><mi>x</mi></mrow>
    XML
    expect_title("#{sum}, #{integral}", "∑ᵢ₌₁ⁿ xᵢ, ∫₀¹ f(x) dx")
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
    scale_html = render_html(scale)
    guide_html = render_html(guide)
    expect(scale_html).to include(%(<h1 class="cover-title">#{expected}</h1>))
    expect(guide_html).to include(%(<h1 class="cover-title">#{guide}</h1>))

    body = %r{<div id="scope">.*?</div>}m
    expect(guide_html[body]).to include(
      "<h2>Scope</h2>", "Measure <em>temperature</em>",
      "<math", "<mn>1</mn>", "<mi>K</mi>",
    )
    expect(scale_html[body]).to eq(guide_html[body])
  end
end

RSpec.describe Metanorma::Jcgm::Document::Metadata::AbstractTitle do
  it "reads the scalar value from existing title hashes" do
    title = described_class.from_hash({ "_type" => "title-main", "language" => "en",
                                        "value" => "Guide" })
    expect(title.value).to eq("Guide")
  end

  it "writes the original hash fields for a plain title parsed from bibdata" do
    bibdata = Metanorma::Jcgm::Document::Metadata::IsoBibliographicItem.from_xml(<<~XML)
      <bibdata><title type="title-main" language="en">Guide</title></bibdata>
    XML
    expect(bibdata.titles.items.first.to_hash).to eq(
      "_type" => "title-main", "language" => "en", "value" => "Guide",
    )
  end

  it "reads the scalar value from existing YAML titles" do
    title = described_class.from_yaml("_type: title-main\nlanguage: en\nvalue: Guide\n")
    expect(title.value).to eq("Guide")
  end

  it "writes the original YAML fields for a plain title parsed from bibdata" do
    bibdata = Metanorma::Jcgm::Document::Metadata::IsoBibliographicItem.from_xml(<<~XML)
      <bibdata>
        <title type="title-main" language="en" format="text/plain" semx-id="t1">Guide &amp; more</title>
      </bibdata>
    XML
    title = bibdata.titles.items.first
    expect(YAML.safe_load(title.to_yaml)).to eq(
      "_type" => "title-main", "language" => "en", "format" => "text/plain",
      "value" => "Guide & more", "semx_id" => "t1",
    )
    expect(described_class.from_yaml(title.to_yaml).value).to eq("Guide & more")
  end
end
