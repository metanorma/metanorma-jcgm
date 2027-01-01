# frozen_string_literal: true

module Metanorma
  module Jcgm::Document
    module Metadata
      class JcgmBibDataExtensionType < IsoBibDataExtensionType
        attribute :structuredidentifier, JcgmStructuredIdentifier
        attribute :si_aspect, :string
        attribute :editorial_group, JcgmEditorialGroup
        attribute :comment_period, ::Relaton::Bipm::CommentPeriod

        xml do
          element "ext"
          map_element "comment-period", to: :comment_period
          map_element "structuredidentifier", to: :structuredidentifier
          map_element "si-aspect", to: :si_aspect
          map_element "editorialgroup", to: :editorial_group
        end
      end
    end
  end
end
