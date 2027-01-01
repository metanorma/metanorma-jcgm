module Metanorma
  module Jcgm
    module Presentation
    class XMLConvert < Metanorma::Generic::PresentationXMLConvert
      def subclause?(target, type, from)
        (from&.include?(".") && type == "clause") ||
          type == "list" ||
          target&.delete("<>")&.match(/^IEV$|^IEC 60050-/)
      end

      # ISO has not bothered to communicate to us what most of these
      # span classes mean
      LOCALITY2SPAN = {
        annex: "citeapp",
        dunno: "citebase",
        dunno2: "citebib",
        dunno3: "citebox",
        dunno4: "citeen",
        dunno5: "citeeq",
        figure: "citefig",
        dunno6: "citefn",
        clause: "citesec",
        dunno7: "citesection",
        table: "citetbl",
        dunno8: "citetfn",
      }.freeze

      def locality_span_wrap(ret, type)
        type or return ret
        # Two-pointer trim: a quantified trim regex over library input is
        # quadratic on whitespace-heavy strings (CodeQL
        # rb/polynomial-redos).
        lead = 0
        lead += 1 while lead < ret.length && ret[lead].match?(/\s/)
        trail = ret.length
        trail -= 1 while trail > lead && ret[trail - 1].match?(/\s/)
        return ret if lead == trail

        ret = [ret[0...lead], ret[lead...trail], ret[trail..]]
        spanclass = LOCALITY2SPAN[type.to_sym] and
          ret[1] = "<span class='#{spanclass}'>#{ret[1]}</span>"
        ret.join
      end

      def eref_localities1(opt)
        opt[:type] == "anchor" and return nil
        opt[:type] = opt[:type].downcase
        ret = ""
        opt[:node]["droploc"] != "true" &&
          !subclause?(opt[:target], opt[:type], opt[:from]) and
          ret = eref_locality_populate(opt[:type], opt[:node], opt[:number])
        ret += " <esc>#{opt[:from]}</esc>" if opt[:from]
        ret += "&#x2013;<esc>#{opt[:upto]}</esc>" if opt[:upto]
        ret += ")" if opt[:type] == "list"
        ret = l10n(ret)
        locality_span_wrap(ret, opt[:type])
      end
    end
  end
end
end
