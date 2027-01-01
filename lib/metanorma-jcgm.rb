require "metanorma-core"
require "metanorma/jcgm"
require "metanorma/jcgm/version"
require "metanorma/jcgm/presentation"

if defined? Metanorma::Registry
  require_relative "metanorma/jcgm"
  Metanorma::Registry.instance.register(Metanorma::Jcgm::Processor)
end
