#!/bin/sh
set -eu

# シェルに残った値は .env より優先され、別の環境や別のリポジトリを指すことがある。
unset COMPOSE_PROJECT_NAME COMPOSE_FILE COMPOSE_ENV_FILES COMPOSE_DISABLE_ENV_FILE CURIO_PORT
unset GIT_DIR GIT_WORK_TREE GIT_COMMON_DIR

cd "$(dirname "$0")/.."
root=$(pwd -P)
curio_label=com.github.kuroweb.curio

fail() {
  echo "$1" >&2
  exit 1
}

is_linked_worktree() {
  [ -e .git ] || return 1
  git_dir=$(git rev-parse --path-format=absolute --git-dir) || return 1
  common_dir=$(git rev-parse --path-format=absolute --git-common-dir) || return 1
  [ "$git_dir" != "$common_dir" ]
}

other_worktrees() {
  worktrees=$(git worktree list --porcelain) || fail '作業ツリーの一覧を取得できない'
  printf '%s\n' "$worktrees" | sed -n 's/^worktree //p' | while IFS= read -r dir; do
    [ -f "$dir/docker-compose.yml" ] || continue
    [ "$(cd "$dir" && pwd -P)" = "$root" ] || printf '%s\n' "$dir"
  done
}

project_name() {
  config=$(cd "$1" && docker compose config) || fail "Compose の設定を読めない: $1"
  printf '%s\n' "$config" | sed -n 's/^name: "*\([^"]*\)"*$/\1/p'
}

other_project_names() {
  dirs=$(other_worktrees)
  printf '%s\n' "$dirs" | while IFS= read -r dir; do
    [ -z "$dir" ] || project_name "$dir"
  done
}

has_line() {
  printf '%s\n' "$1" | grep -Fqx -- "$2"
}

env_pattern() {
  printf '^[[:space:]]*(export[[:space:]]+)?%s[[:space:]]*=' "$1"
}

has_env() {
  grep -Eq "$(env_pattern "$1")[[:space:]]*[^[:space:]]" .env
}

set_env() {
  tmp=$(mktemp)
  grep -Ev "$(env_pattern "$1")" .env > "$tmp" || true
  printf '%s=%s\n' "$1" "$2" >> "$tmp"
  cat "$tmp" > .env
  rm -f "$tmp"
}

setup() {
  is_linked_worktree || return 0
  # リンク先は本体の .env でありうるので、書き込まない。
  [ ! -L .env ] || fail '.env がシンボリックリンクなので、設定を書き込まない'
  touch .env

  # Orca は複数の作業ツリーを同時に作るので、同じ番号を選ばないよう順番に実行する。
  lock=$common_dir/curio-setup.lock
  tries=0
  until mkdir "$lock" 2>/dev/null; do
    tries=$((tries + 1))
    [ "$tries" -lt 60 ] || fail "他の setup が終わらない。実行中でなければ消す: $lock"
    sleep 1
  done
  trap 'rmdir "$lock"' EXIT
  trap 'exit 1' HUP INT TERM

  dirs=$(other_worktrees)
  names=$(printf '%s\n' "$dirs" | while IFS= read -r dir; do
    [ -z "$dir" ] || project_name "$dir" || true
  done)
  ports=$(printf '%s\n' "$dirs" | while IFS= read -r dir; do
    [ -z "$dir" ] || published_port "$dir" || true
  done)

  if ! has_env CURIO_PORT; then
    port=8481
    while has_line "$ports" "$port" || nc -z 127.0.0.1 "$port" 2>/dev/null; do
      port=$((port + 1))
    done
    set_env CURIO_PORT "$port"
  fi

  if ! has_env COMPOSE_PROJECT_NAME || has_line "$names" "$(project_name .)"; then
    name=curio-$(basename "$root" | tr '[:upper:]' '[:lower:]' | tr -cd 'a-z0-9_-')
    if has_line "$names" "$name"; then
      name=$name-$(published_port .)
    fi
    set_env COMPOSE_PROJECT_NAME "$name"
  fi
}

published_port() {
  config=$(cd "$1" && docker compose config) || fail "Compose の設定を読めない: $1"
  printf '%s\n' "$config" | sed -n 's/^ *published: "\([0-9]*\)"$/\1/p' | head -n 1
}

# 同じ環境名を他のプロジェクトが使っていると、down がそのコンテナまで消す。
foreign_resources() {
  containers=$(docker ps -a --filter "label=com.docker.compose.project=$1" \
    --format "{{.Label \"$curio_label\"}}|{{.Label \"com.docker.compose.project.working_dir\"}}|{{.Names}}")
  printf '%s\n' "$containers" | while IFS='|' read -r label dir name; do
    [ -n "$name" ] || continue
    if [ -z "$label" ]; then
      echo "$name"
    # 消えたディレクトリは Docker がマウント元として空で作り直すことがあるので、ファイルの有無で見る。
    elif [ -f "$dir/docker-compose.yml" ] && [ "$(cd "$dir" && pwd -P)" != "$2" ]; then
      echo "$name"
    fi
  done
  volumes=$(docker volume ls --filter "label=com.docker.compose.project=$1" --format '{{.Name}}')
  printf '%s\n' "$volumes" | grep -vx -e "$1_db" -e '' || true
}

archive() {
  is_linked_worktree || fail 'archive: リンクされた作業ツリーではないので、何も消さない'
  project=$(project_name .)
  names=$(other_project_names)
  if [ -z "$project" ] || [ "$project" = curio ] || has_line "$names" "$project"; then
    fail "archive: 環境名 $project は本体か他の作業ツリーのものなので、何も消さない"
  fi
  foreign=$(foreign_resources "$project" "$root")
  [ -z "$foreign" ] || fail "archive: 環境 $project に、この作業ツリー以外のものがあるので、何も消さない: $foreign"
  docker compose -p "$project" down -v --remove-orphans
}

orphan_projects() {
  names=$(other_project_names; project_name .)
  projects=$(docker ps -a --filter "label=$curio_label" --format '{{.Label "com.docker.compose.project"}}' | sort -u)
  for project in $projects; do
    [ "$project" != curio ] || continue
    ! has_line "$names" "$project" || continue
    foreign=$(foreign_resources "$project" '')
    [ -z "$foreign" ] || continue
    echo "$project"
  done
}

orphans() {
  orphan_projects
  names=$(other_project_names; project_name .)
  volumes=$(docker volume ls --filter label=com.docker.compose.volume=db --format '{{.Label "com.docker.compose.project"}}')
  for project in $volumes; do
    case $project in curio-*) ;; *) continue ;; esac
    ! has_line "$names" "$project" || continue
    [ -z "$(docker ps -aq --filter "label=com.docker.compose.project=$project")" ] || continue
    # ボリュームには作業ディレクトリの記録がなく、別の clone の DB と見分けられない。
    echo "DB だけが残っている。不要なら: docker volume rm ${project}_db" >&2
  done
}

down_orphans() {
  projects=$(orphan_projects)
  for project in $projects; do
    docker compose -p "$project" down --remove-orphans
    echo "DB は残る。不要なら: docker volume rm ${project}_db" >&2
  done
}

case ${1:-} in
  setup) setup ;;
  archive) archive ;;
  orphans) orphans ;;
  down-orphans) down_orphans ;;
  *) fail "使い方: $0 setup | archive | orphans | down-orphans" ;;
esac
