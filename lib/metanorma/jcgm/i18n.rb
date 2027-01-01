module Metanorma
  module Jcgm
    class I18n < Metanorma::Generic::I18n
      def configuration
        Metanorma::Jcgm.configuration
      end
    end
  end
end
