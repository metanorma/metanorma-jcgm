require "isodoc"
require_relative "metadata"
require_relative "xref"
require_relative "i18n"
require_relative "xref_host"

module IsoDoc
  module Jcgm
    module Init
      def configuration
        Metanorma::Jcgm.configuration
      end

      def metadata_init(lang, script, locale, i18n)
        @meta = Metadata.new(lang, script, locale, i18n)
      end

      def xref_init(lang, script, _klass, i18n, options)
        html = XrefHost.new(language: lang, script: script)
        @xrefs = Xref.new(lang, script, html, i18n, options)
      end

      def i18n_init(lang, script, locale, i18nyaml = nil)
        @i18n = I18n.new(lang, script, locale: locale,
                          i18nyaml: i18nyaml || @i18nyaml)
      end

      def i18n_conditional_set(old, new)
        @i18n.get[new] or return
        @i18n.set(old, @i18n.get[new])
      end

      def bibrenderer(options = {})
        require_relative "../../metanorma/jcgm/citation_style"
        Metanorma::Jcgm::CitationStyle.new(options
          .merge(language: @lang, script: @script, i18nhash: @i18n.get))
      end

      def amd?(_docxml)
        false
      end

      def clausedelim
        ""
      end
    end
  end
end
