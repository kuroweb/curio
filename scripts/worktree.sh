#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

fail() {
  echo "$1" >&2
  exit 1
}

contains() {
  printf '%s\n' "$1" | grep -Fqx -- "$2"
}

env_value() {
  [ -f "$2" ] || return 0
  sed -nE "s/^[[:space:]]*(export[[:space:]]+)?$1[[:space:]]*=[[:space:]]*[\"']?([^\"'#[:space:]]*).*/\2/p" "$2" | tail -n 1
}

other_env_values() {
  git worktree list --porcelain | sed -n 's/^worktree //p' | while IFS= read -r dir; do
    [ "$dir" -ef . ] || env_value "$1" "$dir/.env"
  done
}

other_projects() {
  # 本体の環境名は .env でなくディレクトリ名で決まる。
  echo curio
  other_env_values COMPOSE_PROJECT_NAME
}

all_projects() {
  env_value COMPOSE_PROJECT_NAME .env
  other_projects
}

setup() {
  # .git は、リンクされた作業ツリーではファイル、本体ではディレクトリになる。
  [ -f .git ] || return 0
  # リンク先は本体の .env でありうる。
  [ ! -L .env ] || fail '.env がシンボリックリンクなので、設定を書き込まない'

  # Orca は複数の作業ツリーを同時に作るので、同じ番号を選ばないよう順番に実行する。
  lock=$(git rev-parse --git-common-dir)/curio-setup.lock
  tries=0
  until mkdir "$lock" 2>/dev/null; do
    tries=$((tries + 1))
    [ "$tries" -lt 60 ] || fail "他の setup が終わらない。実行中でなければ消す: $lock"
    sleep 1
  done
  trap 'rmdir "$lock"' EXIT
  trap 'exit 1' HUP INT TERM

  port=$(env_value CURIO_PORT .env)
  if [ -z "$port" ]; then
    used=$(other_env_values CURIO_PORT)
    port=8481
    while contains "$used" "$port" || nc -z 127.0.0.1 "$port" 2>/dev/null; do
      port=$((port + 1))
    done
    printf '\nCURIO_PORT=%s\n' "$port" >> .env
  fi

  used=$(other_projects)
  project=$(env_value COMPOSE_PROJECT_NAME .env)
  if [ -z "$project" ] || contains "$used" "$project"; then
    project=curio-$(basename "$PWD" | tr '[:upper:]' '[:lower:]' | tr -cd 'a-z0-9_-')
    if contains "$used" "$project"; then
      project=$project-$port
    fi
    printf '\nCOMPOSE_PROJECT_NAME=%s\n' "$project" >> .env
  fi
}

# down は環境名だけで対象を選ぶので、同じ名前を使う他のプロジェクトのものも消してしまう。
foreign_resources() {
  containers=$(docker ps -a --filter "label=com.docker.compose.project=$1" --format \
    '{{.Names}}|{{.Label "com.github.kuroweb.curio"}}|{{.Label "com.docker.compose.project.working_dir"}}')
  printf '%s\n' "$containers" | while IFS='|' read -r name label dir; do
    # 消えたディレクトリは Docker がマウント元として空で作り直すことがあるので、ファイルの有無で見る。
    if [ -n "$label" ] && { [ "$dir" -ef "$2" ] || [ ! -f "$dir/docker-compose.yml" ]; }; then
      continue
    fi
    echo "$name"
  done
  docker volume ls --filter "label=com.docker.compose.project=$1" --format '{{.Name}}' | grep -vx "$1_db" || true
}

archive() {
  [ -f .git ] || fail 'archive: リンクされた作業ツリーではないので、何も消さない'
  project=$(docker compose config | sed -n 's/^name: //p' | tr -d '"')
  used=$(other_projects)
  if [ -z "$project" ] || contains "$used" "$project"; then
    fail "archive: 環境名 $project は本体か他の作業ツリーのものなので、何も消さない"
  fi
  foreign=$(foreign_resources "$project" .)
  [ -z "$foreign" ] || fail "archive: 環境 $project に、この作業ツリー以外のものがあるので、何も消さない: $foreign"
  docker compose -p "$project" down -v --remove-orphans
}

orphan_projects() {
  used=$(all_projects)
  projects=$(docker ps -a --filter label=com.github.kuroweb.curio --format '{{.Label "com.docker.compose.project"}}' | sort -u)
  for project in $projects; do
    foreign=$(foreign_resources "$project" '')
    if [ -z "$foreign" ] && ! contains "$used" "$project"; then
      echo "$project"
    fi
  done
}

orphans() {
  orphan_projects
  used=$(all_projects)
  volumes=$(docker volume ls --filter dangling=true --filter label=com.docker.compose.volume=db --format '{{.Label "com.docker.compose.project"}}')
  for project in $volumes; do
    # ボリュームには作業ディレクトリの記録がなく、別の clone の DB と見分けられないので、消さずに知らせる。
    case $project in curio-*)
      contains "$used" "$project" || echo "DB だけが残っている。不要なら: docker volume rm ${project}_db" >&2
    esac
  done
}

down_orphans() {
  for project in $(orphan_projects); do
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
