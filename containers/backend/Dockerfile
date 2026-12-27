FROM ruby:4.0.10-trixie

WORKDIR /app

RUN apt-get update \
  && apt-get install -y --no-install-recommends libvips-tools \
  && rm -rf /var/lib/apt/lists/*

# 鍵の指紋が公式の手順の値と同じことを確かめ、その鍵をチェックサムで固定している。
ADD --checksum=sha256:bd70a5e4a268002704024ceba7f8446024114e94f3f0bdd11c23a9e592be81c6 --chmod=644 \
  https://downloads.claude.ai/keys/claude-code.asc /etc/apt/keyrings/claude-code.asc
# apt で入れた Claude Code は、自分では更新しない。
RUN echo "deb [signed-by=/etc/apt/keyrings/claude-code.asc] https://downloads.claude.ai/claude-code/apt/latest latest main" \
    > /etc/apt/sources.list.d/claude-code.list \
  && apt-get update \
  && apt-get install -y --no-install-recommends claude-code=2.1.357-1 \
  && rm -rf /var/lib/apt/lists/*

COPY Gemfile Gemfile.lock ./
RUN bundle install --jobs 4

EXPOSE 3000
CMD ["bundle", "exec", "puma"]
