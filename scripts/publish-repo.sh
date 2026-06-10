#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  publish-repo.sh <remote-url> [version]

Examples:
  publish-repo.sh git@github.com:your-org/eg-pms2-action.git
  publish-repo.sh git@github.com:your-org/eg-pms2-action.git v1.2.0

Environment variables:
  PUBLISH_BRANCH       Branch to push (default: main)
  PUBLISH_REMOTE_NAME  Remote name (default: origin)
  COMMIT_MESSAGE       Commit message to use (default: Initial EG-PMS2 GitHub Action)

The script will:
  1. initialize a git repository if needed
  2. create or update the initial commit from the current worktree
  3. configure the remote
  4. push the branch
  5. create and push a version tag such as v1.0.0
  6. create and push a moving major tag such as v1
EOF
}

die() {
  printf 'error: %s\n' "$*" >&2
  exit 1
}

ensure_git_repo() {
  if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    return
  fi

  git init -b "${publish_branch}" >/dev/null
}

ensure_branch() {
  local current_branch

  current_branch="$(git branch --show-current 2>/dev/null || true)"

  if [[ -z "${current_branch}" ]]; then
    git symbolic-ref HEAD "refs/heads/${publish_branch}"
    return
  fi

  if [[ "${current_branch}" != "${publish_branch}" ]]; then
    die "current branch is ${current_branch}; switch to ${publish_branch} before publishing"
  fi
}

ensure_user_identity() {
  git config user.name >/dev/null 2>&1 || die "git user.name is not configured"
  git config user.email >/dev/null 2>&1 || die "git user.email is not configured"
}

ensure_remote() {
  if git remote get-url "${publish_remote}" >/dev/null 2>&1; then
    local existing_url
    existing_url="$(git remote get-url "${publish_remote}")"

    if [[ "${existing_url}" != "${remote_url}" ]]; then
      die "remote ${publish_remote} already points to ${existing_url}"
    fi

    return
  fi

  git remote add "${publish_remote}" "${remote_url}"
}

create_commit_if_needed() {
  git add .

  if git diff --cached --quiet && git diff --quiet; then
    if git rev-parse HEAD >/dev/null 2>&1; then
      printf 'nothing new to commit\n'
      return
    fi
  fi

  git commit -m "${commit_message}"
}

create_version_tag() {
  if git rev-parse "${version}" >/dev/null 2>&1; then
    die "tag ${version} already exists"
  fi

  git tag -a "${version}" -m "Release ${version}"
}

update_major_tag() {
  git tag -fa "${major_tag}" -m "${major_tag}" >/dev/null
}

push_everything() {
  git push -u "${publish_remote}" "${publish_branch}"
  git push "${publish_remote}" "${version}"
  git push "${publish_remote}" "refs/tags/${major_tag}" --force
}

remote_url="${1:-}"
version="${2:-v1.0.0}"
publish_branch="${PUBLISH_BRANCH:-main}"
publish_remote="${PUBLISH_REMOTE_NAME:-origin}"
commit_message="${COMMIT_MESSAGE:-Initial EG-PMS2 GitHub Action}"

[[ -n "${remote_url}" ]] || {
  usage >&2
  die "missing remote URL"
}

[[ "${version}" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "version must look like v1.0.0"
major_tag="$(sed -E 's/^(v[0-9]+)\..*/\1/' <<< "${version}")"

script_dir="$(
  cd "$(dirname "${BASH_SOURCE[0]}")"
  pwd
)"
repo_root="$(
  cd "${script_dir}/.."
  pwd
)"

cd "${repo_root}"

ensure_git_repo
ensure_branch
ensure_user_identity
ensure_remote
create_commit_if_needed
create_version_tag
update_major_tag
push_everything

printf 'published branch %s to %s\n' "${publish_branch}" "${remote_url}"
printf 'published tags: %s and %s\n' "${version}" "${major_tag}"
