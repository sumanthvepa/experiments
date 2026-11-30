#!/bin/bash
# -*- coding: utf-8 -*-
# -------------------------------------------------------------------
# 12-docker-logs.sh: Explore Docker container logs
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

# What this lesson teaches
# ------------------------
# This lesson shows what docker container logs (short alias: docker
# logs) does. It allows you to read the stdout and stderr of a
# container's main process. Note that docker container logs DOES NOT
# read an application's own log files. We will explore methods to
# view those logs later in this exploratory tutorial. Also if you use
# docker exec to connect to a running container and run some command
# the output (both stdout and stderr) of that command will not be
# visible via docker container logs.
#
# Every container has a main process: the command that it was started
# with, or the image's CMD and ENTRYPOINT if no command was given. In
# this lesson, the main process is logs-test/generate-logs.sh. The
# lesson builds the logs-test image, which copies the script in and runs
# it with CMD, and starts a container from it without a command. The
# script is the only thing in the lesson that produces log records.
#
# Every process has two output streams: stdout for normal output, and
# stderr for errors and diagnostics. In a terminal, both appear on the
# screen. In a container, Docker connects them to the Docker daemon
# instead:
#
#    inside the container                    on the host
#   +------------------------+       +---------------------------------+
#   | main process:          |       | Docker daemon                   |
#   | generate-logs.sh       | stdout|  reads each line, and adds:     |
#   | printf "EARLY_STDOUT"  +------>|    - the stream it came from    |
#   |                        | stderr|    - the time it was received   |
#   | printf "..." >&2       +------>|  hands it to the logging driver |
#   +------------------------+       |               |                 |
#                                    |               v                 |
#                                    | json-file writes it to          |
#                                    | /var/lib/docker/containers/ID/  |
#                                    |   ID-json.log                   |
#                                    +---------------------------------+
#
# A log record is one line that the main process wrote to stdout or
# stderr, stored with its stream and time. json-file stores each record
# as one line of JSON, shown here on two lines:
#
#   {"log":"EARLY_STDOUT\n","stream":"stdout",
#    "time":"2026-11-26T09:15:02.100000000Z"}
#
# docker container logs asks the daemon to read the records back. It
# prints stdout records on its own stdout, and stderr records on its
# own stderr. --timestamps shows each record's time, and --tail and
# --since choose records by position and by time.
#
# The application does nothing special to log: it just prints. Docker's
# convention is that a program in a container logs by writing to stdout
# and stderr, and Docker captures what it writes. Programs that the main
# process starts inherit its stdout and stderr, so what they print is
# captured too. (printf is built into Bash, so here the main process
# itself does the writing.)
#
# A logging driver is the part of Docker that receives a container's
# log records and decides where they go. docker container logs does not
# ask the container for its output: it reads the records that the
# driver saved. So it works only if the driver keeps them on this
# machine:
#
#   json-file, journald   keep the records on this machine, so docker
#                         container logs can read them.
#   syslog, awslogs       send the records to another system. Docker
#                         also keeps a local copy unless an
#                         administrator turns it off; without that
#                         copy, docker container logs has nothing to
#                         read.
#   none                  throws the records away.
#
# The container uses json-file, Docker's own default, so the lesson
# behaves the same whatever the daemon's default is:
#
#   --log-driver json-file   chooses the driver for this container
#                            only; the daemon default is unchanged.
#
# The container runs without --tty (lesson 02), so stdout and stderr
# stay separate streams. docker container logs writes each one to the
# matching stream on the host, where > and 2> can capture them apart.
#
# Options of docker container logs choose which records to show:
#
#   --timestamps         prefixes each record with the time Docker
#                        recorded it.
#   --tail 2             shows only the last two records.
#   --since TIME         shows only records recorded at or after TIME.
#   --follow --tail 0    shows no old records, then prints new ones as
#                        they arrive. Ctrl-C stops only the client;
#                        the container keeps running.
#
# Finally, the lesson stops the container and shows that its logs
# remain readable until the container is removed. The lesson removes
# everything that it creates, including the logs-test image, but always
# keeps the base image, almalinux:10-minimal.

# Stop on unexpected failures, unset variables and failed pipelines.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
# die reports errors; cleanup_add/cleanup_cancel undo only resources this
# run owns, including on unexpected failure, Ctrl-C (130) or TERM (143).
source ./bash-utilities.sh

