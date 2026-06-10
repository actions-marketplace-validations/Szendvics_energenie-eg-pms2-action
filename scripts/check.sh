#!/usr/bin/env bash
set -euo pipefail

script_dir="$(
  cd "$(dirname "${BASH_SOURCE[0]}")"
  pwd
)"
repo_root="$(
  cd "${script_dir}/.."
  pwd
)"

cd "${repo_root}"

printf '==> Shell syntax\n'
bash -n run-eg-pms2.sh
bash -n scripts/eg-pms2
bash -n scripts/github-action-entrypoint.sh
bash -n scripts/check.sh
bash -n scripts/publish-repo.sh

printf '==> Docker Compose config\n'
docker compose -f compose.yaml config >/dev/null

printf '==> Container build\n'
docker compose -f compose.yaml build >/dev/null

printf '==> Help smoke test\n'
docker compose -f compose.yaml run --rm eg-pms2 help >/dev/null

printf '==> OK\n'
