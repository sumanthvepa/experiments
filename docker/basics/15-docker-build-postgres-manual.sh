#!/bin/bash
# -*- coding: utf-8 -*-
# -------------------------------------------------------------------
# 15-docker-build-postgres-manual.sh: Explore building a PostgreSQL
# image, and initializing and starting its database by hand
#
# Copyright (C) 2024-26 Sumanth Vepa.
#
# This program is free software: you can redistribute it and/or
# modify it under the terms of the GNU General Public License as
# published by the Free Software Foundation, either version 3 of the
# License, or (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program.  If not, see
# <https://www.gnu.org/licenses/>.
# -------------------------------------------------------------------

# What this lesson teaches
# ------------------------
# This lesson builds an image with the PostgreSQL 19 database server
# installed, and then does by hand, one step at a time, what a
# database image usually does on its own when a container starts:
# create the database files, and start the server.
#
# Installing the server package does not create a database. Before
# PostgreSQL can start, initdb must create a database cluster: the
# directory, PGDATA, that holds the databases and the server's
# configuration. An image cannot ship one ready made, because the
# cluster holds settings, such as the password, that each container
# chooses for itself. So database images run a setup script when the
# container starts. This image does not: its CMD is bash, so a
# container starts a shell, and nothing else.
#
# Lesson 10 installed Node.js from a vendor's repository. PostgreSQL
# comes the same way, from the PostgreSQL Global Development Group
# (PGDG). postgres-manual/Dockerfile copies in PGDG's repository RPM,
# which adds the repository, and then installs from it:
#
#   COPY .../pgdg-redhat-repo-latest.noarch.rpm
#   RUN rpm -i ... && microdnf install postgresql19-server util-linux
#                        adds PGDG's repository, and installs the
#                        server in /usr/pgsql-19. util-linux adds
#                        setpriv, which runs a command as another
#                        user. PostgreSQL refuses to run as root, so
#                        the scripts run initdb and postgres as the
#                        Linux user postgres.
#   COPY setup-postgres.sh initialize-postgres.sh /usr/local/bin/
#                        adds the setup scripts, which this lesson
#                        runs by hand.
#   CMD ["/bin/bash"]    starts a shell, not the database.
#
# PGDG updates its repository RPM when it adds a PostgreSQL release.
# The lesson downloads the latest RPM for each CPU before it builds.
# If one has changed, it replaces the copy in postgres-manual/, and
# says that the file should be committed to git.
#
# Lesson 14 ran a server as the container's main process, PID 1.
# Here, PID 1 is bash, and docker container exec (lesson 13) starts
# everything else in the running container:
#
#   docker container exec --interactive --tty ... /bin/bash
#                        opens a second shell in the container.
#   docker container exec ... setup-postgres.sh bash
#                        creates the database cluster, and exits.
#   docker container exec --detach ... setup-postgres.sh postgres
#                        starts the server in the background. The
#                        exec command returns at once; the server
#                        keeps running in the container.
#
# A server started with exec is not the main process:
#
#    container docker-basics-postgres-manual
#   +----------------------------------------------------+
#   | PID 1  /bin/bash             CMD, started by run   |
#   |        postgres -D PGDATA    started by exec       |
#   |          postgres: checkpointer, walwriter, ...    |
#   +----------------------------------------------------+
#
# docker container stop sends its signal only to PID 1 (lesson 04).
# When PID 1 exits, the kernel kills every other process in the
# container at once, and the server gets no chance to shut down
# cleanly. So the lesson stops the server itself before it stops the
# container.
#
# The container publishes the server's port only on the host's
# loopback address, as lesson 14 did, and gets the password from the
# host with --env POSTGRES_PASSWORD (lesson 07). The password is a
# demonstration value, never a real one.
#
# Finally, the lesson queries the database over TCP, and stops the
# server and the container. It removes everything that it creates,
# but always keeps the base image, almalinux:10-minimal.

# Stop on unexpected errors, unset variables and failed pipelines.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
# die reports errors; cleanup_add/cleanup_cancel remove owned resources
# on success, failure, Ctrl-C (130) and SIGTERM (143).
source ./bash-utilities.sh