# Check the prerequisites: that the commands the script runs are
# installed, that docker can reach the Docker daemon, that no image or
# container already uses a name that the script creates, and that the
# base image, if it is already here, is built for the daemon's CPU. If
# a check fails, inspect what it names and fix it by hand before
# running the script again.
echo '12-docker-logs: retrieve, filter and follow container output'
die_if_not_available dirname mktemp rm cat sleep grep cut sort head
die_if_not_docker_available
die_if_docker_image_exists logs-test
die_if_docker_container_exists docker-basics-logs
die_if_image_not_native almalinux:10-minimal

# 1. Explore logging drivers and output
# Print the docker daemon's default logging driver.
DEFAULT_DRIVER=$(docker info --format '{{.LoggingDriver}}')
echo "Daemon default logging driver: $DEFAULT_DRIVER"

# Create a temporary directory on the host for the stdout and stderr
# files that section 2 writes. It has nothing to do with Docker: the
# script just needs somewhere to keep them.
SCRATCH=$(mktemp --directory --tmpdir docker-basics-logs.XXXXXX)
cleanup_add scratch rm -r -- "$SCRATCH"
echo "Temporary capture directory: $SCRATCH"

# Read logs-test/Dockerfile and logs-test/generate-logs.sh. The image
# copies the script in, and its CMD runs it.
echo 'Building logs-test...'
docker image build --tag logs-test ./logs-test
cleanup_add logs-image docker image rm logs-test:latest

# No command follows the image name, so CMD runs generate-logs.sh as the
# main process. There is no --tty, so stdout and stderr stay separate.
# --detach starts the container in the background and prints its ID.
# There is no --rm: section 4 reads the logs of the stopped container.
docker container run --detach --name docker-basics-logs \
  --log-driver json-file logs-test
cleanup_add logs-container docker container rm --force docker-basics-logs
DRIVER=$(docker container inspect --format '{{.HostConfig.LogConfig.Type}}' docker-basics-logs)
TTY=$(docker container inspect --format '{{.Config.Tty}}' docker-basics-logs)
[[ $DRIVER == json-file && $TTY == false ]] || die 'Expected json-file logging without a TTY.'
echo "Container logging driver: $DRIVER; TTY: $TTY"

# wait_for_marker MARKER: wait until the container's logs contain MARKER.
# docker container run --detach and docker container exec return before
# the main process has printed what they lead to, so logs read straight
# away could miss those records. The function reads the logs every 0.1
# seconds, and stops the script if MARKER has not appeared after 100
# tries, about 10 seconds. 2>&1 merges the stderr records into stdout,
# so one search finds a marker from either stream.
wait_for_marker() {
  local marker=$1 output attempt
  for attempt in {1..100}; do
    output=$(docker container logs docker-basics-logs 2>&1)
    [[ $output == *"$marker"* ]] && return 0
    sleep 0.1
  done
  die "Main process did not produce $marker within $attempt attempts."
}
wait_for_marker EARLY_STDOUT
wait_for_marker EARLY_STDERR
read -r -p 'Press ENTER to continue...'

# 2. What is logged, and what is not
# docker container logs gives back exactly what the main process wrote
# to stdout and stderr, with the two streams kept apart. Anything else,
# like a file the application writes or the output of docker container
# exec, never becomes a log record.
echo 'Retrieving all current logs into files for stdout and stderr...'
# Get the logs from the container and redirect stderr and stdout to different files.
docker container logs docker-basics-logs > "$SCRATCH/stdout" 2> "$SCRATCH/stderr"

# Read the contents of stdout and stderr files into shell variables.
STDOUT=$(<"$SCRATCH/stdout")
STDERR=$(<"$SCRATCH/stderr")

# At this point the script in the container would only have printed
# the two marker strings 'EARLY_STDOUT' and 'EARLY_STDERR' to the
# stdout and stderr respectively. It is waiting for the file /tmp/late
# to be created in the container to proceed. The check below confirms
# this.
[[ $STDOUT == EARLY_STDOUT && $STDERR == EARLY_STDERR ]] || \
  die 'Expected exactly one main-process marker on each separate stream.'

# Print the contents of the logs so far.
echo 'stdout:'; cat "$SCRATCH/stdout"
echo 'stderr:'; cat "$SCRATCH/stderr"

# The file /tmp/application.log in the container is written to by
# the shell script running inside the container when the script
# starts. This text however does not show up in docker container
# logs, which shows only what the main process wrote to stdout and
# stderr. To see the contents of the file, you need to read it
# explicitly from inside the container. This is done using docker
# container exec, which runs cat inside the container.
echo 'Get the contents of the application log (/tmp/application.log) from the container:'
FILE_TEXT=$(docker container exec docker-basics-logs cat /tmp/application.log)
[[ $FILE_TEXT == APP_FILE_ONLY ]] || die 'Application file content differs.'
printf '%s\n' "$FILE_TEXT"

