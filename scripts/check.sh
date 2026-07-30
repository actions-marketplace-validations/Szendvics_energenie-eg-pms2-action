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

printf '==> Action failure propagation\n'
failure_fixture="$(mktemp -d)"
trap 'rm -rf "${failure_fixture}"' EXIT
ln -s /bin/false "${failure_fixture}/run-eg-pms2.sh"
if GITHUB_ACTION_PATH="${failure_fixture}" RUNNER_ENVIRONMENT=self-hosted \
  INPUT_OPERATION=status ./scripts/github-action-entrypoint.sh >/dev/null 2>&1; then
  failure_status=0
else
  failure_status=$?
fi
[[ "${failure_status}" -eq 1 ]] || {
  printf 'error: action returned %s instead of the command failure\n' "${failure_status}" >&2
  exit 1
}
rm -rf "${failure_fixture}"
trap - EXIT

printf '==> Docker Compose config\n'
docker compose -f compose.yaml config >/dev/null

printf '==> Container build\n'
docker compose -f compose.yaml build >/dev/null

printf '==> Help smoke test\n'
docker compose -f compose.yaml run --rm eg-pms2 help >/dev/null

printf '==> OK\n'