# Check the prerequisites: that the commands the script runs are
# installed, that docker can reach the Docker daemon, that no image or
# container already uses a name that the script creates, that the
# Docker daemon runs on a CPU that the lesson supports, and that the
# base image, if it is already here, is built for the daemon's CPU. If
# a check fails, inspect what it names and fix it by hand before
# running the script again.
echo '15-docker-build-postgres-manual: initialize and start PostgreSQL by hand'
die_if_not_available dirname ss sleep
die_if_not_docker_available
die_if_not_buildx_available
# The architecture for which the Docker container image should built.
# This is taken from the architecture of the Docker daemon, instead of
# the host, because the daemon may be remote and running on a
# different architecture. The daemon's architecture determines the
# architecture of the image that it can run. (Although docker buildx
# can build images for other architectures, this lesson does not.)
ARCH_SUFFIX=$(docker_daemon_cpu_architecture)
die_if_arch_not_supported "$ARCH_SUFFIX"
die_if_docker_image_exists postgres-manual
die_if_docker_container_exists docker-basics-postgres-manual
die_if_image_not_native almalinux:10-minimal

# Publishing a port fails if a program on the host already listens on
# it.
LISTENERS=$(ss --tcp --listening --no-header 'sport = :5432')
[[ -z $LISTENERS ]] ||
  die 'Host port 5432 is in use. Find its owner with: ss --tcp --listening --processes'

# 1. Build the image
# PGDG names each RPM by the CPU in the kernel's terms: x86_64 for
# Docker's amd64, and aarch64 for arm64. Both are refreshed, so that
# neither copy in the repository goes stale.
PGDG_RPMS='https://download.postgresql.org/pub/repos/yum/reporpms'
refresh_tracked_file "$PGDG_RPMS/EL-10-x86_64/pgdg-redhat-repo-latest.noarch.rpm" \
  postgres-manual/amd64/pgdg-redhat-repo-latest.noarch.rpm
refresh_tracked_file "$PGDG_RPMS/EL-10-aarch64/pgdg-redhat-repo-latest.noarch.rpm" \
  postgres-manual/arm64/pgdg-redhat-repo-latest.noarch.rpm

# Read postgres-manual/Dockerfile. --build-arg ARCH_SUFFIX chooses the
# directory in the build context that COPY reads the RPM from
# (lesson 08).
pull_image_if_absent_and_keep almalinux:10-minimal
die_if_image_not_native almalinux:10-minimal
docker image build --tag postgres-manual \
  --build-arg "ARCH_SUFFIX=$ARCH_SUFFIX" ./postgres-manual
cleanup_add postgres-image docker image rm postgres-manual:latest
echo 'To explore postgres-manual, run these in another terminal:'
echo '  docker image history postgres-manual'
echo "  docker image inspect --format '{{json .Config.Cmd}}' postgres-manual"
read -r -p 'Press ENTER to continue...'

# 2. Start a container that runs a shell
# CMD is bash, so the container runs a shell, and no database. A shell
# exits as soon as its stdin closes, so --interactive keeps stdin
# open, and --tty gives the shell a terminal. --detach leaves it
# running in the background (lesson 02).
#
# --env POSTGRES_PASSWORD has no value, so Docker copies the value of
# the variable on the host (lesson 07). The password then does not
# appear on the command line. DOCKER_POSTGRES_DEBUG=1 makes the setup
# scripts show each step that they take. They never show the password.
export POSTGRES_PASSWORD='postgres-demo-only'
cleanup_add postgres-container \
  docker container rm --force docker-basics-postgres-manual
docker container run --detach --interactive --tty \
  --name docker-basics-postgres-manual \
  --publish 127.0.0.1:5432:5432 \
  --env POSTGRES_PASSWORD --env DOCKER_POSTGRES_DEBUG=1 \
  postgres-manual

# docker container top lists the processes in the container: only
# bash runs (lesson 04).
docker container top docker-basics-postgres-manual

# docker container exec starts a second shell in the same container.
# PS1 sets its prompt, and --norc stops bash from reading a startup
# file that would set the prompt back.
cat <<'INSTRUCTIONS'
PostgreSQL is installed in the container, but PGDATA is not set, and
there is no database. In the shell in the container, try these:
  postgres --version
  printf '%s\n' "${PGDATA:-not set until setup}"
  ls /var/lib/pgsql/19
  setup-postgres.sh --help
