# frozen_string_literal: true

module Metanorma
  module Jcgm::Document
    module Metadata
      # Plain-text titles cannot carry markup. Read the MathML operands in
      # order, before a linear syntax adds quoting, grouping and font commands.
      module TitleMath
        SCRIPTS = {
          superscript: ["0123456789+−=()abcdefghijklmnoprstuvwxyz-",
                        "⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻⁼⁽⁾ᵃᵇᶜᵈᵉᶠᵍʰⁱʲᵏˡᵐⁿᵒᵖʳˢᵗᵘᵛʷˣʸᶻ⁻"],
          subscript: ["0123456789+−=()aehijklmnoprstuvx-",
                      "₀₁₂₃₄₅₆₇₈₉₊₋₌₍₎ₐₑₕᵢⱼₖₗₘₙₒₚᵣₛₜᵤᵥₓ₋"],
        }.freeze
        FRACTIONS = %w[¼ ½ ¾ ⅐ ⅑ ⅒ ⅓ ⅔ ⅕ ⅖ ⅗ ⅘ ⅙ ⅚ ⅛ ⅜ ⅝ ⅞].to_h do |glyph|
          [glyph.unicode_normalize(:nfkc), glyph]
        end.freeze

        module_function

        def render(node)
          return node if node.is_a?(String)

          children = node.each_mixed_content.to_a
          case node
          when Mml::V3::Mi, Mml::V3::Mn, Mml::V3::Mtext then children.join
          when Mml::V3::Mo then operator(children.join)
          when Mml::V3::Mspace then " "
          when Mml::V3::Math, Mml::V3::Mrow, Mml::V3::Mstyle then row(children)
          when Mml::V3::Msup, Mml::V3::Msub, Mml::V3::Msubsup
            base, sub, sup = children
            sub, sup = nil, sub if node.is_a?(Mml::V3::Msup)
            group(render(base)) + scripts([sub, sup])
          when Mml::V3::Mmultiscripts then multiscripts(children)
          when Mml::V3::Mfrac then fraction(*children)
          when Mml::V3::Msqrt then "√#{group(row(children))}"
          when Mml::V3::Semantics then render(children.first)
          else Plurimath::Math.parse(node.to_xml, :mathml).to_unicodemath
          end
        end

        def operator(symbol)
          return " " if symbol == "\u2062"
          return " #{symbol} " if %w[≈ = ≠ < > ≤ ≥ + − - ± ×].include?(symbol)

          symbol
        end

        def row(children)
          children.each_with_object(+"") do |child, text|
            part = render(child)
            # A measured value and its unit need a space, but adjacent
            # letters in a chemical symbol or formula belong together.
            text << " " if text.match?(/\d\z/) && part.match?(/\A[[:alpha:]]/)
            text << part
          end
        end

        def multiscripts(children)
          base, *pairs = children
          split = pairs.index { |child| child.is_a?(Mml::V3::Mprescripts) }
          return render(base) + scripts(pairs) unless split

          scripts(pairs.drop(split + 1)) + render(base) + scripts(pairs.take(split))
        end

        def scripts(pairs)
          pairs.each_slice(2).map do |sub, sup|
            script(sub, :subscript) + script(sup, :superscript)
          end.join
        end

        def script(node, position)
          return "" if node.nil? || node.is_a?(Mml::V3::None)

          text = render(node).strip
          from, to = SCRIPTS.fetch(position)
          return " (#{position} #{text})" unless text.delete(from).strip.empty?

          text.delete(" ").tr(from, to)
        end

        def fraction(top, bottom)
          a = render(top)
          b = render(bottom)
          return "#{group(a)}/#{group(b)}" unless [a, b].all? { |n| n.match?(/\A\d+\z/) }

          FRACTIONS.fetch("#{a}⁄#{b}") do
            script(a, :superscript) + "⁄" + script(b, :subscript)
          end
        end

        def group(text)
          text.match?(/\A[[:alnum:].]*\z/) ? text : "(#{text.strip})"
        end
      end
    end
  end
end
