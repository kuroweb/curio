class ChangeBriefCommentsOnEditionTopics < ActiveRecord::Migration[8.1]
  def change
    change_column_comment :edition_topics, :section,
                          from: "front は一面、main は主な話題、brief は短信", to: "front は一面、main は主な話題、brief はその他の話題"
    change_column_comment :edition_topics, :summary,
                          from: "LLM が書いた要約。NULL は短信", to: "LLM が書いた要約。NULL はその他の話題"
    change_column_comment :edition_topics, :reason,
                          from: "LLM が書いた、重要と見た理由。NULL は短信", to: "LLM が書いた、重要と見た理由。NULL はその他の話題"
  end
end
