# frozen_string_literal: true

require "plurimath"

module Metanorma
  module Jcgm::Document
    module Metadata
      # The cover, browser title and running header all need plain text.
      # Keep the normal inline walk, but linearize one equation per stem.
      class TitleText < Metanorma::Document::PlainText::Extractor
        FRACTIONS = %w[¼ ½ ¾ ⅐ ⅑ ⅒ ⅓ ⅔ ⅕ ⅖ ⅗ ⅘ ⅙ ⅚ ⅛ ⅜ ⅝ ⅞].to_h do |glyph|
          [glyph.unicode_normalize(:nfkc), glyph]
        end.freeze

        def self.call(title)
          Metanorma::Document::PlainText.squash(new.extract_plain_text(title))
        end

        def extract_plain_text(node, strip: true)
          # Footnotes expose their ordered children through blocks.
          unless node.is_a?(Metanorma::Document::Components::Inline::FnElement)
            return super
          end

          node.blocks.map { |_name, block| extract_plain_text(block) }.join(" ")
        end

        private

        def stem_text(stem)
          return super unless math_carrier?(stem)

          math = Array(stem.math).map { |node| equation(node.to_xml, :mathml) }
          return math.join(" ") unless math.empty?

          source = Array(stem.asciimath).map(&:text).join
          return super if source.empty?

          equation(source, :asciimath)
        rescue Plurimath::Error
          super
        end

        # UnicodeMath uses parenthesized operands. Compact simple numeric
        # runs for display, keeping the grouping of compound expressions.
        def equation(source, format)
          text = Plurimath::Math.parse(source, format).to_unicodemath
          normalize_math_text(text)
            .gsub(/\\mup"([^"]*)"/, '\1')
            .gsub(/\^\(([+−-]?\s*\d+)\)/) { superscript(Regexp.last_match(1)) }
            .gsub(/_\(([[:alpha:]]+)\)/, ' (subscript \1)')
            .gsub(/_\((\d+)\)/) { Regexp.last_match(1).tr("0-9", "₀-₉") }
            .gsub(%r{\((\d+)\)/\((\d+)\)}) { fraction(*Regexp.last_match.captures) }
            .gsub(/√\((\d+)\)/, '√\1')
            .squeeze(" ")
        end

        def superscript(number)
          number.delete(" ").tr("0123456789+−-", "⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻⁻")
        end

        def fraction(top, bottom)
          FRACTIONS.fetch("#{top}⁄#{bottom}") do
            superscript(top) + "⁄" + bottom.tr("0-9", "₀-₉")
          end
        end
      end
    end
  end
end
