#!/bin/bash
# -*- coding: utf-8 -*-
# -------------------------------------------------------------------
# logs-test/generate-logs.sh: Print the log records that lesson 13
# reads with docker container logs
#
# Copyright (C) 2026 Sumanth Vepa.
#
# This program is free software: you can redistribute it and/or
# modify it under the terms of the GNU General Public License as
# published by the Free Software Foundation, either version 3 of the
# License, or (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program. If not, see
# <https://www.gnu.org/licenses/>.
# -------------------------------------------------------------------

# The image's CMD runs this script, so it is the container's main
# process. Each line that it prints becomes a log record: printf writes
# to stdout, and >&2 sends a line to stderr instead.
#
# The script prints its markers in steps. Between steps it waits for a
# file that the lesson creates with docker container exec, so the
# lesson decides when each group of records is written.

# Stop on unexpected errors, unset variables and failed pipelines.
set -euo pipefail

# The script runs as PID 1, and the kernel does not apply a signal's
# default action to PID 1. Without this handler, docker container stop
# would wait for its timeout and then kill the script with SIGKILL.
# Bash runs the handler once the current sleep returns.
stop_main() {
  printf 'STOPPED_MAIN\n'
  exit 0
}
trap stop_main TERM

# A file in the container is not a log record: Docker does not read it.
printf 'APP_FILE_ONLY\n' > /tmp/application.log

printf 'EARLY_STDOUT\n'
printf 'EARLY_STDERR\n' >&2

# Wait until the lesson creates /tmp/late with docker container exec.
# Until then, the two early markers are the only records in the logs.
until [[ -f /tmp/late ]]; do sleep 0.1; done

# Now print the late markers.
printf 'LATE_STDOUT\n'
printf 'LATE_STDERR\n' >&2

# Print a new pair of records every second, for docker container logs
# --follow to show as they arrive.
until [[ -f /tmp/follow ]]; do sleep 0.1; done
n=0
until [[ -f /tmp/after-follow ]]; do
  n=$((n + 1))
  printf 'LIVE_STDOUT_%03d\n' "$n"
  printf 'LIVE_STDERR_%03d\n' "$n" >&2
  sleep 1
done
printf 'AFTER_FOLLOW_MAIN\n'

# Keep the container running until docker container stop sends TERM.
while true; do sleep 0.1; done
