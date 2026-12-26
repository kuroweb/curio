RSpec.describe Article::Thumbnail::Converter do
  # WebP の可変長でない形式は、幅と高さを決まった位置に持つ。
  def size_of(webp)
    webp[webp.index("\x9D\x01\x2A".b) + 3, 4].unpack("v2")
  end

  def children
    Dir.children("/proc").grep(/\A\d+\z/).select { |pid| File.read("/proc/#{pid}/stat").split[3].to_i == Process.pid }
  end

  it "決まった大きさの WebP にすること" do
    [png, png(width: 300, height: 900), animated_gif(%i[striped striped])].each do |original|
      image = described_class.call(original)

      expect(image).to match(/\ARIFF.{4}WEBP/mn)
      expect(size_of(image)).to eq([352, 198])
    end
  end

  it "色を変えず、透過の部分には白を敷くこと" do
    averages = [[200, 30, 30], [200, 30, 30, 255], [200, 30, 30, 128]].map do |stripe|
      IO.popen(%w[vips avg stdin], "r+b") do |vips|
        vips.write(described_class.call(png(stripe:)))
        vips.close_write
        vips.read.to_f
      end
    end

    expect(averages).to match([be_within(5).of(171), be_within(5).of(171), be_within(5).of(213)])
  end

  it "動く画像の最初のコマが無地なら、途中のコマを使うこと" do
    expect(described_class.call(animated_gif(%i[plain
                                                striped]))).to eq(described_class.call(animated_gif(%i[striped
                                                                                                       striped])))
  end

  it "無地の画像を使わないこと" do
    [png(frames: [:plain]), animated_gif(%i[plain plain])].each do |original|
      expect { described_class.call(original) }.to raise_error(described_class::Error, "ほぼ無地の画像です")
    end
  end

  it "JPEG、PNG、GIF、WebP でない応答は、画像処理に渡さないこと" do
    allow(Process).to receive(:spawn)

    ['<svg xmlns="http://www.w3.org/2000/svg"/>', "%PDF-1.4", "<html></html>", "II*\0", ""].each do |original|
      expect { described_class.call(original) }.to raise_error(described_class::Error, "対応していない形式の画像です")
    end
    expect(Process).not_to have_received(:spawn)
  end

  it "画素数が多すぎる画像と、小さすぎる画像を使わないこと" do
    expect { described_class.call(png(width: 5000, height: 4001)) }.to raise_error(described_class::Error, /上限/)
    expect { described_class.call(png(width: 199, height: 199)) }.to raise_error(described_class::Error, /小さすぎ/)
  end

  it "途中で切れた画像や壊れた画像でも、例外の種類を揃えて失敗すること" do
    [png.first(60), "\xFF\xD8\xFF".b, "GIF89a".b + ("\xFF".b * 100), "RIFF\0\0\0\0WEBPVP8 ".b].each do |original|
      expect { described_class.call(original) }.to raise_error(described_class::Error, "画像を読み取れませんでした")
    end
  end

  it "時間切れなら、画像処理のプロセスを残さずに失敗すること" do
    stub_const("#{described_class}::TIME_LIMIT", 0.2)
    allow(Process).to receive(:spawn).and_wrap_original do |spawn, environment, *, **options|
      spawn.call(environment, "sleep", "30", **options)
    end

    expect { described_class.call(png) }.to raise_error(described_class::Error, /時間内/)
    expect(children).to be_empty
  end

  it "画像処理のプロセスに、接続情報の入った環境変数を渡さないこと" do
    allow(Process).to receive(:spawn).and_call_original

    described_class.call(png)

    expect(Process).to have_received(:spawn)
      .with({ "PATH" => anything, "VIPS_BLOCK_UNTRUSTED" => "1", "VIPS_CONCURRENCY" => "1" }, any_args,
            hash_including(unsetenv_others: true)).at_least(:once)
  end
end
