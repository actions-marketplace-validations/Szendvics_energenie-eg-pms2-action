#!/usr/bin/env bash
set -euo pipefail

die() {
  printf 'error: %s\n' "$*" >&2
  exit 1
}

action_path="${GITHUB_ACTION_PATH:-$(
  cd "$(dirname "${BASH_SOURCE[0]}")/.."
  pwd
)}"

run_script="${action_path}/run-eg-pms2.sh"
operation="${INPUT_OPERATION:-status}"
outlet="${INPUT_OUTLET:-all}"
delay_seconds="${INPUT_DELAY_SECONDS:-1}"
selector="${INPUT_SELECTOR:-}"
rounds="${INPUT_ROUNDS:-1}"

[[ -x "${run_script}" ]] || die "missing executable wrapper script: ${run_script}"

if [[ "${RUNNER_OS:-Linux}" != "Linux" ]]; then
  die "this action only supports Linux runners"
fi

if [[ -n "${RUNNER_ENVIRONMENT:-}" && "${RUNNER_ENVIRONMENT}" != "self-hosted" ]]; then
  die "this action requires a self-hosted runner with USB device access"
fi

command=("${run_script}")

case "${operation}" in
  scan)
    command+=("scan")
    ;;
  discover)
    command+=("discover")
    ;;
  print-env)
    if [[ -n "${selector}" ]]; then
      command+=("print-env" "${selector}")
    else
      command+=("print-env")
    fi
    ;;
  status)
    command+=("status" "${outlet:-all}")
    ;;
  on|off|toggle)
    [[ -n "${outlet}" ]] || die "outlet is required for ${operation}"
    command+=("${operation}" "${outlet}")
    ;;
  test-all)
    command+=("test-all" "${delay_seconds}" "${rounds}")
    ;;
  *)
    die "unsupported operation: ${operation}"
    ;;
esac

export EG_PMS2_VIDPID="${INPUT_VIDPID:-04b4:fd15}"
export EG_PMS2_USB="${INPUT_USB:-}"
export EG_PMS2_SERIAL="${INPUT_SERIAL:-}"

printf -v command_string '%q ' "${command[@]}"
command_string="${command_string% }"

printf 'running: %s\n' "${command_string}"

status=0
output="$("${command[@]}" 2>&1)" || status=$?
if [[ "${status}" -ne 0 ]]; then
  printf '%s\n' "${output}" >&2

  if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
    {
      printf 'command<<EOF\n%s\nEOF\n' "${command_string}"
      printf 'stdout<<EOF\n%s\nEOF\n' "${output}"
    } >> "${GITHUB_OUTPUT}"
  fi

  exit "${status}"
fi

printf '%s\n' "${output}"

if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
  {
    printf 'command<<EOF\n%s\nEOF\n' "${command_string}"
    printf 'stdout<<EOF\n%s\nEOF\n' "${output}"
  } >> "${GITHUB_OUTPUT}"
fi
