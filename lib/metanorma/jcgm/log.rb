module Metanorma
  module Jcgm
    class Converter
      JCGM_LOG_MESSAGES = {
        # rubocop:disable Naming/VariableNumber
        "JCGM_1": { category: "Document Attributes",
                    error: "%s is not a recognised committee",
                    severity: 1 },

        "JCGM_2": { category: "Document Attributes",
                    error: "%s is not a recognised si-aspect",
                    severity: 1 },
      }.freeze
      Ractor.make_shareable(JCGM_LOG_MESSAGES)
      # rubocop:enable Naming/VariableNumber

      def log_messages
        super.merge(JCGM_LOG_MESSAGES)
      end
    end
  end
end
