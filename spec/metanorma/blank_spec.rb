require "spec_helper"

RSpec.describe Metanorma::Jcgm do
  it "converts a blank JCGM document" do
    input = <<~INPUT
      = Document title
      :docfile: test.adoc
      :novalid:
      :committee-acronym: JCGM
      :committee-en: Joint Committee for Guides in Metrology
    INPUT

    output = <<~"OUTPUT"
          #{BLANK_HDR.sub(%r{<boilerplate>.*</boilerplate>}m, boilerplate('jcgm'))
       .sub('</contributor>', "</contributor>      <contributor>
          <role type='author'>
             <description>committee</description>
          </role>
          <organization>
             <name>Joint Committee for Guides in Metrology</name>
             <subdivision type='Committee'>
                <name language='en'>Joint Committee for Guides in Metrology</name>
                <identifier>JCGM</identifier>
                <identifier type='full'>JCGM</identifier>
             </subdivision>
          </organization>
      </contributor>") }
              <sections/>
            </metanorma>
    OUTPUT

    expect(strip_guid(convert_jcgm_adoc(input)))
      .to be_xml_equivalent_to output
  end
end
