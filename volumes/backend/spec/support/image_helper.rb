module ImageHelper
  COLOR_TYPES = { 1 => 0, 3 => 2, 4 => 6 }.freeze

  # stripe は縞の片方の色で、もう片方は白。値の数で、白黒、RGB、透過付きの RGB になる。
  # frames の1つが1コマになる。:plain は白一色、:striped は縞模様。
  def png(width: 400, height: 225, frames: [:striped], stripe: [0])
    white = stripe.map { 255 }
    rows = frames.flat_map { |frame| png_rows(width, height, white, frame == :plain ? white : stripe) }
    png_file([width, height * frames.size, 8, COLOR_TYPES.fetch(stripe.size), 0, 0, 0].pack("N2C5"), rows)
  end

  def animated_gif(frames)
    Dir.mktmpdir do |directory|
      File.binwrite("#{directory}/frames.png", png(frames:))
      gif = "#{directory}/frames.gif"
      system("vips", "gifsave", "#{directory}/frames.png", gif, "--page-height", "225", exception: true)
      File.binread(gif)
    end
  end

  private

  def png_file(header, rows)
    chunks = { "IHDR" => header, "IDAT" => Zlib.deflate(rows.join), "IEND" => "" }
    "\x89PNG\r\n\x1A\n".b + chunks.map { |type, data| png_chunk(type, data) }.join
  end

  def png_rows(width, height, white, stripe)
    Array.new(height) { |row| "\0".b + ((row % 20 < 10 ? white : stripe).pack("C*") * width) }
  end

  def png_chunk(type, data)
    [data.bytesize].pack("N") + type.b + data + [Zlib.crc32(type.b + data)].pack("N")
  end
end

RSpec.configure { |config| config.include ImageHelper }
