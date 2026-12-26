FROM ruby:4.0.10-trixie

WORKDIR /app

RUN apt-get update \
  && apt-get install -y --no-install-recommends libvips-tools \
  && rm -rf /var/lib/apt/lists/*

COPY Gemfile Gemfile.lock ./
RUN bundle install --jobs 4

EXPOSE 3000
CMD ["bundle", "exec", "puma"]
