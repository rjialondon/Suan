# encoding: utf-8
# 公式只写在术解中。页面与机读共用此处的分段，不参与起卷、计算或判题。
module Suan
  module Formula
    def self.read(file)
      raise ArgumentError, '术名有误' unless /\A\p{Han}+\z/.match?(file)
      path = File.join(__dir__,'..','术',file+'.md')
      parts = File.read(path,encoding: 'UTF-8').split(/^## 现代数学公式\n/,-1)
      raise "#{file} 须有一节现代数学公式" unless parts.size == 2
      blocks = parts.last.split(/^## /,2).first.strip.split(/\n{2,}/).map do |block|
        if (m = /\A\$\$\n([^\n$]+)\n\$\$\z/.match(block))
          {tex: m[1]}
        else
          raise "#{file} 公式须单独成段" if block.include?('$')
          {text: block}
        end
      end
      raise "#{file} 缺公式或说明" unless blocks.any? { |b| b[:tex] } && blocks.any? { |b| b[:text] }
      blocks
    end

    # 仅处理本仓术解实际用的记号，未知记号报错，不能直接混入 HTML。
    class MathML
      OPS = {
        '+' => '+', '-' => '−', '=' => '=', '<' => '&lt;', '>' => '&gt;', ',' => ',',
        '/' => '/', '(' => '(', ')' => ')', '[' => '[', ']' => ']', '|' => '|',
        '\times' => '×', '\cdot' => '⋅', '\pm' => '±', '\ne' => '≠', '\ge' => '≥',
        '\le' => '≤', '\equiv' => '≡', '\approx' => '≈', '\dots' => '…', '\ldots' => '…',
        '\lceil' => '⌈', '\rceil' => '⌉', '\lfloor' => '⌊', '\rfloor' => '⌋',
        '\bmod' => 'mod', '\sum' => '∑', '\prod' => '∏'
      }.freeze

      def initialize(tex)
        @tokens = tex.scan(/\\[a-zA-Z]+|[0-9]+|\S/).reverse
      end

      def render
        "<math xmlns=\"http://www.w3.org/1998/Math/MathML\" display=\"block\">#{row}</math>"
      end

      private

      def row(ending=nil)
        body = +''
        until @tokens.last == ending
          limits = %w[\sum \prod].include?(@tokens.last)
          node = atom
          lower = upper = nil
          while %w[_ ^].include?(@tokens.last)
            if @tokens.pop == '_'
              raise '重复下标' if lower
              lower = atom
            else
              raise '重复上标' if upper
              upper = atom
            end
          end
          if lower || upper
            tags = limits ? %w[munder mover munderover] : %w[msub msup msubsup]
            tag = lower && upper ? tags[2] : (lower ? tags[0] : tags[1])
            node = "<#{tag}>#{node}#{lower}#{upper}</#{tag}>"
          end
          body << node
        end
        @tokens.pop if ending
        raise '空公式' if body.empty?
        "<mrow>#{body}</mrow>"
      end

      def atom
        t = @tokens.pop
        case t
        when '{' then row('}')
        when '\frac' then "<mfrac>#{atom}#{atom}</mfrac>"
        when '\sqrt'
          return "<msqrt>#{atom}</msqrt>" unless @tokens.last == '['
          @tokens.pop
          degree = row(']')
          "<mroot>#{atom}#{degree}</mroot>"
        when '\pmod' then "<mrow><mspace width=\"0.5em\"/><mo>(</mo><mi>mod</mi><mspace width=\"0.3em\"/>#{atom}<mo>)</mo></mrow>"
        when '\quad' then '<mspace width="1em"/>'
        when '\qquad' then '<mspace width="2em"/>'
        when '\pi' then '<mi>π</mi>'
        when '\Delta' then '<mi>Δ</mi>'
        when '\gcd','\max','\min' then "<mi>#{t[1..-1]}</mi>"
        when /\A[0-9]+\z/ then "<mn>#{t}</mn>"
        when /\A[a-zA-Z]\z/ then "<mi>#{t}</mi>"
        else
          raise "公式有缺项或不支持的符号 #{t.inspect}" unless OPS.key?(t)
          "<mo>#{OPS.fetch(t)}</mo>"
        end
      end
    end
  end
end
