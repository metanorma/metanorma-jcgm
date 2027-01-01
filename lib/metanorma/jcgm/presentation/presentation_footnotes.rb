module Metanorma
  module Jcgm
    module Presentation
    class XMLConvert < Metanorma::Generic::PresentationXMLConvert
      def fn_ref_label(fnote)
        iso_fn_ref_label(fnote)
      end

      # copied from ISO
      def iso_fn_ref_label(fnote)
        if fnote.ancestors("table, figure").empty? ||
            !fnote.ancestors("name, fmt-name").empty?
          "<sup>#{fn_label(fnote)}" \
            "<span class='fmt-label-delim'>)</span></sup>"
        else
          "<sup>#{fn_label(fnote)}</sup>"
        end
      end

      # explode out all the subclauses into separate entries
      # assume no hanging clauses
      def sort_footnote_sections(docxml)
        ret = super
        ret.flat_map do |x|
          explode_subclauses(x)
        end
      end

      def explode_subclauses(clause)
        clause.at(ns(".//clause")) or return [clause]
        (clause.xpath(ns(".//clause")) - clause.xpath(ns(".//clause//clause")))
          .map { |x| explode_subclauses(x) }
          .flatten.unshift(clause)
      end

      def renumber_document_footnote_key(fnote)
        fnote["reference"]
      end

      def renumber_document_footnote(fnote, idx, seen)
        fnote["original-reference"] = fnote["reference"]
        key = renumber_document_footnote_key(fnote)
        if seen[key]
          fnote["reference"] = seen[key]
        else
          seen[key] = idx
          fnote["reference"] = idx
          idx += 1
        end
        idx
      end

      def filter_document_footnotes(sects, excl)
        sects.each_with_object([]) do |s, m|
          docfns = s.xpath(ns(".//fn")) - excl - s.xpath(ns(".//clause//fn"))
          m << docfns
        end
      end

      def table_footnotes(docxml)
        docxml.xpath(ns("//table//fn")) -
          docxml.xpath(ns("//table/name//fn")) -
          docxml.xpath(ns("//table/fmt-name//fn"))
      end
    end
  end
end
end
