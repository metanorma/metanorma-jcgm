# frozen_string_literal: true

require "plurimath"
require_relative "title_math"

module Metanorma
  module Jcgm::Document
    module Metadata
      # The cover, browser title and running header all need plain text.
      # Keep the normal inline walk, but linearize one equation per stem.
      class TitleText < Metanorma::Document::PlainText::Extractor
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

          math = Array(stem.math)
          if math.empty?
            source = Array(stem.asciimath).map(&:text).join
            return super if source.empty?

            xml = Plurimath::Math.parse(source, :asciimath).to_mathml
            math = [Mml::V3::Math.from_xml(xml)]
          end
          normalize_math_text(math.map { |node| TitleMath.render(node) }.join(" "))
        rescue TitleMath::InvalidOperands, Plurimath::Error
          super
        end
      end
    end
  end
end
