require "metanorma-core"
require "metanorma/jcgm"
require "metanorma/jcgm/version"
require "isodoc/jcgm"

require "asciidoctor" unless defined? Asciidoctor::Converter

if defined? Metanorma::Registry
  require_relative "metanorma/jcgm"
  Metanorma::Registry.instance.register(Metanorma::Jcgm::Processor)
end
