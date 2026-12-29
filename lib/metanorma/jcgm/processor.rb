require "metanorma/processor"
require_relative "flavor_data"

module Metanorma
  module Jcgm
    class Processor < Metanorma::Generic::Processor
      def configuration
        Metanorma::Jcgm.configuration
      end

      # The flavor's own configuration model (data/jcgm/config.yaml),
      # carrying the document-attribute overrides.
      def flavor_data
        Metanorma::Jcgm::FlavorData.data
      end

      # Apply the JCGM flavor's configuration to the input header: the
      # value attributes, file overrides and doctype map from config.yaml.
      # The flavor owns its data; no taste is consulted.
      def process_input_adoc_overrides(attrs, options)
        flavor_data.process_input_adoc_overrides(attrs, options)
        true
      end

      def output_formats
        super.merge(
          html: "html",
          pdf: "pdf",
        ).tap { |hs| hs.delete(:doc) }
      end

      def version
        "Metanorma::Jcgm #{Metanorma::Jcgm::VERSION}"
      end

      def output(isodoc_node, inname, outname, format, options = {})
        options_preprocess(options)
        case format
        when :html
          fonts = { body: options[:bodyfont], header: options[:headerfont],
                    monospace: options[:monospacefont] }.compact
          Metanorma::Core::Isodoc.create(
            :jcgm, presxml: false, html_engine: :document,
                  lang: options[:language] || "en",
                  script: options[:script] || "Latn",
                  fonts: fonts.empty? ? nil : fonts
          ).convert(inname, isodoc_node, nil, outname)
        when :presentation
          IsoDoc::Jcgm::PresentationXMLConvert.new(options)
            .convert(inname, isodoc_node, nil, outname)
        when :pdf
          IsoDoc::Jcgm::PdfConvert.new(options)
            .convert(inname, isodoc_node, nil, outname)
        else
          super
        end
      end
    end
  end
end
