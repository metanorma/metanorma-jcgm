require "simplecov"
SimpleCov.start do
  add_filter "/spec/"
end

require "bundler/setup"
require "fileutils"
require "tmpdir"
require "moxml"
Moxml.configure { |c| c.adapter = :leptris }
require "metanorma"
require "metanorma-jcgm"
require "metanorma/jcgm"
require "rspec/matchers"
require "canon/rspec_matchers"
require "canon"
require "htmlentities"

Canon::Config.instance.profile = :metanorma

RSpec.configure do |config|
  config.example_status_persistence_file_path = ".rspec_status"
  config.disable_monkey_patching!

  config.expect_with :rspec do |c|
    c.syntax = :expect
  end

  config.around do |example|
    Dir.mktmpdir("rspec-") do |dir|
      Dir.chdir(dir) { example.run }
    end
  end
end

OPTIONS = [{ backend: :jcgm, header_footer: true }].freeze

def presxml_options
  { semanticxmlinsert: "false" }
end

def strip_guid(html)
  html
    .gsub(%r{ id="_[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}+"}, ' id="_"')
    .gsub(%r{ id="fn:_[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}+"}, ' id="fn:_"')
    .gsub(%r{ href="#fn:_[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}+"}, ' href="#fn:_"')
    .gsub(%r{ semx-id="[^"]*"}, "")
    .gsub(%r{ original-id="_[^"]+"}, ' original-id="_"')
    .gsub(%r{ target="_[^"]+"}, ' target="_"')
    .gsub(%r{ source="_[^"]+"}, ' source="_"')
    .gsub(%r{<fetched>[^<]+</fetched>}, "<fetched/>")
    .gsub(%r{ schema-version="[^"]+"}, "")
    .gsub(%r( bibitemid="_[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}"), ' bibitemid="_"')
end

ASCIIDOC_BLANK_HDR = <<~HDR.freeze
  = Document title
  Author
  :docfile: test.adoc
  :nodoc:
  :novalid:

HDR

def boilerplate_read(file)
  conv = Metanorma::Jcgm::Converter.new(:jcgm, {})
  cl = Metanorma::Jcgm::Cleanup.new(conv)
  HTMLEntities.new.decode(
    cl.boilerplate_file_restructure(file)
    .to_xml.gsub(/<(\/)?sections>/, "<\\1boilerplate>")
      .gsub(/ id="_[^"]+"/, " id='_'"),
  )
end

def boilerplate(_lang = "en")
  boilerplate_read(
    File.read(boilerplate_filepath, encoding: "utf-8")
    .gsub("{{ agency }}", "BIPM")
    .gsub("{{ docyear }}", Date.today.year.to_s)
    .gsub(/\{% if unpublished %\}.*\{% endif %\}/m, "")
    .gsub(/(?<=\p{Alnum})'(?=\p{Alpha})/, "’")
    .gsub("<p ", "<p id='_' ")
    .gsub("<p>", "<p id='_'>")
    .gsub("<quote ", "<quote id='_' ")
    .gsub("<quote>", "<quote id='_'>"),
  ).gsub(/’/, "&#8217;").gsub(/©/, "&#169;")
end

def convert_jcgm_adoc(input)
  Dir.mktmpdir("jcgm-spec-") do |dir|
    source = File.join(dir, "test.adoc")
    File.write(source, input)
    out = File.join(dir, "out")
    FileUtils.mkdir_p(out)
    compiler = Metanorma::Compile.new
    compiler.compile(source, type: :jcgm, extension_keys: [:xml],
                     output_dir: out, agree_to_terms: true,
                     install_fonts: false, novalid: true,
                     base_dir: dir, frontend: :model)
    raise compiler.errors.inspect unless compiler.errors.empty?

    File.read(File.join(out, "test.xml"), encoding: "UTF-8")
  end
end

def boilerplate_filepath
  File.join(File.dirname(__FILE__), "..", "lib", "metanorma", "jcgm",
            "boilerplate-en.adoc")
end

BLANK_HDR = <<~"HDR".freeze
    <metanorma xmlns="https://www.metanorma.org/ns/standoc" version="#{Metanorma::Jcgm::VERSION}" type="semantic" flavor="jcgm">
    <bibdata type="standard">
      <docidentifier primary="true" type="JCGM">JCGM</docidentifier>
      <contributor>
        <role type="author"/>
        <organization>
          <name>#{Metanorma::Jcgm.configuration.organization_name_long['en']}</name>
          <abbreviation>#{Metanorma::Jcgm.configuration.organization_name_short}</abbreviation>
        </organization>
      </contributor>
      <contributor>
        <role type="publisher"/>
        <organization>
          <name>#{Metanorma::Jcgm.configuration.organization_name_long['en']}</name>
          <abbreviation>#{Metanorma::Jcgm.configuration.organization_name_short}</abbreviation>
        </organization>
      </contributor>
      <language>en</language>
      <script>Latn</script>
      <status>
        <stage>in-force</stage>
      </status>
      <copyright>
        <from>#{Time.new.year}</from>
        <owner>
          <organization>
            <name>#{Metanorma::Jcgm.configuration.organization_name_long['en']}</name>
            <abbreviation>#{Metanorma::Jcgm.configuration.organization_name_short}</abbreviation>
          </organization>
        </owner>
      </copyright>
      <ext>
        <doctype>brochure</doctype>
        <flavor>jcgm</flavor>
      </ext>
    </bibdata>
    <metanorma-extension>
          <semantic-metadata>
         <stage-published>true</stage-published>
      </semantic-metadata>
     <presentation-metadata>
        <toc-heading-levels>2</toc-heading-levels>
        <html-toc-heading-levels>2</html-toc-heading-levels>
        <doc-toc-heading-levels>2</doc-toc-heading-levels>
        <pdf-toc-heading-levels>2</pdf-toc-heading-levels>
            </presentation-metadata>
          </metanorma-extension>
  #{boilerplate('en')}
HDR

JCGM_LOGO = <<~XML.freeze
     <logo>
  <image src="" mimetype="image/svg+xml">
  #{File.read('./lib/metanorma/jcgm/assets/logo/bipm-logo_jcgm.svg').sub(
    '<?xml version="1.0" encoding="UTF-8"?>', ''
  ).sub('<svg ', '<svg preserveAspectRatio="xMidYMin slice" ')}
  </image>
  </logo>

XML

JCGM_XML = <<~XML.freeze
  <contributor>
    <role type='author'>
      <description>committee</description>
    </role>
    <organization>
       <name>Bureau International des Poids et Mesures</name>
       <subdivision type='Committee'>
          <name language='en'>Joint Committee for Guides in Metrology</name>
         <identifier id="_">JCGM</identifier>
         <fmt-identifier>
            <tt>
               <semx element="identifier" source="_">JCGM</semx>
            </tt>
         </fmt-identifier>
         <identifier type="full" id="_">JCGM</identifier>
         <fmt-identifier>
            <tt>
               <semx element="identifier" source="_">JCGM</semx>
            </tt>
         </fmt-identifier>
         #{JCGM_LOGO}
       </subdivision>
    </organization>
  </contributor>
XML

def jcgm_ext
  <<~JCGM
        <contributor>
        <role type='author'>
           <description>committee</description>
        </role>
        <organization>
           <name>Bureau International des Poids et Mesures</name>
           <subdivision type='Committee'>
              <name language='en'>Joint Committee for Guides in Metrology</name>
              <identifier>JCGM</identifier>
              <identifier type='full'>JCGM</identifier>
           </subdivision>
        </organization>
    </contributor>
  JCGM
end

def mock_pdf
  allow(Mn2pdf).to receive(:convert) do |url, output,|
    FileUtils.cp(url.delete('"'), output.delete('"'))
  end
end
