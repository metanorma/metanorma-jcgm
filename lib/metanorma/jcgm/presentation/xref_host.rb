require_relative "init"
require_relative "base_convert"

module Metanorma
  module Jcgm
    module Presentation
    # Minimal xref host. The flavour's helper overrides are needed by
    # Xref through @klass (middle_clause, norm_ref_xpath); it renders no
    # output.
    class XrefHost < Metanorma::Presentation::Convert
      def initialize(options)
        @libdir = File.dirname(__FILE__)
        super
      end

      include Metanorma::Generic::BaseConvert
      include BaseConvert
      include Init
    end
  end
end
end
