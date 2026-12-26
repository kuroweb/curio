# シェルに残った値は .env より優先され、別の環境を操作してしまう。
unexport COMPOSE_PROJECT_NAME
unexport COMPOSE_FILE
unexport COMPOSE_ENV_FILES
unexport COMPOSE_DISABLE_ENV_FILE

@_list:
    just -l

prepare:
    docker compose run --rm api bin/rails db:prepare
    docker compose up -d

up:
    docker compose up -d

down:
    docker compose down

ps:
    docker compose ps

orphans:
    @scripts/worktree.sh orphans

down-orphans:
    @scripts/worktree.sh down-orphans

archive:
    @scripts/worktree.sh archive

url:
    @docker compose config | sed -n -e 's/^name: /project: /p' -e 's|^ *published: "\(.*\)"|app:     http://localhost:\1/|p'

restart-all:
    docker compose restart

restart container-name:
    docker compose restart {{ container-name }}

attach container-name:
    docker attach $(docker compose ps -q {{ container-name }})

logs:
    docker compose logs -f

reinstall:
    docker compose up -d --build --renew-anon-volumes

migrate:
    docker compose run --rm api bin/rails db:migrate

check: rubocop-backend brakeman-backend rspec-backend lint-frontend typecheck-frontend test-frontend

[positional-arguments]
rspec-backend *args:
    docker compose run --rm -e CI -e RAILS_ENV=test api sh -c 'bin/rails db:test:prepare && bundle exec rspec "$@"' rspec "$@"

[positional-arguments]
rubocop-backend *args:
    docker compose run --rm --no-deps api bin/rubocop "$@"

[positional-arguments]
brakeman-backend *args:
    docker compose run --rm --no-deps api bin/brakeman -q --no-pager "$@"

# db:migrate は空の DB に schema.rb を読み込むので、マイグレーションを最初から通すには reset が要る。
check-schema-backend:
    docker compose run --rm -e RAILS_ENV=test api bin/rails db:migrate:reset
    git diff --exit-code -- volumes/backend/db/schema.rb

api-schema:
    docker compose run --rm --build api-schema sh -c 'npm run format && npm run build'
    docker compose run --rm --no-deps frontend npm run generate:api-types

check-api-schema:
    docker compose run --rm --build api-schema sh -c 'npm run format:check && npm run build'
    docker compose run --rm --no-deps frontend npm run generate:api-types
    git add -N volumes/api-schema/generated volumes/frontend/types
    git diff --exit-code -- volumes/api-schema/generated volumes/frontend/types

lint-frontend:
    docker compose run --rm --no-deps frontend npm run lint

typecheck-frontend:
    docker compose run --rm --no-deps frontend npm run typecheck

[positional-arguments]
test-frontend *args:
    docker compose run --rm --no-deps frontend npm test -- "$@"

build-production-image app:
    docker build -t curio-{{ app }}:production -f containers/{{ app }}/Dockerfile.production volumes/{{ app }}
