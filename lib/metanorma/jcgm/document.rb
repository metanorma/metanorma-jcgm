# frozen_string_literal: true

require "metanorma/standoc"
# Forward-declare parent namespace so this file is safe to require
# directly (without first requiring metanorma/jcgm.rb).
module Metanorma
  module Jcgm
  end
end

require_relative "flavor_data"

module Metanorma
  module Jcgm::Document
    autoload :Metadata, "metanorma/jcgm/document/metadata"
    autoload :Root, "metanorma/jcgm/document/root"
  end
end

require "metanorma-core"
require "metanorma-generic"
require "metanorma/document"
require "metanorma/jcgm/html"
require_relative "processor"

Metanorma::Core::Flavors.register(
  Metanorma::Core::Flavor.new(
    name: :jcgm,
    gem: "metanorma-jcgm",
    model_root: Metanorma::Jcgm::Document::Root,
    processor: Metanorma::Jcgm::Processor,
    pubid_module: :"Pubid::Bipm",
    publisher_abbr: Metanorma::Jcgm::FlavorData.publisher_abbr,
    doctype_map: Metanorma::Jcgm::FlavorData.doctype_map,
    renderers: { html: Metanorma::Jcgm::Html::Renderer },
  ),
)

if defined?(Metanorma::Registers::Setup.setup_jcgm_register)
  Metanorma::Registers::Setup.setup_jcgm_register
end
