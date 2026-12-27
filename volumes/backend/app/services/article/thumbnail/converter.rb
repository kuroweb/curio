class Article
  module Thumbnail
    # 壊れた画像や悪意のある画像で worker が落ちないよう、時間とメモリを限った別のプロセスで処理する。
    class Converter
      WIDTH = 352
      HEIGHT = 198
      MIN_WIDTH = 200
      MIN_HEIGHT = 100
      MAX_PIXELS = 20_000_000
      # 画素の値の標準偏差がこれより小さい画像は、ほぼ無地に見える。
      MIN_DEVIATION = 10
      TIME_LIMIT = 10
      SIGNATURES = [
        /\A\xFF\xD8\xFF/n, /\A\x89PNG\r\n\x1A\n/n, /\AGIF8[79]a/n, /\ARIFF.{4}WEBP/mn
      ].freeze
      # 接続情報の入った環境変数は渡さない。
      SPAWN_OPTIONS = {
        in: File::NULL, err: File::NULL, unsetenv_others: true, rlimit_as: 512.megabytes, rlimit_cpu: TIME_LIMIT
      }.freeze
      # 同時に処理すると、その数だけメモリを使う。
      LOCK = Mutex.new

      class Error < StandardError
      end

      class TimeoutError < Error
      end

      def self.call(...)
        new(...).call
      end

      def initialize(original)
        @original = original.b
      end

      def call
        raise Error, "対応していない形式の画像です" if SIGNATURES.none? { |signature| signature.match?(@original) }

        LOCK.synchronize do
          Dir.mktmpdir do |directory|
            Timeout.timeout(TIME_LIMIT) { convert(directory) }
          end
        end
      rescue Timeout::Error
        raise TimeoutError, "画像を時間内に処理できませんでした"
      end

      private

      def convert(directory)
        input = File.join(directory, "input")
        output = File.join(directory, "output.webp")
        File.binwrite(input, @original)
        # 動く画像の最初のコマは、真っ白なことがある。
        [0, page_count(input) / 2].uniq.each do |page|
          resize(input, page, output)
          return File.binread(output) if run("vips", "deviate", output).to_f >= MIN_DEVIATION
        end
        raise Error, "ほぼ無地の画像です"
      end

      def page_count(input)
        header = run("vipsheader", "-a", input).b
        width, height = %w[width height].map { |name| header[/^#{name}: (\d+)/, 1].to_i }
        raise Error, "画像の画素数が上限を超えています" if width * height > MAX_PIXELS
        raise Error, "画像が小さすぎます" if width < MIN_WIDTH || height < MIN_HEIGHT

        header[/^n-pages: (\d+)/, 1].to_i
      end

      def resize(input, page, output)
        source = page.zero? ? input : "#{input}[page=#{page}]"
        resized = "#{output}.png"
        run("vipsthumbnail", source, "--size", "#{WIDTH}x#{HEIGHT}", "--smartcrop", "centre", "-o", resized)
        save(resized, "#{output}[Q=75,strip]")
      end

      # flatten は、透過のない画像でも最後の色を透過とみなす。
      def save(resized, output)
        transparent = run("vipsheader", "-f", "bands", resized).to_i.even?
        operation = transparent ? %w[flatten --background 255] : %w[copy]
        run("vips", *operation, resized, output)
      end

      def run(*command)
        reader, writer = IO.pipe
        environment = { "PATH" => ENV.fetch("PATH"), "VIPS_BLOCK_UNTRUSTED" => "1", "VIPS_CONCURRENCY" => "1" }
        pid = Process.spawn(environment, *command, out: writer, **SPAWN_OPTIONS)
        writer.close
        result = reader.read
        status = Process.wait2(pid).last
        pid = nil
        status.success? ? result : raise(Error, "画像を読み取れませんでした")
      ensure
        stop(pid) if pid
        [reader, writer].each(&:close)
      end

      def stop(pid)
        Process.kill(:KILL, pid)
        Process.wait(pid)
      end
    end
  end
end
