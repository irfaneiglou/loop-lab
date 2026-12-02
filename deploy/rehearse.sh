#!/usr/bin/env bash
# Exercises remote-deploy.sh with a real PM2 on the local machine (used by CI; needs Linux).
set -euo pipefail

root=$(mktemp -d)
app="$root/app"
name=loop-lab-rehearsal
port=3999
export PM2_HOME="$root/pm2"
trap 'pm2 kill >/dev/null 2>&1 || true; rm -rf "$root"' EXIT

package() { # revision, "good" or "broken"
  local dir="$root/pkg-$1"
  mkdir -p "$dir"
  cp -r package.json src deploy "$dir/"
  printf '%s' "$1" > "$dir/REVISION"
  if [ "$2" = broken ]; then
    echo 'throw new Error("broken release");' > "$dir/src/start.js"
  fi
  tar -czf "$root/$1.tgz" -C "$dir" .
}

deploy() { bash deploy/remote-deploy.sh "$app" "$name" "$port" "$1" "$root/$1.tgz"; }
serving() { curl -fsS "http://127.0.0.1:$port/health" | grep -qF "\"version\":\"$1\""; }
fail() { echo "REHEARSAL FAILED: $1" >&2; exit 1; }

package bad0 broken
package v1 good
package v2 good
package bad3 broken

if deploy bad0; then fail "a broken first release was accepted"; fi
[ ! -e "$app/current" ] || fail "a broken first release was left active"

deploy v1
serving v1 || fail "v1 is not serving"

deploy v2
serving v2 || fail "v2 did not replace v1"

if deploy bad3; then fail "a broken release was accepted"; fi
serving v2 || fail "rollback did not restore v2"

echo "Rehearsal passed"
