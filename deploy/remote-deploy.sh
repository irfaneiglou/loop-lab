#!/usr/bin/env bash
# Runs on the target server: activate a release, check its health, roll back if it fails.
# Usage: remote-deploy.sh APP_DIR APP_NAME APP_PORT REVISION ARCHIVE
set -euo pipefail

app_dir=$1
name=$2
port=$3
revision=$4
archive=$5
keep=5

for tool in node pm2 curl tar; do
  command -v "$tool" >/dev/null || { echo "$tool is not on PATH for non-interactive shells" >&2; exit 1; }
done

switch_to() {
  ln -sfn "$1" "$app_dir/current.new"
  mv -Tf "$app_dir/current.new" "$app_dir/current"
}

restart() {
  APP_NAME="$name" APP_DIR="$app_dir" APP_PORT="$port" \
    pm2 startOrReload "$app_dir/current/deploy/ecosystem.config.cjs" --update-env
}

# Healthy means the server answers AND reports the expected revision.
healthy() {
  local expected="{\"status\":\"ok\",\"version\":\"$1\"}" body
  for _ in $(seq 1 20); do
    body=$(curl -fsS --max-time 2 "http://127.0.0.1:$port/health" 2>/dev/null) || body=""
    [ "$body" = "$expected" ] && return 0
    sleep 1
  done
  return 1
}

mkdir -p "$app_dir/releases"
previous=""
if [ -L "$app_dir/current" ]; then
  previous=$(readlink -f "$app_dir/current")
fi

release="$app_dir/releases/$(date -u +%Y%m%d%H%M%S%N)-$revision"
mkdir "$release"
tar -xzf "$archive" -C "$release"
switch_to "$release"

if restart && healthy "$revision"; then
  pm2 save
  echo "Deployed $revision"
else
  echo "Release $revision failed its health check" >&2
  pm2 logs "$name" --nostream --lines 30 || true
  if [ -n "$previous" ]; then
    switch_to "$previous"
    if restart && healthy "$(cat "$previous/REVISION")"; then
      pm2 save
      echo "Rolled back to the previous release" >&2
    else
      echo "ROLLBACK FAILED: the service needs manual attention" >&2
    fi
  else
    pm2 delete "$name" || true
    rm -f "$app_dir/current"
    echo "There was no previous release to roll back to" >&2
  fi
  rm -rf "$release"
  exit 1
fi

# Keep the newest releases (names sort by time), never removing the active or previous one.
mapfile -t releases < <(find "$app_dir/releases" -mindepth 1 -maxdepth 1 -type d | sort -r)
for old in "${releases[@]:$keep}"; do
  if [ "$old" != "$release" ] && [ "$old" != "$previous" ]; then
    rm -rf "$old"
  fi
done
