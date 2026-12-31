# frozen_string_literal: true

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
        # BIPM SI MEP part titles embed the recommended frequency.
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
          map_element "stem", to: :stem
        end

        json do
          map "_type", to: :_type
          map "language", to: :language
          map "value", to: :value,
                       with: { to: :write_json_value, from: :read_json_value }
        end

        # Cover and metadata consumers expect one string, including the
        # equations between text runs in presentation XML.
        def value
          return Array(content).join if Array(stem).empty?

          Metanorma::Document::PlainText.call(self)
        end

        def value=(text)
          return if Lutaml::Model::Utils.uninitialized?(text)

          # XML initializes the unmapped value after loading the text runs.
          initial = !@value_initialized
          @value_initialized = true
          return if text.nil? && initial

          value_set_for(:value)
          self.content = text.nil? ? [] : [text.to_s]
          self.element_order = nil
          self.stem = []
        end

        def write_json_value(model, json)
          text = model.value
          json["value"] = text unless text.empty? && Array(model.content).empty?
        end

        def read_json_value(model, text)
          model.value = text.to_s
        end
      end
    end
  end
end
