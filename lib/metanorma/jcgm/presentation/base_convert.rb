require "metanorma/presentation"

module Metanorma
  module Jcgm
    module Presentation
    module BaseConvert
      def configuration
        Metanorma::Jcgm.configuration
      end

      def middle_clause(_docxml)
        "//clause[parent::sections][not(@type = 'scope')]" \
          "[not(descendant::terms)][not(descendant::references)]"
      end

      def term_cleanup(docxml)
        docxml
      end

      def table_footnote?(node)
        super && !node.ancestors.map(&:name).include?("quote")
      end
    end
  end
end
end
