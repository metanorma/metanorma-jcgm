# frozen_string_literal: true

module Metanorma
  module Jcgm::Document
    module Metadata
      # Groups the parts of a document title for one language.
      class IsoLocalizedTitle < Lutaml::Model::Serializable
        # Language code (en, fr, ru, etc.)
        attribute :language, :string

        # Full title (type="main")
        attribute :title_full, AbstractTitle

        # Introductory component of title.
        attribute :title_intro, AbstractTitle

        # Main component of title.
        attribute :title_main, AbstractTitle

        # Title of document part, if applicable.
        attribute :title_part, AbstractTitle

        # Title part prefix (e.g., "Part 1")
        attribute :title_part_prefix, AbstractTitle

        # Amendment description text
        attribute :title_amd, AbstractTitle

        # Amendment prefix (e.g., "AMENDMENT 1")
        attribute :title_amendment_prefix, AbstractTitle
        attribute :semx_id, :string

        # Fallback for plain titles without structured parts
        attribute :content, :string

        # Compose all parts into a single title string
        def to_s
          join(&:value)
        end

        def join(&)
          parts = [title_intro, title_main || title_full].compact.map do |part|
            yield(part.for_display)
          end
          parts << prefixed_part(&) if title_part
          parts.empty? ? content.to_s : parts.join(" — ")
        end

        private

        def prefixed_part
          prefix = title_part_prefix && yield(title_part_prefix.for_display)
          prefix = prefix.to_s.strip
          part = yield(title_part.for_display)
          return part if prefix.empty?

          separator = prefix.end_with?(":") ? " " : ": "
          "#{prefix}#{separator}#{part}"
        end
      end
    end
  end
end
