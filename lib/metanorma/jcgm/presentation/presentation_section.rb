module Metanorma
  module Jcgm
    module Presentation
    class XMLConvert < Metanorma::Generic::PresentationXMLConvert
      def middle_title_template
        middle_title_main + middle_title_amd
      end

      def middle_title_main
        <<~OUTPUT
          <p class='zzSTDTitle1'><span class='boldtitle'>{{ doctitleintro -}}
          {% if doctitleintro and doctitlemain %} &#x2014; {% endif %}{{ doctitlemain -}}
          {% if doctitlemain %}{% if doctitlepart or doctitlecomplementary %} &#x2014; {% endif %}{% endif -%}
          </span>#{middle_title_part}</p>
        OUTPUT
      end

      def middle_title_part
        <<~OUTPUT.strip
          {% if doctitlecomplementary %}<span class='boldtitle'>{{ doctitlecomplementary }}</span>
          {% elsif doctitlepart -%}
            {% if doctitlepartlabel %}<span class='nonboldtitle'>{{ doctitlepartlabel }}:</span>{% endif -%}
          <span class='boldtitle'>{{ doctitlepart }}</span>{% endif %}
        OUTPUT
      end

      def middle_title_amd
        <<~OUTPUT
          {% if doctitleamdlabel %}<p class='zzSTDTitle2'>{{ doctitleamdlabel -}}
            {% if doctitleamd %}: {{doctitleamd}}{% endif -%}
            </p>{% endif %}
          {% if doctitlecorrlabel %}<p class='zzSTDTitle2'>{{ doctitlecorrlabel }}</p>{% endif %}
        OUTPUT
      end
    end
  end
end
end
