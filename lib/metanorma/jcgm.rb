require "metanorma-core"
require "metanorma/jcgm/document"
require "metanorma-generic"
require "metanorma/jcgm/processor"
require "metanorma/jcgm/converter"
require "metanorma/jcgm/cleanup"
require "metanorma/jcgm/validate"

module Metanorma
  module Jcgm
    autoload :CitationStyle, "metanorma/jcgm/citation_style"

    def self.fonts_used
      {
        html: ["Times New Roman", "STIX", "Courier New"],
        pdf: ["Arial", "Times New Roman", "Work Sans", "STIX"],
      }
    end

    class Configuration < Metanorma::Generic::Configuration
      def initialize(*args)
        super
        html_configs ||= File.join(File.expand_path("config", __dir__),
                                   "jcgm_html.yml")
      end
    end

    class << self
      extend Forwardable

      # The flavor configuration lives on the current Ractor's Context, not
      # in a module ivar, so a worker Ractor never reads main-Ractor state.
      def configuration
        configs = Metanorma::Context.current.fetch(:flavor_configurations) { {} }
        configs[self] ||= Configuration.new
      end

      def configuration=(config)
        configs = Metanorma::Context.current.fetch(:flavor_configurations) { {} }
        configs[self] = config
      end

      Configuration::CONFIG_ATTRS.each do |attr_name|
        def_delegator :configuration, attr_name
      end

      def configure
        yield(configuration)
      end
    end

    configure {}
    autoload :Document, "metanorma/jcgm/document"
  end
end
Metanorma::Registry.instance.register(Metanorma::Jcgm::Processor)

# Registry styling: the flavor owns its index theme, registered
# programmatically with the metanorma-document theme system. The data
# directory is the flavor's HTML theme home (theme.yaml + templates +
# assets), so Theme.load(:jcgm) resolves here.
begin
  require "metanorma/html"
  Metanorma::Html::Theme.register_themes_dir(
    File.expand_path("jcgm/themes", __dir__),
  )
  Metanorma::Html::Theme.register_theme_dir(Metanorma::Jcgm::DATA_DIR)
rescue LoadError
  # metanorma-document unavailable; registry styling inert
end
