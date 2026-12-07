#!/usr/bin/env bash
set -euo pipefail

repository=$1
app_version=$2
if [[ ! "$app_version" =~ ^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-rc(\.(0|[1-9][0-9]*))?)?$ ]]; then
  echo "Invalid Console release tag: $app_version" >&2
  exit 1
fi

branch="dso-console-release-$app_version"
# Also recognise PRs created by the legacy workflow, whose branch names use the chart version.
matches=$(jq -sc --arg repo "$repository" --arg branch "$branch" --arg title "Update dso-console to $app_version" \
  '[.[] | select((.head.repo.full_name == $repo and .head.ref == $branch) or .title == $title)]')
count=$(jq length <<<"$matches")
if (( count > 1 )); then
  echo "Multiple pull requests match $app_version; reconcile them before preparing the chart." >&2
  exit 1
fi

skip=false
if (( count == 1 )); then
  pr=$(jq -c '.[0]' <<<"$matches")
  number=$(jq -r '.number' <<<"$pr")
  if [[ $(jq -r '.merged_at' <<<"$pr") != null ]]; then
    echo "Chart pull request #$number is already merged; nothing to prepare." >&2
    skip=true
  elif ! jq -e --arg repo "$repository" --arg branch "$branch" \
      '.head.repo.full_name == $repo and .head.ref == $branch' <<<"$pr" >/dev/null; then
    echo "Chart pull request #$number uses an unexpected branch; do not create a duplicate." >&2
    exit 1
  elif [[ $(jq -r '.state' <<<"$pr") != open ]]; then
    echo "Chart pull request #$number was closed; reopen it instead of creating a duplicate." >&2
    exit 1
  elif ! jq -e '.draft == true' <<<"$pr" >/dev/null; then
    echo "Chart pull request #$number is not a draft; review its state before preparing it again." >&2
    exit 1
  elif ! jq -e '((.requested_reviewers // []) | length == 0) and all((.requested_teams // [])[]; .slug == "socle")' \
      <<<"$pr" >/dev/null; then
    echo "Chart pull request #$number has an unexpected reviewer; only cloud-pi-native/socle is allowed." >&2
    exit 1
  fi
fi

printf 'branch=%s\nskip=%s\n' "$branch" "$skip"
