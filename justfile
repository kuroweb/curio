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

setup:
    #!/bin/sh
    set -eu
    # .git は、作業ツリーではファイル、本体ではディレクトリになる。
    [ -f .git ] || exit 0
    # リンク先は本体の .env でありうる。
    [ ! -L .env ] || { echo 'setup: .env がシンボリックリンクなので、設定を書き込まない' >&2; exit 1; }

    # Orca は作業ツリーを同時に作るので、1つずつ実行する。このロックは、強制終了しても OS が外す。
    exec 9> "$(git rev-parse --git-common-dir)/curio-setup.lock"
    perl -MFcntl=:flock -e 'flock(STDIN, LOCK_EX) or die $!' <&9

    if ! grep -qs '^[^#]*CURIO_PORT=.' .env; then
        used=$(git worktree list --porcelain | sed -n 's/^worktree //p' | while read -r dir; do
            grep -hs CURIO_PORT "$dir/.env" || true
        done)
        port=8481
        while echo "$used" | grep -qw "$port" || nc -z 127.0.0.1 "$port" 2>/dev/null; do
            port=$((port + 1))
        done
        printf '\nCURIO_PORT=%s\n' "$port" >> .env
    fi

    if [ -z "$(just _worktree-project)" ]; then
        name=$(basename "$PWD" | tr '[:upper:]' '[:lower:]' | tr -cd 'a-z0-9_-')
        # 日本語だけのディレクトリ名では name が空になる。
        printf '\nCOMPOSE_PROJECT_NAME=curio-%s\n' "${name:-$$}" >> .env
    fi

    main=$(git worktree list --porcelain | sed -n '1s/^worktree //p')
    for key in DYNAMIC_PROXY_LIST_URL CLAUDE_CODE_OAUTH_TOKEN; do
        if ! grep -qs "^$key=." .env; then
            # 秘密情報なので、値を画面に出さない。
            line=$(grep -hs "^$key=." "$main/.env" | tail -n 1)
            [ -z "$line" ] || printf '\n%s\n' "$line" >> .env
        fi
    done

_worktree-project:
    #!/bin/sh
    # .env に環境名がないと、Compose はディレクトリ名を使う。
    if grep -qs COMPOSE_PROJECT_NAME .env; then
        docker compose config | sed -n 's/^name: \(curio-..*\)/\1/p'
    fi

archive:
    #!/bin/sh
    set -eu
    project=$(just _worktree-project)
    if [ ! -f .git ] || [ -L .env ] || [ -z "$project" ]; then
        echo 'archive: setup をした作業ツリーではないので、何も消さない' >&2
        exit 1
    fi
    docker compose -p "$project" down -v --remove-orphans

orphans:
    #!/bin/sh
    set -eu
    docker ps -a --format '{{{{.Label "com.docker.compose.project"}}|{{{{.Label "com.docker.compose.project.working_dir"}}' \
        | sort -u | while IFS='|' read -r project dir; do
            # 消えたディレクトリは Docker がマウント元として空で作り直すことがあるので、ファイルの有無で見る。
            case $project in curio-*) [ -f "$dir/docker-compose.yml" ] || echo "$project" ;; esac
        done

down-orphans:
    #!/bin/sh
    set -eu
    for project in $(just orphans); do
        docker compose -p "$project" down --remove-orphans
    done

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

check: rubocop-backend brakeman-backend rspec-backend lint-frontend typecheck-frontend test-frontend check-table-docs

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
    git add -N volumes/api-schema/generated volumes/frontend/types docs/development/api/schema
    git diff --exit-code -- volumes/api-schema/generated volumes/frontend/types docs/development/api/schema

table-docs:
    docker compose run --rm -e RAILS_ENV=test api bin/rails db:test:prepare
    docker compose run --rm --build tbls doc --rm-dist -c containers/tbls/config.yml

check-table-docs:
    #!/bin/sh
    set -eu
    docker compose run --rm -e RAILS_ENV=test api bin/rails db:test:prepare
    status=0
    docker compose run --rm --build tbls lint -c containers/tbls/config.yml || status=1
    docker compose run --rm tbls diff -c containers/tbls/config.yml || status=1
    exit "$status"

lint-frontend:
    docker compose run --rm --no-deps frontend npm run lint

typecheck-frontend:
    docker compose run --rm --no-deps frontend npm run typecheck

[positional-arguments]
test-frontend *args:
    docker compose run --rm --no-deps frontend npm test -- "$@"

[positional-arguments]
test-e2e *args:
    #!/bin/sh
    set -eu
    trap 'docker compose rm -fsv api-e2e proxy-e2e' EXIT
    status=0
    docker compose run --rm --build e2e npm run test:e2e -- "$@" || status=$?
    [ "$status" -eq 0 ] || docker compose logs --no-log-prefix --tail 50 api-e2e
    exit "$status"

build-production-image app:
    docker build -t curio-{{ app }}:production -f containers/{{ app }}/Dockerfile.production volumes/{{ app }}
