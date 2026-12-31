# frozen_string_literal: true

module Metanorma
  module Jcgm::Document
    module Metadata
      # Plain-text titles cannot carry markup. Read the MathML operands in
      # order, before a linear syntax adds quoting, grouping and font commands.
      module TitleMath
        class InvalidOperands < StandardError; end

        SCRIPTS = {
          superscript: ["0123456789+−=()abcdefghijklmnoprstuvwxyz-",
                        "⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻⁼⁽⁾ᵃᵇᶜᵈᵉᶠᵍʰⁱʲᵏˡᵐⁿᵒᵖʳˢᵗᵘᵛʷˣʸᶻ⁻"],
          subscript: ["0123456789+−=()aehijklmnoprstuvx-",
                      "₀₁₂₃₄₅₆₇₈₉₊₋₌₍₎ₐₑₕᵢⱼₖₗₘₙₒₚᵣₛₜᵤᵥₓ₋"],
        }.freeze
        SCRIPT_GLYPHS = SCRIPTS.values.map(&:last).join.freeze
        FRACTIONS = %w[¼ ½ ¾ ⅐ ⅑ ⅒ ⅓ ⅔ ⅕ ⅖ ⅗ ⅘ ⅙ ⅚ ⅛ ⅜ ⅝ ⅞].to_h do |glyph|
          [glyph.unicode_normalize(:nfkc), glyph]
        end.freeze
        ROOTS = { "2" => "√", "3" => "∛", "4" => "∜" }.freeze
        ACCENTS = {
          "¯" => "\u0304", "‾" => "\u0305", "→" => "\u20D7",
          "^" => "\u0302", "ˆ" => "\u0302", "~" => "\u0303",
          "." => "\u0307", ".." => "\u0308", "¨" => "\u0308",
        }.freeze
        LARGE_OPERATORS = %w[∑ ∏ ∐ ∫ ∬ ∭ ∮ ∯ ∰ ⋂ ⋃ lim max min].freeze
        SIGNS = %w[+ − ± ∓].freeze
        INFIX = (SIGNS + %w[≈ = ≠ < > ≤ ≥ × ÷]).freeze
        INVISIBLE_TIMES = "\u2062"

        module_function

        def render(node)
          return node if node.is_a?(String)

          children = operands(node)
          case node
          when Mml::V3::Mi, Mml::V3::Mn, Mml::V3::Mtext, Mml::V3::Mo
            children.join
          when Mml::V3::Mspace then " "
          when Mml::V3::Mover then overscript(*children)
          when Mml::V3::Msup then scripted(children.first, nil, children.last)
          when Mml::V3::Msub, Mml::V3::Msubsup, Mml::V3::Munder, Mml::V3::Munderover
            scripted(*children)
          when Mml::V3::Mmultiscripts then multiscripts(children)
          when Mml::V3::Mfenced then fenced(node, children)
          when Mml::V3::Mfrac then fraction(*children)
          when Mml::V3::Msqrt then "√#{group(node, row(children))}"
          when Mml::V3::Mroot then root(*children)
          when Mml::V3::Mtable then children.map { |row| render(row) }.join("; ")
          when Mml::V3::Mtr, Mml::V3::Mlabeledtr
            children.map { |cell| render(cell) }.join(", ")
          when Mml::V3::Semantics then render(children.first)
          when Mml::V3::Math
            # Keep invisible times until scripts have been rendered. Between
            # a measured value and its unit only a space should remain.
            row(children).tr(INVISIBLE_TIMES, " ")
          when Mml::V3::Mrow, Mml::V3::Mstyle, Mml::V3::Mtd
            row(children)
          else Plurimath::Math.parse(node.to_xml, :mathml).to_unicodemath
          end
        end

        # An incomplete AsciiMath expression can still produce a MathML
        # element. Let the stem fall back to its source before interpreting it.
        def operands(node)
          children = node.each_mixed_content.to_a
          case node
          when Mml::V3::Mfrac, Mml::V3::Mroot, Mml::V3::Mover, Mml::V3::Munder,
               Mml::V3::Msup, Mml::V3::Msub
            raise InvalidOperands unless children.size == 2
          when Mml::V3::Msubsup, Mml::V3::Munderover
            raise InvalidOperands unless children.size == 3
          when Mml::V3::Msqrt, Mml::V3::Mmultiscripts, Mml::V3::Semantics
            raise InvalidOperands if children.empty?
          end
          children
        end

        def operator(symbol, preceding)
          return "#{symbol} " if LARGE_OPERATORS.include?(symbol)

          symbol = "−" if symbol == "-"
          return symbol unless INFIX.include?(symbol)

          previous = preceding.rstrip
          if SIGNS.include?(symbol) &&
              (previous.empty? || previous.end_with?(*INFIX, "(", "[", "{", ",", "/"))
            return symbol
          end

          " #{symbol} "
        end

        def row(children)
          previous = ""
          previous_node = nil
          children.each_with_object(+"") do |child, text|
            part = render(child)
            part = operator(part, text) if child.is_a?(Mml::V3::Mo)
            next if part.empty?

            if separate?(previous, part) && !joined_symbols?(previous_node, child)
              text << " "
            end
            text << part
            previous = part
            previous_node = child
          end
        end

        def separate?(previous, part)
          return false if previous.empty? || !part.match?(/\A[[:alnum:]°]/)
          return true if previous == "\u2061" ||
            Plurimath::Mathml::Constants.named_function_word?(previous)

          # A standalone mass number precedes its isotope symbol (⁸⁷Rb).
          return false if previous.match?(/\A[⁰¹²³⁴⁵⁶⁷⁸⁹]+\z/)

          SCRIPT_GLYPHS.include?(previous[-1]) ||
            previous.match?(/(?:\p{N}|\)|[_^][[:alnum:]]+)\z/)
        end

        # Standoc writes the element symbols in H₂O as two text runs. An
        # identifier followed by a unit (T₂ K) still needs a separator.
        def joined_symbols?(left, right)
          left.is_a?(Mml::V3::Msub) && right.is_a?(Mml::V3::Mtext) &&
            left.each_mixed_content.first.is_a?(Mml::V3::Mtext)
        end

        def fenced(node, children)
          separators = (node.separators || ",").gsub(/\s/, "")
          text = (node.open || "(").dup
          children.each_with_index do |child, index|
            if index.positive? && !separators.empty?
              # MathML repeats the last separator for any remaining gaps.
              text << (separators[index - 1] || separators[-1]) << " "
            end
            text << render(child)
          end
          text << (node.close || ")")
        end

        def root(radicand, index)
          degree = render(index)
          radical = ROOTS.fetch(degree) { "#{script(degree, :superscript)}√" }
          radical + group(radicand)
        end

        def overscript(base, mark)
          symbol = render(mark)
          accent = ACCENTS[symbol]
          return scripted(base, nil, symbol) unless accent

          (render(base) + accent).unicode_normalize(:nfc)
        end

        def scripted(base, sub, sup = nil)
          text = render(base)
          suffix = scripts([sub, sup])
          if LARGE_OPERATORS.include?(text) ||
              Plurimath::Mathml::Constants.named_function_word?(text)
            return "#{text}#{suffix} "
          end

          group(base, text) + suffix
        end

        def multiscripts(children)
          base, *pairs = children
          split = pairs.index { |child| child.is_a?(Mml::V3::Mprescripts) }
          return group(base) + scripts(pairs) unless split

          scripts(pairs.drop(split + 1)) + group(base) + scripts(pairs.take(split))
        end

        def scripts(pairs)
          pairs.each_slice(2).map do |sub, sup|
            script(sub, :subscript) + script(sup, :superscript)
          end.join
        end

        def script(node, position)
          return "" if node.nil? || node.is_a?(Mml::V3::None)

          # Make multiplication explicit before removing spaces for Unicode
          # scripts, otherwise adjacent numeric factors become one number.
          text = render(node).strip.gsub(INVISIBLE_TIMES, " × ")
          return "°" if position == :superscript && %w[∘ °].include?(text)

          from, to = SCRIPTS.fetch(position)
          unless text.delete(from).strip.empty?
            marker = position == :subscript ? "_" : "^"
            return marker + group(node, text)
          end

          text.delete(" ").tr(from, to)
        end

        def fraction(top, bottom)
          a = render(top)
          b = render(bottom)
          unless [a, b].all? { |n| n.match?(/\A\d+\z/) }
            return "#{group(top, a)}/#{group(bottom, b)}"
          end

          FRACTIONS.fetch("#{a}⁄#{b}") do
            script(a, :superscript) + "⁄" + script(b, :subscript)
          end
        end

        def group(node, text = render(node))
          if node.is_a?(Mml::V3::Mfenced) && node.open != "" && node.close != ""
            return text
          end
          return text if text.match?(/\A\|[^|]+\|\z/)
          return text if text.match?(/\A[[:alnum:].]*\z/) && !compound?(node)

          "(#{text.strip})"
        end

        # Two adjacent identifiers form a product even if their text looks
        # like a single identifier. A wrapper around one token is still atomic.
        def compound?(node)
          case node
          when Mml::V3::Mrow, Mml::V3::Mstyle, Mml::V3::Msqrt
            children = node.each_mixed_content.to_a
            children.size > 1 || compound?(children.first)
          else false
          end
        end
      end
    end
  end
end
