RSpec.describe Site::Reservation do
  let(:now) { Time.utc(2026, 1, 1) }

  before { travel_to(now) }

  it "使っている間は、同じ相手サイトを予約できないこと" do
    described_class.acquire("example.com")

    expect { described_class.acquire("example.com") }
      .to raise_error(described_class::UnavailableError) { |e| expect(e.available_at).to eq(now + 1.minute) }
    expect { described_class.acquire("example.org") }.not_to raise_error
  end

  it "解放してから最短間隔が過ぎるまで、予約できないこと" do
    described_class.acquire("example.com").release

    expect { described_class.acquire("example.com") }
      .to raise_error(described_class::UnavailableError) { |e| expect(e.available_at).to eq(now + 10.seconds) }

    travel_to(now + 10.seconds)
    expect { described_class.acquire("example.com") }.not_to raise_error
  end

  it "延ばした時刻まで、予約できないこと" do
    reservation = described_class.acquire("example.com")
    reservation.postpone(now + 1.hour)
    reservation.release

    expect(Site.find_by(host: "example.com").next_available_at).to eq(now + 1.hour)
  end

  it "待つ処理には、重ならない時刻を順に割り当てること" do
    described_class.acquire("example.com").release

    turns = Array.new(3) do
      described_class.acquire("example.com")
    rescue described_class::UnavailableError => e
      e.turn_at - now
    end

    expect(turns).to eq([10, 25, 40])
  end

  it "長く接続を断られている間は、順番を割り当てないこと" do
    reservation = described_class.acquire("example.com")
    reservation.postpone(now + 1.hour)
    reservation.release

    expect { described_class.acquire("example.com") }
      .to raise_error(described_class::UnavailableError) { |e|
            expect(e).to have_attributes(turn_at: nil, available_at: now + 1.hour)
          }
  end

  it "期限が切れた予約は、あとから使い始めた処理の予約を解放しないこと" do
    stale = described_class.acquire("example.com")
    travel_to(now + 1.minute)
    described_class.acquire("example.com")

    stale.release

    expect { described_class.acquire("example.com") }.to raise_error(described_class::UnavailableError)
  end
end