Then type: exit 0
INSTRUCTIONS
read -r -p 'Press ENTER to continue...'
docker container exec --interactive --tty --env 'PS1=manual-postgres> ' \
  docker-basics-postgres-manual /bin/bash --norc
read -r -p 'Press ENTER to continue...'

# 3. Create the database cluster by hand
# setup-postgres.sh bash runs initdb as the user postgres. The script
# starts a temporary server only to set the password and create the
# database, and stops it again. It then starts bash, which exits at
# once because its stdin is /dev/null.
PGDATA=/var/lib/pgsql/19/data
docker container exec docker-basics-postgres-manual \
  /usr/local/bin/setup-postgres.sh bash < /dev/null

# PGDATA now holds a database cluster, owned by postgres. The
# processes have not changed: no server is running.
docker container exec docker-basics-postgres-manual ls -l "$PGDATA"
docker container top docker-basics-postgres-manual
read -r -p 'Press ENTER to continue...'

# 4. Start the server by hand
# --detach runs the command in the background, so exec returns at
# once and the server keeps running in the container. Words after
# postgres go to the server: -c sets a configuration parameter, here
# to log only warnings and errors.
docker container exec --detach docker-basics-postgres-manual \
  /usr/local/bin/setup-postgres.sh postgres -c 'log_min_messages=warning'

# Wait until the server accepts connections. pg_isready, a PostgreSQL
# client, reports whether it does.
for ((ATTEMPT = 1; ATTEMPT <= 30; ATTEMPT++)); do
  if docker container exec docker-basics-postgres-manual \
    pg_isready --host=127.0.0.1 --quiet; then
    break
  fi
  sleep 1
done
((ATTEMPT <= 30)) || die 'PostgreSQL did not accept connections within 30 seconds.'

# The server and its helper processes now run next to bash. bash runs
# as root, and the server as the user postgres. top names users as
# the host does, and shows only the number, 26 here, when the host
# has no user with that ID.
docker container top docker-basics-postgres-manual

# psql, PostgreSQL's command line client, connects over TCP to
# 127.0.0.1, so the server asks for the password, which PGPASSWORD
# supplies.
docker container exec --env "PGPASSWORD=$POSTGRES_PASSWORD" \
  docker-basics-postgres-manual \
  psql --no-psqlrc --host=127.0.0.1 --username=postgres --dbname=postgres \
  --command 'SELECT current_user, current_database();'

echo 'To explore the database, run these in another terminal:'
# shellcheck disable=SC1003
echo '  docker container exec --interactive --tty docker-basics-postgres-manual \'
echo '    psql --host=127.0.0.1 --username=postgres'
echo 'or, with psql installed on the host, through the published port:'
echo '  psql --host=127.0.0.1 --port=5432 --username=postgres'
echo "The password is $POSTGRES_PASSWORD. Quit psql with \\q."
echo 'Quit psql before you press ENTER: the server is stopped next.'
read -r -p 'Press ENTER to continue...'

# 5. Stop the server, then the container
# docker container stop signals only PID 1, bash. pg_ctl stop asks the
# server to shut down cleanly first: --mode=fast disconnects clients,
# and --wait waits until the server has exited. pg_ctl must run as the
# user who owns PGDATA. --user (short form: -u) runs the command as
# postgres in place of the container's default user, root.
docker container exec --user postgres docker-basics-postgres-manual \
  pg_ctl --pgdata="$PGDATA" --mode=fast --wait stop
docker container stop docker-basics-postgres-manual
read -r -p 'Press ENTER to continue...'

# 6. Clean up
# Remove the container and the image. The base image,
# almalinux:10-minimal, and the build cache stay.
cleanup_now
print_refreshed_files
echo 'Lesson complete; the container and the image are removed.'

# If the lesson is killed with SIGKILL during a download, it can leave
# pgdg-redhat-repo-latest.noarch.rpm.part behind in postgres-manual/amd64
# or postgres-manual/arm64; delete it.
# References:
# https://www.postgresql.org/download/linux/redhat/
# https://www.postgresql.org/docs/19/app-initdb.html
# https://www.postgresql.org/docs/19/app-pg-ctl.html
# https://man7.org/linux/man-pages/man1/setpriv.1.html
# https://docs.docker.com/reference/cli/docker/container/exec/
# https://docs.docker.com/reference/cli/docker/container/stop/
