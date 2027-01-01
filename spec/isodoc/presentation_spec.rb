require "spec_helper"

RSpec.describe Metanorma::Jcgm do
  it "renders JCGM clause order and labels in presentation XML" do
    input = <<~INPUT
      <jcgm-standard xmlns="https://www.metanorma.org/ns/standoc">
        <bibdata type="standard">
          <title language="en" type="title-main" format="text/plain">Evaluation of measurement data</title>
          <language>en</language>
          <script>Latn</script>
          <contributor>
            <role type="author">
              <description>committee</description>
            </role>
            <organization>
              <name>Bureau International des Poids et Mesures</name>
              <subdivision type="Committee">
                <name language="en">Joint Committee for Guides in Metrology</name>
                <identifier>JCGM</identifier>
              </subdivision>
            </organization>
          </contributor>
        </bibdata>
        <sections>
          <clause id="A"><title>Scope</title><p>Text.</p>
            <clause id="A1"><title>Subscope</title></clause>
          </clause>
        </sections>
      </jcgm-standard>
    INPUT
    output = Metanorma::Jcgm::Presentation::XMLConvert.new(presxml_options)
      .convert("test", input, true)
    expect(output).to include("class=\"fmt-element-name\">Clause")
  end
end
