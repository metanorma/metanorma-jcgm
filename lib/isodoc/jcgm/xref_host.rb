require_relative "init"
require_relative "base_convert"

module IsoDoc
  module Jcgm
    # Minimal xref host. The flavour's helper overrides are needed by
    # Xref through @klass (middle_clause, norm_ref_xpath); it renders no
    # output.
    class XrefHost < IsoDoc::Convert
      def initialize(options)
        @libdir = File.dirname(__FILE__)
        super
      end

      include IsoDoc::Generic::BaseConvert
      include BaseConvert
      include Init
    end
  end
end
