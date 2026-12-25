FROM ruby:4.0.10-trixie

WORKDIR /app

COPY Gemfile Gemfile.lock ./
RUN bundle install --jobs 4

EXPOSE 3000
CMD ["bundle", "exec", "puma"]
