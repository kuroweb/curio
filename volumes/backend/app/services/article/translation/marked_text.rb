class Article
  module Translation
    # 印の付いた訳文を、原文の要素を使った HTML に戻す。訳文は文字としてだけ入れるので、LLM がタグや URL を足すことはない。
    class MarkedText
      SPLIT = /(#{SourceText::MARK.source.delete('()')})/

      # 印の数と、どの印の中にあるかが、原文と同じか。語順が変わるので、並びは問わない。
      def initialize(text, block:)
        @text = text
        @block = block
      end

      def valid?
        parents(@text) == parents(@block.text)
      end

      def replace
        @block.nodes.first.before(Nokogiri::XML::NodeSet.new(document, build))
        @block.nodes.each(&:unlink)
      end

      private

      # 印の番号ごとの、外側の印の番号。開きと閉じが合わなければ nil。
      def parents(text)
        open = []
        found = []
        matched = text.to_enum(:scan, SourceText::MARK).all? do
          closing, number, empty = Regexp.last_match.captures
          next open.pop == number if closing.present?

          found << [number, open.last.to_s, empty]
          open << number if empty.blank?
          true
        end
        found.sort if matched && open.empty?
      end

      def document
        @block.nodes.first.document
      end

      def build
        root = document.create_element("div")
        stack = [root]
        @text.split(SPLIT).each do |part|
          case part
          when SourceText::MARK then add(Regexp.last_match, stack)
          else stack.last.add_child(Nokogiri::XML::Text.new(part, document))
          end
        end
        root.children.to_a
      end

      def add(mark, stack)
        closing, number, empty = mark.captures
        return stack.pop if closing.present?

        copy = stack.last.add_child(@block.elements.fetch(number.to_i).dup)
        stack << inside(copy) if empty.blank?
      end

      # 訳文を入れる先。原文のものを使う要素では、LLM が返した中身を捨てる。
      def inside(copy)
        return document.create_element("div") if SourceText::KEPT.include?(copy.name)

        # dup(0) は属性も落とすので、複製してから中身を空にする。
        copy.tap { |element| element.children.unlink }
      end
    end
  end
end
