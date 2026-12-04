#!/bin/bash
# Context: Changes to the website or the writer are tried on the test site
# (Meetween/meetween-staging) before they reach www.meetween.eu.
# What it does: Replace the test site's main branch with a branch or commit of
# this repository; its GitHub Actions then rebuild and deploy the test site.
# Purpose: One command for maintainers, using their own GitHub sign-in and no
# stored tokens. It can only ever push to the staging repository.
#
# Usage: scripts/deploy-staging.sh [branch-or-commit] [--yes]
#   Default is the current commit (HEAD). Test articles published on the test
#   site are replaced: staging content is disposable by design.
set -euo pipefail

STAGING_REPOSITORY="Meetween/meetween-staging"

main() {
  local ref="HEAD" assume_yes="" arg
  for arg in "$@"; do
    case "$arg" in
      --yes) assume_yes=1 ;;
      -h|--help) sed -n '2,13p' "$0"; return 0 ;;
      -*) printf 'Unknown option: %s\n' "$arg" >&2; return 2 ;;
      *) ref="$arg" ;;
    esac
  done

  local root sha protocol url
  root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
  sha="$(git -C "$root" rev-parse --verify --quiet "${ref}^{commit}")" || {
    printf 'Not a branch or commit: %s\n' "$ref" >&2
    return 1
  }
  if ! git -C "$root" diff --quiet HEAD -- 2>/dev/null && [[ "$ref" == HEAD ]]; then
    printf 'Note: uncommitted changes are not deployed; only commit %s is.\n' "${sha:0:7}"
  fi

  protocol="$(gh config get git_protocol -h github.com 2>/dev/null || true)"
  if [[ "$protocol" == ssh ]]; then
    url="git@github.com:${STAGING_REPOSITORY}.git"
  else
    url="https://github.com/${STAGING_REPOSITORY}.git"
  fi

  printf 'Deploy %s (%s) to the TEST site %s.\n' "$ref" "${sha:0:7}" "$STAGING_REPOSITORY"
  printf 'This replaces the test site, including test articles published there.\n'
  if [[ -z "$assume_yes" ]]; then
    local answer
    read -r -p 'Continue? [y/N] ' answer
    [[ "$answer" == y || "$answer" == Y ]] || { printf 'Cancelled.\n'; return 1; }
  fi

  git -C "$root" push --force "$url" "${sha}:refs/heads/main"
  printf '\nPushed. Follow the deployment: https://github.com/%s/actions\n' "$STAGING_REPOSITORY"
  printf 'Test site: %s\n' "$(gh api "repos/${STAGING_REPOSITORY}/pages" --jq .html_url 2>/dev/null || echo 'https://www.meetween.eu/meetween-staging/')"
}

main "$@"; exit $?
