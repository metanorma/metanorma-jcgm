# frozen_string_literal: true

require "metanorma/standoc"
# Forward-declare parent namespace so this file is safe to require
# directly (without first requiring metanorma/jcgm.rb).
module Metanorma
  module Jcgm
  end
end

module Metanorma
  module Jcgm::Document
    autoload :Builder, "metanorma/jcgm/document/builder"
    autoload :Metadata, "metanorma/jcgm/document/metadata"
    autoload :Root, "metanorma/jcgm/document/root"
  end
end

require "metanorma-core"
require "metanorma/document"
require "metanorma/jcgm/html"

Metanorma::Core::Flavors.register(
  Metanorma::Core::Flavor.new(
    name: :jcgm,
    gem: "metanorma-jcgm",
    model_root: Metanorma::Jcgm::Document::Root,
    processor: defined?(Metanorma::Jcgm::Processor) ? Metanorma::Jcgm::Processor : nil,
    pubid_module: :"Pubid::Bipm",
    renderers: { html: Metanorma::Jcgm::Html::Renderer },
  ),
)

if defined?(Metanorma::Registers::Setup.setup_jcgm_register)
  Metanorma::Registers::Setup.setup_jcgm_register
end
