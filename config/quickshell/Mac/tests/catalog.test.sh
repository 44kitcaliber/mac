#!/bin/sh
# Offline catalog client test. Uses a temporary local index and cache; never
# touches the network, ~/.config/lerp or a running shell.
set -eu
cd "$(dirname "$0")/.."

repo=$(CDPATH='' cd -- "../../.." 2>/dev/null && pwd || true)
lerp_dir=${repo:+$repo/../lerp}
if [ -n "${LERP_DIR:-}" ] && [ ! -d "$LERP_DIR/plugins/builtin" ] && [ ! -f "$LERP_DIR/shell.qml" ]; then
  lerp_dir=$LERP_DIR
fi
dev=${LERP_DEV:-}
if [ -z "$dev" ] && command -v lerp-dev >/dev/null 2>&1; then
  dev=$(command -v lerp-dev)
fi
if [ -z "$dev" ] && [ -n "$repo" ] && [ -x "$repo/build/tools/lerp-dev" ]; then
  dev=$repo/build/tools/lerp-dev
fi
if [ -z "$dev" ] && [ -n "$lerp_dir" ] && [ -x "$lerp_dir/build/tools/lerp-dev" ]; then
  dev=$lerp_dir/build/tools/lerp-dev
fi
if [ -z "$dev" ] || [ ! -x "$dev" ]; then
  echo "SKIP: catalog: lerp-dev not found (set LERP_DEV or LERP_DIR)"
  exit 0
fi
export LERP_DEV="$dev"

tmp=$(mktemp -d "${TMPDIR:-/tmp}/lerp-catalog.XXXXXX")
trap 'rm -rf "$tmp"' EXIT INT TERM

export XDG_CACHE_HOME="$tmp/cache"
export XDG_CONFIG_HOME="$tmp/config"
mkdir -p "$XDG_CONFIG_HOME"

cat >"$tmp/index.json" <<'JSON'
{
  "schemaVersion": 1,
  "plugins": [
    {
      "id": "org.example.weather",
      "name": "Weather",
      "version": "1.2.0",
      "apiVersion": 1,
      "repo": "https://example.invalid/lerp-weather.git",
      "description": "Current conditions and a 3-day forecast.",
      "tags": ["weather", "bar-widget", "panel"],
      "icon": "https://example.invalid/weather.svg",
      "capabilities": ["network", "notifications"],
      "minShell": "0.1.0"
    },
    {
      "id": "org.example.media",
      "name": "Media controls",
      "version": "0.4.1",
      "apiVersion": 1,
      "repo": "https://example.invalid/lerp-media.git",
      "description": "MPRIS now-playing widget and panel.",
      "tags": ["media", "audio", "panel"],
      "capabilities": ["audio"],
      "sha256": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
    }
  ]
}
JSON

catalog=./tools/lerp-catalog
export LERP_CATALOG_URL="file://$tmp/index.json"

# 1. list: human output, exit 0, and the cache is written.
if ! "$catalog" list >"$tmp/list.out" 2>"$tmp/list.err"; then
  echo "catalog list failed:" >&2
  cat "$tmp/list.err" >&2
  exit 1
fi
grep -q 'org.example.weather' "$tmp/list.out"
grep -q 'org.example.media' "$tmp/list.out"
grep -q 'network, notifications' "$tmp/list.out"
if [ ! -s "$XDG_CACHE_HOME/lerp/catalog.json" ]; then
  echo "catalog cache was not written" >&2
  exit 1
fi
jq -e '.schemaVersion == 1 and (.source | startswith("file://"))
       and (.index.plugins | length) == 2' "$XDG_CACHE_HOME/lerp/catalog.json" >/dev/null

# 2. list --json is valid JSON and preserves the entries.
"$catalog" list --json >"$tmp/list.json"
jq -e '.schemaVersion == 1 and .cached == false
       and [.plugins[].id] == ["org.example.weather", "org.example.media"]' \
    "$tmp/list.json" >/dev/null

# 3. A plain local path works as the source too.
if ! LERP_CATALOG_URL="$tmp/index.json" "$catalog" list --json >"$tmp/local.json"; then
  echo "catalog list failed for a local path source" >&2
  exit 1
