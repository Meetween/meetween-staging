#!/bin/bash
# Context: Testers try the writer without touching the real website.
# What it does: Start the writer in TEST mode, publishing to the test site.
# Purpose: Practice and checks never appear on www.meetween.eu.
# The braces make bash read the whole file first, so an automatic update of
# this file during the launch cannot disturb it.
{
  REPO_ROOT="$(cd -- "$(dirname -- "$0")" && pwd)"
  if ! bash "$REPO_ROOT/scripts/start-writer.sh" --test "$@"; then
    printf '\nThe writer did not start. Read the message above, or send it to your technical contact.\nPress Return to close this window.'
    read -r
    exit 1
  fi
  exit 0
}
