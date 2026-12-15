# frozen_string_literal: true

module Metanorma
  module Jcgm::Document
    module Metadata
      class JcgmBibliographicItem < IsoBibliographicItem
        attribute :ext, JcgmBibDataExtensionType
        attribute :depiction, DepictionElement

        xml do
          element "bibdata"
          map_element "depiction", to: :depiction
        end
      end
    end
  end
end