fi
jq -e '(.plugins | length) == 2 and (.source | endswith("index.json"))' \
    "$tmp/local.json" >/dev/null

# 4. search matches tags and capabilities; a miss is empty but not an error.
"$catalog" search weather --json >"$tmp/search-weather.json"
jq -e '[.plugins[].id] == ["org.example.weather"]' "$tmp/search-weather.json" >/dev/null
"$catalog" search mpris --json >"$tmp/search-mpris.json"
jq -e '[.plugins[].id] == ["org.example.media"]' "$tmp/search-mpris.json" >/dev/null
"$catalog" search does-not-exist --json >"$tmp/search-none.json"
jq -e '.plugins == []' "$tmp/search-none.json" >/dev/null

# 5. show returns one entry; an unknown id is an error.
"$catalog" show org.example.media --json >"$tmp/show.json"
jq -e '.id == "org.example.media" and .capabilities == ["audio"]' \
    "$tmp/show.json" >/dev/null
if "$catalog" show org.example.missing >"$tmp/show-missing.out" 2>&1; then
  echo "catalog show accepted an unknown id" >&2
  exit 1
fi
grep -q 'no such plugin' "$tmp/show-missing.out"

# 6. install --dry-run prints the trust warning, capabilities and exact command,
#    but does not clone or create a plugin directory.
"$catalog" install org.example.weather --dry-run >"$tmp/install.out" 2>&1
grep -q 'unsandboxed QML' "$tmp/install.out"
grep -q 'Requested capabilities: network, notifications' "$tmp/install.out"
grep -q 'Would run:' "$tmp/install.out"
grep -q 'lerp-plugin' "$tmp/install.out"
grep -q ' add ' "$tmp/install.out"
grep -q 'https://example.invalid/lerp-weather.git' "$tmp/install.out"
if [ -e "$XDG_CONFIG_HOME/lerp/plugins/org.example.weather" ]; then
  echo "install --dry-run created a plugin directory" >&2
  exit 1
fi
if "$catalog" install org.example.missing --dry-run >"$tmp/install-missing.out" 2>&1; then
  echo "catalog install accepted an unknown id" >&2
  exit 1
fi

# 6b. sha256 is a catalog value, not content verification. An entry that
#     advertises one refuses install until --require-sha matches it.
media_sha=0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef
if "$catalog" install org.example.media --dry-run >"$tmp/sha-none.out" 2>&1; then
  echo "catalog install ignored an advertised sha256" >&2
  exit 1
fi
grep -q 'advertises sha256' "$tmp/sha-none.out"
grep -q 'not verification' "$tmp/sha-none.out"
if "$catalog" install org.example.media --dry-run \
    --require-sha 0000000000000000000000000000000000000000000000000000000000000000 \
    >"$tmp/sha-wrong.out" 2>&1; then
  echo "catalog install accepted a wrong sha256" >&2
  exit 1
fi
grep -q 'sha256 mismatch' "$tmp/sha-wrong.out"
"$catalog" install org.example.media --dry-run --require-sha "$media_sha" \
  >"$tmp/sha-right.out" 2>&1
grep -q 'Would run:' "$tmp/sha-right.out"
grep -q 'not content verification' "$tmp/sha-right.out"
grep -q 'cannot be hash-verified' "$tmp/sha-right.out"
# The comparison is case-insensitive, and it still does not hash anything.
upper_sha=$(printf '%s' "$media_sha" | tr 'abcdef' 'ABCDEF')
"$catalog" install org.example.media --dry-run --require-sha "$upper_sha" \
  >"$tmp/sha-upper.out" 2>&1
grep -q 'Would run:' "$tmp/sha-upper.out"
# --require-sha cannot invent a value for an entry without one.
if "$catalog" install org.example.weather --dry-run --require-sha "$media_sha" \
    >"$tmp/sha-absent.out" 2>&1; then
  echo "catalog accepted --require-sha for an entry without a sha256" >&2
  exit 1
fi
grep -q 'has no sha256' "$tmp/sha-absent.out"
# show repeats the value and says plainly that it is not verified.
"$catalog" show org.example.media >"$tmp/show-sha.out" 2>&1
grep -q "sha256:       $media_sha" "$tmp/show-sha.out"
grep -q 'cannot be hash-verified' "$tmp/show-sha.out"
grep -q 'sha256 is not a signature' "$tmp/show-sha.out"

