class RewriteReadingAidsFromBodyHtml < ActiveRecord::Migration[8.1]
  MAX_COUNT = 20
  # 入れ替わる前の worker が始めると、途中で止められる。
  WAIT = 15.minutes

  # 画面に出す本文が HTML に替わり、替わる前に書いた日本語訳と詳しい要点は、画面に出なくなった。
  def up
    aids = ArticleReadingAid.where.not(content: nil).includes(article: :content).select { |aid| outdated?(aid) }
    return say("#{aids.size}件あるので、書き直さない") if aids.size > MAX_COUNT

    aids.each { |aid| rewrite(aid) }
    say("#{aids.size}件を書き直す")
  end

  def down; end

  private

  def outdated?(aid)
    body = aid.article.content&.displayed_body
    !aid.written_from?(body) && Article::ReadingAid::Kind.fetch(aid.kind).available?(body)
  end

  # 始めるまでの時間を、途中で止まったとみなすまでの時間に数えない。
  def rewrite(aid)
    source_digest = ArticleReadingAid.digest_of(aid.article.content.displayed_body)
    aid.destroy!
    created = aid.article.reading_aids.create!(kind: aid.kind, source_digest:, created_at: WAIT.from_now)
    Article::ReadingAid::RunJob.set(wait: WAIT).perform_later(created.id)
  end
end
