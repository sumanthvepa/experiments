#!/bin/bash
# -*- coding: utf-8 -*-
# -------------------------------------------------------------------
# 14-docker-build-flask.sh: Explore building a flask application image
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
# This lesson packages a small web application in an image, and runs
# it as a service. The application, flask-test/flask_test, uses the
# Flask web framework, and answers a request for / with the JSON
# object {"flask_test":"works"}. Gunicorn, a web server for Python
# applications, serves it.
#
# Lesson 12 built an image that holds only an interpreter. An
# application image also holds the application, its dependencies, and
# the way to start it. flask-test/Dockerfile installs Python 3.14 as
# lesson 12 does, and then:
#
#   COPY production-requirements.txt, then RUN pip install
#                        installs the pinned dependencies and Gunicorn
#                        in a layer of their own. Changing the
#                        application's code does not reinstall them.
#   COPY flask_test      adds the application's code.
#   USER flask           runs the main process as an unprivileged user,
#                        not as root.
#   ENV FLASK_APP=...    configures the application. docker container
#                        run --env overrides it (lesson 07).
#   CMD ["/opt/flask/entrypoint.sh"]
#                        starts a script that replaces itself with
#                        Gunicorn, using exec. Gunicorn becomes the
#                        main process, PID 1 (lesson 02).
#
# The lesson runs the image as a service in the background:
#
#   --detach                        runs the container in the
#                                   background (lesson 02).
#   --publish 127.0.0.1:5000:5000   forwards port 5000 on the host's
#                                   loopback address to port 5000 in
#                                   the container. Only programs on
#                                   this host can connect, so no
#                                   firewall port is opened.
#
# Gunicorn listens on 0.0.0.0, every address the container has. Docker
# forwards a published port to the container's own network address, so
# a server that listened only on 127.0.0.1 in the container would never
# receive the connections.
#
# Finally, the lesson stops the container. docker container stop sends
# SIGTERM to the main process, and Gunicorn shuts down cleanly. The
# lesson removes everything that it creates, but always keeps the base
# image, almalinux:10-minimal.

# Stop on unexpected errors, unset variables and failed pipelines.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
# die reports errors; cleanup_add/cleanup_cancel remove owned resources
# on success, failure, Ctrl-C (130) and SIGTERM (143).
# wait_for_flask_test_http waits until the application answers.
source ./bash-utilities.sh
source ./docker-build-flask-test-utilities.sh

# Check the prerequisites: that the commands the script runs are
# installed, that docker can reach the Docker daemon, that no image or
# container already uses a name that the script creates, and that the
# base image, if it is already here, is built for the daemon's CPU. If
# a check fails, inspect what it names and fix it by hand before
# running the script again.
echo '14-docker-build-flask: build and run a Flask web application'
die_if_not_available dirname curl jq sleep
die_if_not_docker_available
die_if_docker_image_exists flask-test
die_if_docker_container_exists docker-basics-flask
die_if_image_not_native almalinux:10-minimal

# 1. Build the image
# Read flask-test/Dockerfile, flask-test/entrypoint.sh and
# flask-test/flask_test/flask_test.py. The build installs Python from
# the AlmaLinux repositories, and the application's dependencies from
# PyPI, the Python Package Index.
echo 'Building flask-test...'
docker image build --tag flask-test ./flask-test
cleanup_add flask-image docker image rm flask-test:latest
echo 'To explore flask-test, run these in another terminal:'
echo '  docker image history flask-test'
echo "  docker image inspect --format '{{json .Config.Env}}' flask-test"
read -r -p 'Press ENTER to continue...'

# 2. Run the application as a service
# --detach prints the container's ID and returns as soon as the
# container starts. Gunicorn takes a moment to start listening, so the
# lesson waits until the application answers.
cleanup_add flask-container docker container rm --force docker-basics-flask
docker container run --detach --name docker-basics-flask \
  --publish 127.0.0.1:5000:5000 flask-test
wait_for_flask_test_http docker-basics-flask 5000

# Ask the application for / from the host, through the published
# port. --fail makes curl fail on an HTTP error status.
echo 'Response from http://127.0.0.1:5000/:'
curl --noproxy '*' --fail --silent --show-error http://127.0.0.1:5000/

# Gunicorn writes its log to stderr, so Docker keeps it as the
# container's log (lesson 13). The number in the second pair of
# brackets is the process ID inside the container. The master is 1:
# entrypoint.sh used exec, so Gunicorn replaced the shell as the main
# process. The master starts two worker processes, which answer the
# requests.
echo 'Container logs:'
docker container logs docker-basics-flask

# docker container top lists the container's processes as the host
# sees them (lesson 04): the Gunicorn master and its two workers. They
# run as the flask user, UID 2500, set by USER flask. The host shows
# the number, unless it has a user of its own with that UID.
echo 'Processes in the container:'
docker container top docker-basics-flask

# --env FLASK_DEBUG=1 overrides the image's ENV, so entrypoint.sh starts
# Flask's development server, which is meant only for local development,
# instead of Gunicorn. Host port 5001 forwards to the same container
# port, 5000: the two ports need not be the same.
echo 'To try the Flask development server, run this in another terminal:'
echo '  docker container run --rm --publish 127.0.0.1:5001:5000 --env FLASK_DEBUG=1 flask-test'
echo 'and query it with: curl http://127.0.0.1:5001/'
echo 'Stop it with Ctrl-C before you press ENTER: the image is removed next.'
read -r -p 'Press ENTER to continue...'

# 3. Stop the application
# docker container stop sends SIGTERM to the main process, then waits
# up to 10 seconds for it to exit before it sends SIGKILL. Gunicorn
# handles SIGTERM: it stops its workers and exits with status 0. Had
# entrypoint.sh started Gunicorn without exec, the shell would be PID 1.
# The shell has no handler for SIGTERM, so as PID 1 it would ignore it,
# and Docker would kill it after 10 seconds, with status 137.
docker container stop docker-basics-flask
docker container inspect --format 'Exit status: {{.State.ExitCode}}' \
  docker-basics-flask
# The last records show Gunicorn handling the signal, and its workers
# and master exiting.
echo 'Container logs after stop:'
docker container logs docker-basics-flask
read -r -p 'Press ENTER to continue...'

# 4. Clean up
# Remove the container, then the flask-test image. The base image,
# almalinux:10-minimal, and the build cache stay.
cleanup_now
echo 'Lesson complete; the container and the image are removed.'

# References:
# https://flask.palletsprojects.com/en/stable/deploying/gunicorn/
# https://docs.gunicorn.org/en/stable/signals.html
# https://docs.docker.com/reference/dockerfile/#user
# https://docs.docker.com/reference/cli/docker/container/run/#publish
