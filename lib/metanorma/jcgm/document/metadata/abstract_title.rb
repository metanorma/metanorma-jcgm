# frozen_string_literal: true

require "plurimath"

module Metanorma
  module Jcgm::Document
    module Metadata
      # Abstract base class for typed title elements.
      # Subclasses correspond to different title types in ISO XML:
      # - TitleFull: type="main"
      # - TitleIntro: type="title-intro"
      # - TitleMain: type="title-main"
      # - TitlePart: type="title-part"
      # - TitlePartPrefix: type="title-part-prefix"
      class AbstractTitle < Lutaml::Model::Serializable
        attribute :_type, :string
        attribute :language, :string
        attribute :format, :string
        attribute :content, :string, collection: true
        attribute :value, :string
        attribute :semx_id, :string
        attribute :em, Metanorma::Document::Components::Inline::EmRawElement,
                  collection: true
        attribute :strong,
                  Metanorma::Document::Components::Inline::StrongRawElement,
                  collection: true
        attribute :sub, Metanorma::Document::Components::Inline::SubElement,
                  collection: true
        attribute :sup, Metanorma::Document::Components::Inline::SupElement,
                  collection: true
        attribute :tt, Metanorma::Document::Components::Inline::TtElement,
                  collection: true
        attribute :fn, Metanorma::Document::Components::Inline::FnElement,
                  collection: true
        attribute :stem,
                  "Metanorma::Document::Components::Inline::StemInlineElement",
                  collection: true

        xml do
          mixed_content
          map_attribute "language", to: :language
          map_attribute "type", to: :_type
          map_attribute "format", to: :format
          map_content to: :content
          map_attribute "semx-id", to: :semx_id
          map_element "em", to: :em
          map_element "strong", to: :strong
          map_element "sub", to: :sub
          map_element "sup", to: :sup
          map_element "tt", to: :tt
          map_element "fn", to: :fn
          map_element "stem", to: :stem
        end

        json do
          map "_type", to: :_type
          map "language", to: :language
          map "value", to: :value,
                       with: { to: :write_value, from: :read_value }
        end

        # YAML and hashes share the original scalar value field, even
        # though the XML text now lives in an ordered collection of runs.
        title_fields = proc do
          map "_type", to: :_type
          map "language", to: :language
          map "format", to: :format
          map "value", to: :value,
                       with: { to: :write_value, from: :read_value }
          map "semx_id", to: :semx_id
          map "stem", to: :stem
        end
        yaml(&title_fields)
        hsh(&title_fields)

        # Cover and metadata consumers expect one string, including the
        # equations between text runs in presentation XML.
        def value
          return Array(content).join unless element_order&.any?(&:element?)

          Metanorma::Document::PlainText.call(for_display)
        end

        # Prepare plain text on a copy so XML retains the original formulas.
        def for_display
          return self unless Array(stem).any? { |item| item.math&.any? }

          dup.tap do |title|
            title.stem = stem.map { |item| display_stem(item) }
          end
        end

        def value=(text)
          return if Lutaml::Model::Utils.uninitialized?(text)

          # XML initializes the unmapped value after loading the text runs.
          initial = !@value_initialized
          @value_initialized = true
          return if text.nil? && initial

          value_set_for(:value)
          self.content = text.nil? ? [] : [text.to_s]
          clear_inline_content
        end

        def write_value(model, output)
          text = model.value
          return if text.empty? && Array(model.content).empty?

          output["value"] = text
        end

        def read_value(model, text)
          model.value = text.to_s
        end

        private

        def clear_inline_content
          self.element_order = nil
          %i[em strong sub sup tt fn stem].each do |name|
            public_send("#{name}=", [])
          end
        end

        def math_children(node)
          Metanorma::Html::Renderers::ElementOrderTraversal.children(node)
        end

        # Reading tokens in order loses operators expressed only by layout,
        # such as the bar in a fraction. An isotope's leading superscript
        # has an empty base, unlike a power.
        def linear_math?(node)
          case node
          when Mml::V3::Mi, Mml::V3::Mn, Mml::V3::Mo, Mml::V3::Mtext
            true
          when Mml::V3::Math, Mml::V3::Mrow, Mml::V3::Mstyle
            math_children(node).all? { |child| linear_math?(child) }
          when Mml::V3::Msub
            simple_subscript?(node)
          when Mml::V3::Msup
            leading_superscript?(node)
          end
        end

        # A single index like the r in M_r can follow its symbol directly.
        # A compound index needs the grouping in x_(i+1).
        def simple_subscript?(node)
          base, index = math_children(node)
          return false unless index.is_a?(Mml::V3::Mi) || index.is_a?(Mml::V3::Mn)

          linear_math?(base)
        end

        def leading_superscript?(node)
          base, exponent = math_children(node)
          Metanorma::Document::PlainText.call(base).empty? &&
            linear_math?(exponent)
        end

        def display_stem(item)
          expressions = Array(item.math)
          return item if expressions.empty?

          text = if expressions.all? { |math| linear_math?(math) }
                   linear_math_text(expressions)
                 else
                   structured_math_text(item)
                 end
          text.empty? ? item : item.class.new(text: [text])
        end

        # Leave a populated source for the shared extractor. With MathML
        # alone, use Plurimath to retain operators encoded by layout.
        def structured_math_text(item)
          source = Metanorma::Document::PlainText.call(item.asciimath)
          return "" unless source.empty?

          item.math.map do |math|
            Plurimath::Math.parse(math, :mathml).to_unicodemath
          end.join(" ")
        rescue Plurimath::Error
          ""
        end

        def linear_math_text(expressions)
          extractor = Metanorma::Document::PlainText::EXTRACTOR
          text = expressions.map do |math|
            extractor.extract_plain_text(math)
          end.join(" ")
          # Ignore pretty-print indentation and retain the invisible times
          # between a quantity and its unit as a space.
          text = text.gsub(/\s*\n\s*/, "").tr("\u2062", " ")
          extractor.normalize_math_text(text)
        end
      end
    end
  end
end
