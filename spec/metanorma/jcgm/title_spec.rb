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

  it "renders the BIPM temperatures in order and preserves the plain JCGM guide title" do
    scale = "The Provisional Low Temperature Scale from " \
      "#{temperature('0.9', 'mK')} to #{temperature('1', 'K')}, PLTS-2000"
    guide = "Guide to the expression of uncertainty in measurement"

    expected = "The Provisional Low Temperature Scale from 0.9 mK to 1 K, PLTS-2000"
    expect(render_html(scale)).to include(%(<h1 class="cover-title">#{expected}</h1>))
    expect(render_html(guide)).to include(%(<h1 class="cover-title">#{guide}</h1>))
  end
end
