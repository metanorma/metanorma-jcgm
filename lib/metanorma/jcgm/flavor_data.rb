# frozen_string_literal: true

require "metanorma-taste"

module Metanorma
  module Jcgm
    # The data directory shipped by this gem: the flavor config, theme
    # profile, templates, label styles and brand assets.
    DATA_DIR = File.expand_path("../../../data/jcgm", __dir__).freeze

    # The JCGM flavor's own document configuration (data/jcgm/config.yaml):
    # the document-attribute overrides on top of the flavor's metanorma.yml
    # identity. The data models are metanorma-taste's Taste::TasteConfig and
    # Taste::Base, used as plain data: JCGM is a direct flavor, not a taste,
    # and registers nothing with Metanorma::TasteRegister.
    module FlavorData
      class << self
        # The Taste::Base data model built from config.yaml, with file
        # paths resolved against this gem's data/jcgm directory.
        def data
          @data ||= Metanorma::Taste::Base.new(:jcgm, config,
                                               directory: DATA_DIR)
        end

        def config
          @config ||= Metanorma::Taste::TasteConfig.from_yaml(
            File.read(File.join(DATA_DIR, "config.yaml"), encoding: "UTF-8"),
          )
        end

        def publisher_abbr
          config.base_override&.value_attributes&.publisher_abbr
        end

        # The publisher-logo asset declared in config.yaml, resolved to the
        # file carried in this gem's data/jcgm directory.
        def publisher_logo_path
          filename = config.base_override&.filename_attributes&.publisher_logo
          filename && File.join(DATA_DIR, filename)
        end

        def fonts_manifest
          config.base_override&.fonts_manifest || {}
        end

        # The flavor's doctype vocabulary: flavor doctype => base doctype,
        # read from config.yaml's doctypes.
        def doctype_map
          Array(config.doctypes).each_with_object({}) do |doctype, map|
            doctype.taste or next
            doctype.base or next
            map[doctype.taste.to_sym] = doctype.base.to_sym
          end
        end
      end
    end
  end
end
