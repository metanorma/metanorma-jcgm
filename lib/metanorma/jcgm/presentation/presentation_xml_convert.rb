require "metanorma/presentation"
require "metanorma-generic"
require_relative "init"
require_relative "presentation_doccontrol"
require_relative "presentation_blocks"
require_relative "presentation_biblio"
require_relative "presentation_footnotes"
require_relative "presentation_section"
require_relative "presentation_xref"

module Metanorma
  module Jcgm
    module Presentation
    class XMLConvert < Metanorma::Generic::PresentationXMLConvert
      def presentation_xml_converter
        self.class.new(language: @lang, script: @script)
      end

      def initialize(options)
        super
        @libdir = File.dirname(__FILE__)
      end

      def update_i18n(i18n)
        if %w(2019).include?(@docscheme)
          %w(level2_ancillary level3_ancillary level2_ancillary_alt
             level3_ancillary_alt).each do |w|
            i18n_conditional_set(i18n, w, "#{w}_2019")
          end
        end
        i18n.set("annex", i18n.get["level2_ancillary"])
        i18n.set("appendix", i18n.get["level3_ancillary"])
      end

      def convert_i18n_init(docxml)
        @docscheme ||= "2021"
        super
        update_i18n(@i18n)
      end

      def i18n_conditional_set(i18n, old, new)
        i18n.get[new] or return
        i18n.set(old, i18n.get[new])
      end

      def annex_delim(_elem)
        "<br/>"
      end

      # ISO figure subfigure lettering.
      def subfigure_delim
        "<span class='fmt-label-delim'>)</span>"
      end

      def figure_delim(elem)
        elem.at("./ancestor::xmlns:figure") ? "&#xa0; " : "&#xa0;&#x2014; "
      end

      def figure_name(elem)
        elem.at("./ancestor::xmlns:figure") and return ""
        super
      end

      def figure_label?(_elem)
        true
      end

      def clause(docxml)
        super
        docxml.xpath(ns("//preface/introduction[clause]")).each do |f|
          clause1(f)
        end
      end

      def clause1(elem)
        elem.at("./ancestor::*[@unnumbered = 'true']") and
          elem["unnumbered"] = "true"
        super
      end

      def prefix_name(node, delims, number, elem, fmt_xref_label: true)
        if elem == "title" &&
            n = node.at(ns("./variant-#{elem}[@type = 'quoted']"))
          quoted_title_render(node, elem, n)
        else
          super
        end
      end

      BLACKSQUARE =
        '<span style="font-size:130%">&#x25a0;</span>&#xa0;&#xa0;'.freeze

      def quoted_title_render(node, elem, variant_title)
        add_id(variant_title)
        variant_title.next =
          fmt_caption(BLACKSQUARE, elem, variant_title, {}, {})
        if s = variant_title.next.at(ns("./semx[@element='title']"))
          s["source"] = variant_title["id"]
        end
        # to prevent it rendering, as Semantic XML element
        variant_title.name = "title"
        prefix_name_postprocess(node, elem)
      end

      def conversions(docxml)
        doccontrol docxml
        super
      end

      # Fleet-neutral number-symbol override point.
      def number_formatter_symbols
        { group: "&#xA0;", fraction_group: "&#xA0;",
          fraction_group_digits: 3 }
      end

      def localize_maths(node, locale)
        super
        node.xpath(".//m:mn", MATHML).each do |x|
          x.children = x.text
            .sub(/^(\d)#{@cldr[:g]}(\d) (?= \d\d$ | \d\d#{@cldr[:d]} )/x,
                 "\\1\\2")
            .sub(/(?<= ^\d\d | #{@cldr[:d]}\d\d ) (\d)#{@cldr[:f]}(\d) $/x,
                 "\\1\\2")
        end
      end

      def mathml1(node, locale)
        @numfmt.symbols = number_formatter_symbols
        unless @cldr
          r = number_formatter_symbols
            .transform_values { |v| v.is_a?(String) ? @c.decode(v) : v }
          @cldr = {
            g: Regexp.quote(r[:group].to_s),
            f: Regexp.quote(r[:fraction_group].to_s),
            d: Regexp.quote(number_formatter_decimal(locale)),
          }
        end
        super
      end

      def number_formatter_decimal(locale)
        @numfmt.localized_number("0.5", locale: locale)[1]
      end

      def explicit_number_formatter_cfg(num, fmt)
        super(num, number_formatter_symbols
          .transform_values { |v| v.is_a?(String) ? HTMLEntities.new.decode(v) : v }
          .merge(fmt))
      end

      def eref(docxml)
        super
        jcgm_eref(docxml, "//fmt-eref")
      end

      def origin(docxml)
        super
        jcgm_eref(docxml, "//fmt-origin[not(.//termref)]")
      end

      def jcgm_eref(docxml, xpath)
        references = docxml.xpath(ns(xpath))
        references.each { |x| extract_brackets(x) }
        references.each { |x| join_reference_brackets(x.parent) }
      end

      # Keep the document tree intact for the later link and identifier passes.
      def join_reference_brackets(wrapper)
        separator = reference_separator(wrapper) or return
        return unless /\A\],\s+\[\z/.match?(separator.map(&:text).join)

        separator.each(&:remove)
        wrapper.next = ", "
      end

      # The separator between two references may span several text nodes.
      def reference_separator(wrapper)
        separator = []
        sibling = wrapper.next
        while sibling&.text?
          separator << sibling
          sibling = sibling.next
        end
        separator if %w(eref origin fmt-eref fmt-origin).include?(sibling&.name)
      end

      def extract_brackets(node)
        start = node.at("./text()[1]")
        finish = node.at("./text()[last()]")
        (/^\[/.match?(start&.text) && /\]$/.match?(finish&.text)) or return
        start.replace(start.text[1..-1])
        node.previous = "["
        finish = node.at("./text()[last()]")
        finish.replace(finish.text[0..-2])
        node.next = "]"
      end

      def index1(docxml, indexsect, index)
        index.keys.sort.each do |k|
          c = indexsect
            .add_child "<clause #{add_id_text}><title #{add_id_text}>#{k}</title><ul></ul></clause>"
          words = index[k].keys.each_with_object({}) do |w, v|
            (v[sortable(w).downcase] ||= []) << w
          end
          index_sorted_keys(words.keys).each do |w|
            words[w].each do |w1|
              c.first.at(ns("./ul")).add_child(
                index_entries(w1, index[k])
              )
            end
          end
        end
        docxml.xpath(ns("//indexsect//xref")).each { |x| x.children.remove }
        @xrefs.bookmark_anchor_names(docxml)
      end

      include Init
    end
  end
end
end
