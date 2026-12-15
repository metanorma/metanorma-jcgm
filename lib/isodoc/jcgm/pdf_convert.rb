require "isodoc"
require "metanorma-generic"
require_relative "base_convert"
require_relative "init"

module IsoDoc
  module Jcgm
    class PdfConvert < IsoDoc::Generic::PdfConvert
      STYLESHEET = File.expand_path("jcgm.standard.xsl", __dir__)

      def initialize(options)
        super
        @libdir = File.dirname(__FILE__)
      end

      def pdf_stylesheet(_docxml)
        STYLESHEET
      end

      def pdf_options(docxml, filename)
        n = configuration.document_namespace
        q = "//m:metanorma/m:bibdata/m:language[@current = 'true']"
        if docxml.root.name == "metanorma-collection" &&
            docxml.at("#{q}[. = 'fr']", "m" => n) &&
            docxml.at("#{q}[. = 'en']", "m" => n)
          return super.tap do |h|
            h["--split-by-language"] = nil
          end
        end
        super
      end

      include Init
      include BaseConvert
    end
  end
end
