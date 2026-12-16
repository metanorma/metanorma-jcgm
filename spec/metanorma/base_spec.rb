require "spec_helper"

RSpec.describe Metanorma::Jcgm do
  it "processes default metadata for JCGM" do
    mock_pdf
    input = <<~INPUT
      = Document title
      Author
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

    expect(strip_guid(Asciidoctor.convert(input, *OPTIONS)))
      .to be_xml_equivalent_to output
  end


  it "processes sections in JCGM" do
    mock_pdf
    input = <<~INPUT
      #{ASCIIDOC_BLANK_HDR.sub(':novalid:', ":novalid:\n:committee-acronym: JCGM")}
      .Foreword

      Text

      [abstract]
      == Abstract

      Text

      == Introduction

      === Introduction Subsection

      === {blank}

      == Acknowledgements

      [.preface]
      == Dedication

      == Scope

      Text

      == Normative References

      [heading=Terms and definitions]
      == Photometric units

      === Term1

      == Terms, Definitions, Symbols and Abbreviated Terms

      [.nonterm]
      === Introduction

      ==== Intro 1

      === Intro 2

      [.nonterm]
      ==== Intro 3

      === Intro 4

      ==== Intro 5

      ===== Term1

      === Normal Terms

      ==== Term2

      === Symbols and Abbreviated Terms

      [.nonterm]
      ==== General

      ==== Symbols

      == Abbreviated Terms

      == Clause 4
      === Introduction

      === Clause 4.2

      === {blank}

      == Terms and Definitions

      [appendix]
      == Annex

      === Annex A.1

      == Bibliography

      === Bibliography Subsection
    INPUT
    output = <<~OUTPUT
      #{BLANK_HDR.sub(%r{</script>}, '</script><abstract><p>Text</p></abstract>').sub(%r{<boilerplate>.*</boilerplate>}m, '')}
          <preface>
             <abstract id="_">
                <title id="_">Abstract</title>
                <p id="_">Text</p>
             </abstract>
             <foreword id="_" obligation="informative">
                <title id="_">Foreword</title>
                <p id="_">Text</p>
             </foreword>
             <introduction id="_" obligation="informative">
                <title id="_">Introduction</title>
                <clause id="_" obligation="informative">
                   <title id="_">Introduction Subsection</title>
                </clause>
                <clause id="_" obligation="informative"/>
             </introduction>
             <clause id="_" obligation="informative">
                <title id="_">Dedication</title>
             </clause>
             <acknowledgements id="_" obligation="informative">
                <title id="_">Acknowledgements</title>
             </acknowledgements>
          </preface>
          <sections>
             <clause id="_" type="scope" obligation="normative">
                <title id="_">Scope</title>
                <p id="_">Text</p>
             </clause>
             <terms id="_" obligation="normative">
                <title id="_">Photometric units</title>
                <p id="_">For the purposes of this document, the following terms and definitions apply.</p>
                <term id="_" anchor="term-Term1">
                   <preferred>
                      <expression>
                         <name>Term1</name>
                      </expression>
                   </preferred>
                </term>
             </terms>
             <clause id="_" obligation="normative" type="terms">
                <title id="_">Terms, Definitions, Symbols and Abbreviated Terms</title>
                <p id="_">For the purposes of this document, the following terms and definitions apply.</p>
                <clause id="_" obligation="normative">
                   <title id="_">Introduction</title>
                   <clause id="_" obligation="normative">
                      <title id="_">Intro 1</title>
                   </clause>
                </clause>
                <terms id="_" obligation="normative">
                   <title id="_">Intro 2</title>
                   <clause id="_" obligation="normative">
                      <title id="_">Intro 3</title>
                   </clause>
                </terms>
                <clause id="_" obligation="normative" type="terms">
                   <title id="_">Intro 4</title>
                   <terms id="_" obligation="normative">
                      <title id="_">Intro 5</title>
                      <term id="_" anchor="term-Term1-1">
                         <preferred>
                            <expression>
                               <name>Term1</name>
                            </expression>
                         </preferred>
                      </term>
                   </terms>
                </clause>
                <terms id="_" obligation="normative">
                   <title id="_">Normal Terms</title>
                   <term id="_" anchor="term-Term2">
                      <preferred>
                         <expression>
                            <name>Term2</name>
                         </expression>
                      </preferred>
                   </term>
                </terms>
                <definitions id="_" obligation="normative">
                   <title id="_">Symbols and Abbreviated Terms</title>
                   <clause id="_" obligation="normative">
                      <title id="_">General</title>
                   </clause>
                   <definitions id="_" type="symbols" obligation="normative">
                      <title id="_">Symbols</title>
                   </definitions>
                </definitions>
             </clause>
             <definitions id="_" type="abbreviated_terms" obligation="normative">
                <title id="_">Abbreviated Terms</title>
             </definitions>
             <clause id="_" obligation="normative">
                <title id="_">Clause 4</title>
                <clause id="_" obligation="normative">
                   <title id="_">Introduction</title>
                </clause>
                <clause id="_" obligation="normative">
                   <title id="_">Clause 4.2</title>
                </clause>
                <clause id="_" obligation="normative"/>
             </clause>
             <terms id="_" obligation="normative">
                <title id="_">Terms and Definitions</title>
                <p id="_">No terms and definitions are listed in this document.</p>
             </terms>
          </sections>
          <annex id="_" obligation="normative">
             <title id="_">Annex</title>
             <clause id="_" obligation="normative">
                <title id="_">Annex A.1</title>
             </clause>
          </annex>
          <bibliography>
             <references id="_" normative="true" obligation="informative">
                <title id="_">Normative References</title>
                <p id="_">There are no normative references in this document.</p>
             </references>
             <clause id="_" obligation="informative">
                <title id="_">Bibliography</title>
                <references id="_" normative="false" obligation="informative">
                   <title id="_">Bibliography Subsection</title>
                </references>
             </clause>
          </bibliography>
       </metanorma>
    OUTPUT
    expect(strip_guid(Asciidoctor.convert(input, *OPTIONS))
      .sub(%r{<boilerplate>.*</boilerplate>}m, ""))
      .to be_xml_equivalent_to output
  end

end