# The output of a command started with docker container exec goes back
# to the exec client, here captured in EXEC_TEXT, not into the logs.
echo 'Run printf in the container with docker container exec:'
EXEC_TEXT=$(docker container exec docker-basics-logs printf 'EXEC_ATTACHMENT_ONLY\n')
[[ $EXEC_TEXT == EXEC_ATTACHMENT_ONLY ]] || die 'Exec attachment content differs.'
printf '%s\n' "$EXEC_TEXT"

# Verify that the logs don't contain the strings generated by the two examples
# above.
ALL=$(docker container logs docker-basics-logs 2>&1)
[[ $ALL != *APP_FILE_ONLY* && $ALL != *EXEC_ATTACHMENT_ONLY* ]] || \
  die 'File/exec output unexpectedly appeared in the main process logs.'
echo 'Verified separate stdout/stderr and absence of file/exec-only output.'

# 3. Timestamps, tail and since

# The script running in the container should be running in a loop
# waiting for the file /tmp/late to be created inside the container.
# To allow it to continue, create the file in the container using
# docker container exec.
docker container exec docker-basics-logs touch /tmp/late
# Wait for the script in the container to print the late markers to
# stdout and stderr.
wait_for_marker LATE_STDOUT
wait_for_marker LATE_STDERR

# Docker also records the time at which it received each message, and
# the logging driver (json-file) stores it with the record. To see
# the times, add the --timestamps flag (short form: -t) to docker
# container logs. It prints every record as usual, with its time in
# front of it, in RFC 3339 format with nanoseconds, in UTC. For
# create and run, -t means --tty instead. The output is kept in the
# variable TIMESTAMPED, because the --since step below takes its time
# from it.
TIMESTAMPED=$(docker container logs --timestamps docker-basics-logs 2>&1)
echo 'Timestamped records:'
printf '%s\n' "$TIMESTAMPED"

# Use --tail <number> (short form: -n) to show only the last <number>
# records; the last two in this case.

# Get the last two log records from the container.
TAIL=$(docker container logs --tail 2 docker-basics-logs 2>&1)
echo 'Last two records (--tail 2):'
printf '%s\n' "$TAIL"

# Verify that the last two records are the late markers, and that the
# early markers are not included. The script in the container is now
# waiting for /tmp/follow, and prints nothing more until section 4
# creates it.
[[ $TAIL == *LATE_STDOUT* && $TAIL == *LATE_STDERR* &&
   $TAIL != *EARLY_* ]] ||
  die 'Tail included/excluded the wrong markers.'

# Use --since <time> to show only the records that Docker recorded at
# or after <time>. Here <time> is the timestamp of the first late
# record, which the script takes from the timestamped output above.
# If you were doing this by hand, you could just copy that timestamp
# from the output, for example:
#   docker container logs --since 2026-11-29T10:15:03.123456789Z docker-basics-logs
# Docker recorded the early records before that time, so --since
# leaves them out. Docker's timestamps all have the same width, so
# sort puts the earliest first. You can also give --since a duration,
# such as 10m for the last ten minutes.

# Find the timestamp of the first late record from the timestamped output.
SINCE=$(grep ' LATE_' <<< "$TIMESTAMPED" | cut --delimiter=' ' --fields=1 |
  sort | head --lines=1)

# Get all the log entries since the timestamp of the first late record.
FILTERED=$(docker container logs --since "$SINCE" docker-basics-logs 2>&1)
echo "Records since $SINCE (--since):"
printf '%s\n' "$FILTERED"

# Verify that the filtered output includes the late markers and
# excludes the early markers.
[[ $FILTERED == *LATE_STDOUT* && $FILTERED == *LATE_STDERR* &&
   $FILTERED != *EARLY_* ]] ||
  die 'Since included/excluded the wrong markers.'
echo 'Verified timestamps, tail and since include late markers and exclude early markers.'

# 4. Tailing new output with --follow

# Use --follow (short form: -f) to keep docker container logs running,
# printing each new record as the main process writes it, as
# tail --follow does for a file. Add --tail 0 so that it prints none of
# the old records first: everything you see is new output.
#
# Pressing Ctrl-C stops only 'docker container logs', the client on
# the host. The container, and the main process in it, keeps running.
echo 'Follow fresh LIVE markers, then press Ctrl-C to continue the lesson.'
read -r -p 'Press ENTER to continue...'

