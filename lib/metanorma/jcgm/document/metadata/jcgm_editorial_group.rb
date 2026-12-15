# frozen_string_literal: true

module Metanorma
  module Jcgm::Document
    module Metadata
      class JcgmCommittee < Lutaml::Model::Serializable
        attribute :acronym, :string
        attribute :variant,
                  Metanorma::Document::Components::DataTypes::LocalizedString,
                  collection: true

        xml do
          element "committee"
          map_attribute "acronym", to: :acronym
          map_element "variant", to: :variant
        end
      end

      class JcgmEditorialGroup < Lutaml::Model::Serializable
        attribute :committee, JcgmCommittee, collection: true

        xml do
          element "editorialgroup"
          map_element "committee", to: :committee
        end
      end
    end
  end
end