# install --rev pins the exact commit in the delegated command.
"$catalog" install org.example.weather --dry-run --rev deadbeef >"$tmp/install-rev.out" 2>&1
grep -q -- '--rev deadbeef' "$tmp/install-rev.out" \
  || { echo "install --rev was not passed to lerp-plugin" >&2; exit 1; }

# 7. update --dry-run never pulls; --require-sha only checks an explicit id.
"$catalog" update --dry-run >"$tmp/update-all.out" 2>&1
grep -q 'Would run:' "$tmp/update-all.out"
grep -q ' update' "$tmp/update-all.out"
"$catalog" update org.example.weather --dry-run >"$tmp/update-one.out" 2>&1
grep -q 'org.example.weather' "$tmp/update-one.out"
"$catalog" update org.example.media --dry-run --require-sha "$media_sha" \
  >"$tmp/update-sha.out" 2>&1
grep -q 'Would run:' "$tmp/update-sha.out"
grep -q 'org.example.media' "$tmp/update-sha.out"
grep -q 'no content hash is verified' "$tmp/update-sha.out"
if "$catalog" update org.example.media --dry-run \
    --require-sha 0000000000000000000000000000000000000000000000000000000000000000 \
    >"$tmp/update-sha-wrong.out" 2>&1; then
  echo "catalog update accepted a wrong sha256" >&2
  exit 1
fi
grep -q 'sha256 mismatch' "$tmp/update-sha-wrong.out"
if "$catalog" update --dry-run --require-sha "$media_sha" \
    >"$tmp/update-sha-all.out" 2>&1; then
  echo "catalog update accepted --require-sha without an id" >&2
  exit 1
fi
grep -q 'needs an explicit plugin id' "$tmp/update-sha-all.out"

# 8. doctor checks the index, the cache, sha fields and plugin-lint.
if ! "$catalog" doctor >"$tmp/doctor.out" 2>&1; then
  echo "catalog doctor failed:" >&2
  cat "$tmp/doctor.out" >&2
  exit 1
fi
grep -q 'index: ok' "$tmp/doctor.out"
grep -q 'cache age:' "$tmp/doctor.out"
grep -q 'plugin-lint: ok' "$tmp/doctor.out"
grep -q 'sha256: 1/2 entries advertise' "$tmp/doctor.out"

# 9. A malformed index is rejected instead of silently listing nothing.
cat >"$tmp/bad.json" <<'JSON'
{ "schemaVersion": 1, "plugins": [ { "id": "Not.An.Id" } ] }
JSON
if LERP_CATALOG_URL="$tmp/bad.json" "$catalog" list >"$tmp/bad.out" 2>&1; then
  echo "catalog accepted a malformed index" >&2
  exit 1
fi
grep -q 'index is invalid' "$tmp/bad.out"

# 10. install passes the index id to the plugin CLI so a repo cannot swap identity.
"$catalog" install org.example.weather --dry-run >"$tmp/exp.out" 2>&1
grep -q -- '--expect-id org.example.weather' "$tmp/exp.out" || {
  echo "install --dry-run does not pin the expected id:" >&2; cat "$tmp/exp.out" >&2; exit 1
}

# 11. A numeric revision is an invalid index, not a crash.
cat >"$tmp/rev.json" <<'JSON'
{"schemaVersion":1,"plugins":[{"id":"org.example.x","name":"X","version":"1.0.0","apiVersion":1,"repo":"r","description":"d","tags":[],"revision":5}]}
JSON
if LERP_CATALOG_URL="$tmp/rev.json" "$catalog" install org.example.x --dry-run >"$tmp/rev.out" 2>&1; then
  echo "catalog accepted a numeric revision" >&2; exit 1
fi
if grep -q Traceback "$tmp/rev.out"; then
  echo "numeric revision crashed the catalog:" >&2; cat "$tmp/rev.out" >&2; exit 1
fi
grep -q 'revision must be a string' "$tmp/rev.out" || {
  echo "numeric revision was not reported:" >&2; cat "$tmp/rev.out" >&2; exit 1
}

echo "catalog: ok"
