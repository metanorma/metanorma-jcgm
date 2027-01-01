require "spec_helper"

RSpec.describe Metanorma::Jcgm do
  it "processes default metadata for JCGM" do
    input = <<~INPUT
      = Document title
      :docfile: test.adoc
      :nodoc:
      :novalid:
      :docnumber: 1000
      :doctype: standard
      :edition: 2
      :revdate: 2000-01-01
      :draft: 3.4
      :committee-en: TC
      :committee-fr: CT
      :committee-number: 1
      :committee-type: A
      :committee-acronym: JCGM
      :subcommittee: SC
      :subcommittee-number: 2
      :subcommittee-type: B
      :workgroup: WG
      :workgroup-number: 3
      :workgroup-type: C
      :secretariat: SECRETARIAT
      :copyright-year: 2001
      :status: working-draft
      :iteration: 3
      :language: fr
      :title-en: Main Title
      :title-fr: Chef Title
      :title-cover-en: Main Title (SI)
      :title-cover-fr: Chef Title (SI)
      :partnumber: 2.1
      :security: Client Confidential
      :appendix-id: ABC
      :comment-period-from: 2050-01-01
      :comment-period-to: 2051-01-01
      :supersedes: A
      :superseded-by: B
      :obsoleted-date: C
      :implemented-date: D
    INPUT

    output = <<~"OUTPUT"
        <metanorma xmlns="https://www.metanorma.org/ns/standoc"  version="#{Metanorma::Jcgm::VERSION}" type="semantic" flavor="jcgm">
        <bibdata type='standard'>
          <title language='en' type='title-main'>Main Title</title>
          <title language='en' type='title-cover'>Main Title (SI)</title>
          <title language="en" type="title-part-prefix">Part 2.1</title>
          <title language="en" type="title-appendix-prefix">Appendix ABC</title>
          <title language='fr' type='title-main'>Chef Title</title>
          <title language='fr' type='title-cover'>Chef Title (SI)</title>
          <title language="fr" type="title-part-prefix">Partie 2.1</title>
          <title language="fr" type="title-appendix-prefix">Appendice ABC</title>
          <docidentifier primary="true" type="JCGM">JCGM 1000-2.1 AABC</docidentifier>
          <docidentifier type="JCGM-parent-document">JCGM 1000</docidentifier>
          <docnumber>1000</docnumber>
          <date type='implemented'>
            <on>D</on>
          </date>
          <date type='obsoleted'>
            <on>C</on>
          </date>
            <date type="updated"><on>2000-01-01</on></date>
          <contributor>
            <role type='author'/>
            <organization>
              <name>Comité commun pour les guides en métrologie</name>
              <abbreviation>JCGM</abbreviation>
            </organization>
          </contributor>
                <contributor>
         <role type="author">
            <description>committee</description>
         </role>
         <organization>
            <name>Comité commun pour les guides en métrologie</name>
            <subdivision type="Committee" subtype="A">
               <name language="en">TC</name>
               <name language="fr">CT</name>
               <identifier>JCGM</identifier>
               <identifier type="full">JCGM/C 3</identifier>
            </subdivision>
           <subdivision type="Workgroup" subtype="C">
              <name>WG</name>
              <identifier>C 3</identifier>
           </subdivision>
         </organization>
      </contributor>
          <contributor>
            <role type='publisher'/>
            <organization>
              <name>Comité commun pour les guides en métrologie</name>
              <abbreviation>JCGM</abbreviation>
            </organization>
          </contributor>
          <edition>2</edition>
          <version>3.4</version>
          <language>fr</language>
          <script>Latn</script>
          <status>
            <stage>working-draft</stage>
            <iteration>3</iteration>
          </status>
          <copyright>
            <from>2001</from>
            <owner>
              <organization>
                <name>Comité commun pour les guides en métrologie</name>
                <abbreviation>JCGM</abbreviation>
              </organization>
            </owner>
          </copyright>
          <relation type='supersedes'>
            <bibitem>
              <title>--</title>
              <docidentifier>A</docidentifier>
            </bibitem>
          </relation>
          <relation type='supersededBy'>
            <bibitem>
              <title>--</title>
              <docidentifier>B</docidentifier>
            </bibitem>
          </relation>
          <ext>
            <doctype>brochure</doctype>
            <flavor>jcgm</flavor>
            <comment-period>
              <from>2050-01-01</from>
              <to>2051-01-01</to>
            </comment-period>
            <structuredidentifier>
              <docnumber>1000</docnumber>
              <part>2.1</part>
              <appendix>ABC</appendix>
            </structuredidentifier>
          </ext>
        </bibdata>
                 <metanorma-extension>
      <semantic-metadata>
         <stage-published>false</stage-published>
      </semantic-metadata>
           <presentation-metadata>
         <toc-heading-levels>2</toc-heading-levels>
         <html-toc-heading-levels>2</html-toc-heading-levels>
         <doc-toc-heading-levels>2</doc-toc-heading-levels>
         <pdf-toc-heading-levels>2</pdf-toc-heading-levels>
           </presentation-metadata>
         </metanorma-extension>
        #{boilerplate('jcgm').gsub(/#{Time.now.year}/, '2001')}
        <sections/>
      </metanorma>
    OUTPUT

    expect(strip_guid(convert_jcgm_adoc(input)))
      .to be_xml_equivalent_to output
  end
end