# Create /tmp/follow in the container. The script in the container
# is in a loop waiting for the file to exist. The script then prints a
# LIVE_STDOUT_<n> and a LIVE_STDERR_<n> record every second, until
# /tmp/after-follow is created below.
docker container exec docker-basics-logs touch /tmp/follow

# Run docker container logs with --follow and --tail 0. This command
# keeps running until Ctrl-C is pressed by the user.

# To prevent this script from exiting on Ctrl-C, trap SIGINT and run
# true (a noop that does nothing). The Ctrl-C SIGINT is however sent to
# docker container logs which *will* exit. This is because pressing
# Ctrl-C sends SIGINT to all processes in the foreground process
# group, which includes both this script and docker container logs.
# The trap prevents this script from exiting, but docker container
# logs will exit on SIGINT.
trap 'true' INT

# Run docker container logs with --follow and --tail 0, and get its
# exit status in the variable FOLLOW_STATUS. The exit status is 0 on
# normal completion, 130 on Ctrl-C, and 143 on SIGTERM. The script
# checks that the exit status is either 0 or 130, and dies otherwise.
FOLLOW_STATUS=0
docker container logs --follow --tail 0 docker-basics-logs || FOLLOW_STATUS=$?
trap 'exit 130' INT
[[ $FOLLOW_STATUS -eq 0 || $FOLLOW_STATUS -eq 130 ]] ||
  die "Follow failed with status $FOLLOW_STATUS."

# Verify that the container itself is still running after Ctrl-C.
STATE=$(docker container inspect --format '{{.State.Running}}' docker-basics-logs)
[[ $STATE == true ]] ||
  die 'Interrupting the logs client stopped the container.'

# Create /tmp/after-follow. The script is checking for the existence
# of this file in the container, and stops printing LIVE markers when
# it sees the file. The script then prints AFTER_FOLLOW_MAIN and
# enters a loop waiting for TERM.
docker container exec docker-basics-logs touch /tmp/after-follow
wait_for_marker AFTER_FOLLOW_MAIN
echo 'Verified container still running and main process produced AFTER_FOLLOW_MAIN.'
read -r -p 'Press ENTER to continue...'

# stop asks the main process to exit (TERM here), then kills it if its
# timeout expires. Our trap prints a final marker and exits normally.
docker container stop --timeout 5 docker-basics-logs

# The container has stopped, but Docker keeps its logs until the
# container is removed.
docker container ls --all --filter name=docker-basics-logs
echo 'Retained logs after container stop, before removal:'
STOPPED=$(docker container logs docker-basics-logs 2>&1)
printf '%s\n' "$STOPPED"
for MARKER in EARLY_STDOUT EARLY_STDERR LATE_STDOUT LATE_STDERR LIVE_STDOUT_ LIVE_STDERR_ AFTER_FOLLOW_MAIN STOPPED_MAIN; do
  [[ $STOPPED == *"$MARKER"* ]] || die "Stopped-container logs lack $MARKER."
done
[[ $STOPPED != *APP_FILE_ONLY* && $STOPPED != *EXEC_ATTACHMENT_ONLY* ]] || die 'File/exec output entered retained logs.'
echo 'Verified retained logs remain readable after a clean container stop.'
read -r -p 'Press ENTER to continue...'

# 5. Visible cleanup
# Remove the container before its image; then the captures. Build cache
# may remain; the base image, almalinux:10-minimal, stays.
echo 'Removing the stopped demonstration container...'
docker container rm docker-basics-logs
cleanup_cancel logs-container
echo 'Removing logs-test:latest...'
docker image rm logs-test:latest
cleanup_cancel logs-image
echo 'Removing temporary host captures...'
rm -r -- "$SCRATCH"
cleanup_cancel scratch
echo 'Lesson complete; owned container, image and temporary captures removed.'
# A killed client can leave its container alive. EXIT cleanup handles
# ordinary errors/signals, but cannot handle SIGKILL or power loss.
# Inspect leftovers before removing any resource you still need:
#   docker container inspect docker-basics-logs
#   docker container logs docker-basics-logs
#   docker image ls logs-test
# Remove only confirmed leftovers:
#   docker container rm --force docker-basics-logs
#   docker image rm logs-test:latest
# References:
# https://docs.docker.com/reference/cli/docker/container/logs/
# https://docs.docker.com/engine/logging/
# https://docs.docker.com/engine/logging/dual-logging/
