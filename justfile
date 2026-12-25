# シェルに残った値は .env より優先され、別の環境を操作してしまう。
unexport COMPOSE_PROJECT_NAME
unexport COMPOSE_FILE
unexport COMPOSE_ENV_FILES
unexport COMPOSE_DISABLE_ENV_FILE

_list:
    @just --list --unsorted

_setup:
    @scripts/worktree.sh setup

prepare: _setup
    docker compose run --rm --build api bin/rails db:prepare
    just up

up: _setup
    docker compose up -d --build --wait

reinstall: _setup
    docker compose up -d --build --renew-anon-volumes --wait

down:
    docker compose down

ps:
    docker compose ps -a

logs *services:
    docker compose logs -f {{ services }}

url:
    @docker compose config | sed -n -e 's/^name: /環境名: /p' -e 's|^ *published: "\(.*\)"|URL: http://localhost:\1|p'

migrate:
    docker compose run --rm api bin/rails db:migrate

check: backend-lint backend-test frontend-lint frontend-typecheck frontend-test

backend-lint:
    docker compose run --rm --no-deps api sh -c 'bin/rubocop && bin/brakeman -q --no-pager'

# db:migrate は空の DB に schema.rb を読み込むので、マイグレーションを最初から通すには reset が要る。
backend-schema-check:
    docker compose run --rm -e RAILS_ENV=test api bin/rails db:migrate:reset
    git diff --exit-code -- volumes/backend/db/schema.rb

[positional-arguments]
backend-test *args:
    docker compose run --rm -e CI -e RAILS_ENV=test api sh -c 'bin/rails db:test:prepare && bundle exec rspec "$@"' rspec "$@"

frontend-lint:
    docker compose run --rm --no-deps frontend npm run lint

frontend-typecheck:
    docker compose run --rm --no-deps frontend npm run typecheck

[positional-arguments]
frontend-test *args:
    docker compose run --rm --no-deps frontend npm test -- "$@"

api-schema:
    docker compose run --rm --build api-schema sh -c 'npm run format && npm run build'
    docker compose run --rm --no-deps frontend npm run generate:api-types

api-schema-check:
    docker compose run --rm --build api-schema sh -c 'npm run format:check && npm run build'
    docker compose run --rm --no-deps frontend npm run generate:api-types
    git add -N volumes/api-schema/generated volumes/frontend/types
    git diff --exit-code -- volumes/api-schema/generated volumes/frontend/types

production-image app:
    docker build -t curio-{{ app }}:production -f containers/{{ app }}/Dockerfile.production volumes/{{ app }}

archive:
    @scripts/worktree.sh archive

orphans:
    @scripts/worktree.sh orphans

down-orphans:
    @scripts/worktree.sh down-orphans
