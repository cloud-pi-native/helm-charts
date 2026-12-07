#!/usr/bin/env bash
set -euo pipefail

script="$(dirname "$0")/../prepare-console-chart.sh"
repo=cloud-pi-native/helm-charts
tag=v9.30.0-rc.2
branch="dso-console-release-$tag"

resolve() { bash "$script" "$repo" "${1:-$tag}"; }

expect_equal() {
  if [[ "$1" != "$2" ]]; then
    printf 'Expected:\n%s\nGot:\n%s\n' "$1" "$2" >&2
    exit 1
  fi
}

expect_refused() {
  local message=$1 output
  shift
  if output=$(resolve "$@" 2>&1) || [[ "$output" != *"$message"* ]]; then
    printf 'Expected refusal containing %s, got %s\n' "$message" "$output" >&2
    exit 1
  fi
}

pr() {
  jq -nc --arg repo "$repo" --arg branch "$1" --arg state "$2" \
    --argjson draft "$3" --argjson merged "$4" --arg title "Update dso-console to $tag" \
    '{number:42, title:$title, head:{ref:$branch,repo:{full_name:$repo}}, state:$state, draft:$draft, merged_at:$merged}'
}

expect_equal $'branch=dso-console-release-v9.30.0-rc.2\nskip=false' "$(resolve </dev/null)"
expect_equal $'branch=dso-console-release-v9.30.0\nskip=false' "$(resolve v9.30.0 </dev/null)"
expect_equal $'branch=dso-console-release-v9.30.0-rc\nskip=false' "$(resolve v9.30.0-rc </dev/null)"
expect_equal $'branch=dso-console-release-v9.30.0-rc.2\nskip=false' "$(pr "$branch" open true null | resolve)"
expect_equal $'branch=dso-console-release-v9.30.0-rc.2\nskip=true' "$(pr "$branch" closed false '"2026-12-07T10:00:00Z"' | resolve)"
expect_equal $'branch=dso-console-release-v9.30.0-rc.2\nskip=true' "$(pr dso-console-3.0.6 closed false '"2026-12-07T10:00:00Z"' | resolve)"
pr "$branch" closed true null | expect_refused 'reopen'
pr "$branch" open false null | expect_refused 'draft'
pr dso-console-3.0.6 open true null | expect_refused 'unexpected branch'
{ pr "$branch" open true null; pr dso-console-3.0.6 open true null; } | expect_refused 'Multiple pull requests'
pr "$branch" open true null | jq -c '.requested_reviewers = [{login:"someone"}]' | expect_refused 'unexpected reviewer'
pr "$branch" open true null | jq -c '.requested_teams = [{slug:"other"}]' | expect_refused 'unexpected reviewer'
expect_equal $'branch=dso-console-release-v9.30.0-rc.2\nskip=false' \
  "$(pr "$branch" open true null | jq -c '.requested_teams = [{slug:"socle"}]' | resolve)"
expect_refused 'Invalid Console release tag' 'v9.30.0/rc' </dev/null
printf '14 Console chart preparation scenarios passed.\n'
