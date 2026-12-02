#!/bin/bash
set -euo pipefail

HELM_DOCS_VERSION="1.15.1"

work_dir=$(mktemp -d)
trap 'rm -rf -- "$work_dir"' EXIT

curl --silent --show-error --fail --location --output "$work_dir/helm-docs.tar.gz" \
  "https://github.com/norwoodj/helm-docs/releases/download/v${HELM_DOCS_VERSION}/helm-docs_${HELM_DOCS_VERSION}_Linux_x86_64.tar.gz"
tar -xf "$work_dir/helm-docs.tar.gz" -C "$work_dir" helm-docs

"$work_dir/helm-docs" "$@"
