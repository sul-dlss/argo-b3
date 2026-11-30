#!/usr/bin/env bash
# Restarts Postgres, which bin/setup-claude-cloud-env starts, when it isn't running. A
# cloud container that goes idle is shut down, killing it; when the session resumes,
# the setup script doesn't run again. Docker and its containers aren't started here:
# bin/cloud-services starts them when specs or bin/dev first need them.
set -uo pipefail

[[ "${CLAUDE_CODE_REMOTE:-}" == "true" ]] || exit 0

pg_isready --host localhost >/dev/null 2>&1 && exit 0

service postgresql start >/dev/null 2>&1
for _ in $(seq 30); do
  pg_isready --host localhost >/dev/null 2>&1 && exit 0
  sleep 1
done
# Warnings go to stdout, which a SessionStart hook adds to the session's context.
echo "session-start hook: Postgres did not start."
exit 0
