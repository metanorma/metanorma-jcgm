require_relative "xref_section"
require_relative "xref_figure"

module Metanorma
  module Jcgm
    module Presentation
    class Counter < Metanorma::Presentation::XrefGen::Counter
    end

    class Xref < Metanorma::Presentation::Xref
      attr_accessor :anchors_previous, :anchors

      def initialize(lang, script, klass, i18n, options = {})
        super
      end

      def parse(docxml)
        @annexlbl = @labels["iso_annex"]
        super
      end

      UNNUM = "@unnumbered = 'true'".freeze

      def main_anchor_names(xml)
        super
      end

      NUMBERED_SUBCLAUSES = <<~XPATH.freeze
        ./clause[not(#{UNNUM})] | ./references[not(#{UNNUM})] | ./term[not(#{UNNUM})] | ./terms[not(#{UNNUM})] | ./definitions[not(#{UNNUM})]
      XPATH

      UNNUMBERED_SUBCLAUSES = <<~XPATH.freeze
        ./clause[#{UNNUM}] | ./references[#{UNNUM}] | ./term[#{UNNUM}] | ./terms[#{UNNUM}] | ./definitions[#{UNNUM}]
      XPATH

      # JCGM main clauses carry the ISO "Clause" label; ISO's
      # introduction/subclause dispatch still applies to nested clauses
      # reached through the ISO introduction_names path.
      def section_name_anchors(clause, num, level)
        if clause["type"] == "section"
          section_name_anchors_section(clause, num, level)
        elsif level > 1
          section_name_anchors_subclause(clause, num, level)
        else
          jcgm_section_name_anchors(clause, num, level)
        end
      end

      def jcgm_section_name_anchors(clause, num, level)
        lbl = "clause_jcgm"
        xref = labelled_autonum(@labels[lbl], num)
        label = num
        c = clause_title(clause) and title = semx(clause, c, "title")
        @anchors[clause["id"]] =
          { label:, xref:, title:, level:, type: "clause",
            elem: @labels[lbl] }
      end

      def section_names(clause, num, lvl)
        unnumbered_section_name?(clause) and return num
        num.increment(clause)
        lbl = semx(clause, num.print)
        section_name_anchors(clause, lbl, lvl)
        clause.xpath(ns(NUMBERED_SUBCLAUSES))
          .each_with_object(clause_counter(0)) do |c, i|
            section_names1(c, lbl, i.increment(c).print, lvl + 1)
          end
        clause.xpath(ns(UNNUMBERED_SUBCLAUSES))
          .each_with_object(clause_counter(0)) do |c, i|
            unnumbered_section_names1(c, lvl + 1)
          end
        num
      end

      def unnumbered_section_names(clause, lvl)
        lbl = clause.at(ns("./title"))&.text || "[#{clause['id']}]"
        lbl = semx(clause, lbl, "title")
        @anchors[clause["id"]] = { label: lbl, xref: l10n(%{"#{lbl}"}),
                                   level: lvl, type: "clause" }
        clause.xpath(ns(SUBCLAUSES)).each do |c|
          unnumbered_section_names1(c, lvl + 1)
        end
      end

      def section_name1_anchors(clause, num, level)
        lbl = ""
        xref = labelled_autonum(lbl, num)
        @anchors[clause["id"]] =
          { label: num, level: level, xref: labelled_autonum(lbl, num),
            type: "clause", elem: lbl }
      end

      def section_names1(clause, parentnum, num, level)
        lbl = clause_number_semx(parentnum, clause, num)
        @anchors[clause["id"]] = section_name1_anchors(clause, lbl, level)
        i = Counter.new(0)
        clause.xpath(ns(NUMBERED_SUBCLAUSES)).each do |c|
          section_names1(c, lbl, i.increment(c).print, level + 1)
        end
        clause.xpath(ns(UNNUMBERED_SUBCLAUSES)).each do |c|
          unnumbered_section_names1(c, level + 1)
        end
      end

      def unnumbered_section_names1(clause, level)
        lbl = clause.at(ns("./title"))&.text || "[#{clause['id']}]"
        lbl = semx(clause, lbl, "title")
        @anchors[clause["id"]] =
          { label: lbl, xref: %{"#{lbl}"}, level: level, type: "clause" }
        clause.xpath(ns(SUBCLAUSES)).each do |c|
          unnumbered_section_names1(c, level + 1)
        end
      end

      def clause_order_annex(_docxml)
        [{ path: "//annex[not(#{UNNUM})]", multi: true },
         { path: "//annex[#{UNNUM}]", multi: true }]
      end

      def annex_anchor_names(docxml)
        n = Counter.new("@", skip_i: true)
        clause_order_annex(docxml).each_with_index do |a, i|
          docxml.xpath(ns(a[:path])).each do |c|
            if i.zero?
              n.increment(c)
              annex_names(c, n.print)
            else unnumbered_annex_names(c) end
            a[:multi] or break
          end
        end
      end

      def annex_name_anchors(clause, num)
        { label: annex_name_lbl(clause, num), type: "clause", value: num.to_s,
          xref: labelled_autonum(@annexlbl, num), level: 1, elem: @annexlbl }
      end

      def annex_names(clause, num)
        appendix_names(clause, num)
        lbl = semx(clause, num)
        prefix = ""
        lbl1 = semx(clause, "#{prefix}#{num}")
        @anchors[clause["id"]] = annex_name_anchors(clause, lbl)
        if @klass.single_term_clause?(clause)
          annex_names1(clause.at(ns("./references | ./terms | ./definitions")),
                       nil, "#{prefix}#{num}", 1)
        else
          i = Counter.new(0)
          clause.xpath(ns(NUMBERED_SUBCLAUSES)).each do |c|
            annex_names1(c, lbl1, i.increment(c).print, 2)
          end
          clause.xpath(ns(UNNUMBERED_SUBCLAUSES))
            .each { |c| unnumbered_annex_names1(c, 2) }
        end
        hierarchical_asset_names(clause, "#{prefix}#{num}")
      end

      def unnumbered_annex_anchors(lbl)
        { label: lbl, type: "clause", value: "",
          xref: (%{"#{lbl}"}), level: 1 }
      end

      def unnumbered_annex_names(clause)
        lbl = clause.at(ns("./title"))&.text || "[#{clause['id']}]"
        lbl = semx(clause, lbl, "title")
        @anchors[clause["id"]] = unnumbered_annex_anchors(lbl)
        if @klass.single_term_clause?(clause)
          unnumbered_annex_names1(clause.at(ns("./references | ./terms | ./definitions")),
                                  1)
        else
          clause.xpath(ns(SUBCLAUSES))
            .each { |c| unnumbered_annex_names1(c, 2) }
        end
        hierarchical_asset_names(clause, lbl)
      end

      def annex_name_anchors1(clause, num, level)
        lbl = ""
        @anchors[clause["id"]] =
          { label: num, xref: labelled_autonum(lbl, num),
            level: level, type: "clause", elem: lbl }
      end

      def annex_names1(clause, parentnum, num, level)
        lbl = clause_number_semx(parentnum, clause, num)
        annex_name_anchors1(clause, lbl, level)
        i = Counter.new(0)
        clause.xpath(ns(NUMBERED_SUBCLAUSES)).each do |c|
          annex_names1(c, lbl, i.increment(c).print, level + 1)
        end
        clause.xpath(ns(UNNUMBERED_SUBCLAUSES))
          .each { |c| unnumbered_annex_names1(c, level + 1) }
      end

      def unnumbered_annex_names1(clause, level)
        lbl = clause&.at(ns("./title"))&.text || "[#{clause['id']}]"
        lbl = semx(clause, lbl, "title")
        @anchors[clause["id"]] = { label: lbl, xref: l10n(%{"#{lbl}"}),
                                   level: level, type: "clause" }
        clause.xpath(ns(SUBCLAUSES))
          .each { |c| unnumbered_annex_names1(c, level + 1) }
      end

      def annex_name_lbl(_clause, num)
        l10n("<strong>#{labelled_autonum(@annexlbl, num)}</strong>")
      end

      def sequential_formula_names(clause, container: false)
        c = Counter.new
        clause.xpath(ns(".//formula")).noblank.each do |t|
          @anchors[t["id"]] = anchor_struct(
            semx(t, c.increment(t).print), t,
            t["inequality"] ? @labels["inequality"] : @labels["formula"],
            "formula", { unnumb: t["unnumbered"], container: }
          )
        end
      end

      def initial_anchor_names(doc)
        super
        if @parse_settings.empty? || @parse_settings[:clauses]
          introduction_names(doc.at(ns("//introduction")))
        end
      end
    end
  end
end
end
