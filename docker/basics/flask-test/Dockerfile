# -*- coding: utf-8 -*-
# -------------------------------------------------------------------
# flask-test/Dockerfile: Exploratory Docker file to create a
# flask installation running on almalinux:10-minimal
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

# This Dockerfile creates an image that serves a Flask application
# with Gunicorn on almalinux:10-minimal.

FROM almalinux:10-minimal

LABEL org.opencontainers.image.authors="Sumanth Vepa<svepa@milestone42.com>"
LABEL org.opencontainers.image.description="This is a demo image that runs a Flask application on almalinux:10-minimal"

# PYTHON_VERSION chooses the Python packages, as in lesson 12.
ARG PYTHON_VERSION=3.14

# Install Python and pip as lesson 12 does, with links for the usual
# names. shadow-utils supplies groupadd and useradd, which create the
# unprivileged user flask that runs the application. Its login shell
# is /usr/bin/false, so it cannot log in. /opt/flask is its home and
# working directory, and the only directory it can write to.
RUN microdnf install -y python${PYTHON_VERSION} python${PYTHON_VERSION}-pip \
        shadow-utils \
    && microdnf clean all \
    && ln -s /usr/bin/python${PYTHON_VERSION} /usr/local/bin/python \
    && ln -s /usr/bin/python${PYTHON_VERSION} /usr/local/bin/python3 \
    && ln -s /usr/bin/pip${PYTHON_VERSION} /usr/local/bin/pip \
    && ln -s /usr/bin/pip${PYTHON_VERSION} /usr/local/bin/pip3 \
    && groupadd --gid=2500 flask \
    && useradd --uid=2500 --gid=flask --no-create-home \
        --shell=/usr/bin/false flask \
    && mkdir /opt/flask \
    && chown flask:flask /opt/flask

# WORKDIR sets the directory that later instructions, and the
# container's main process, run in.
WORKDIR /opt/flask

# Copy the requirements on their own, before the application. The
# install layer below is then rebuilt only when the requirements
# change, not every time the application's code changes.
COPY production-requirements.txt /opt/flask/

# Install the application's pinned requirements, and Gunicorn, which
# serves the application. This runs as root, so pip installs them in
# /usr/local, which the flask user can read but not change, and puts
# the flask and gunicorn commands in /usr/local/bin. There is no
# virtual environment: the container already keeps the application
# apart. pip check confirms that the installed packages are compatible.
RUN python -m pip install --no-cache-dir --root-user-action=ignore \
        --requirement production-requirements.txt gunicorn \
    && python -m pip check

# Files that COPY adds belong to root, so the application cannot
# change its own code. COPY keeps the executable bit of entrypoint.sh.
COPY entrypoint.sh /opt/flask/entrypoint.sh
COPY flask_test /opt/flask/flask_test

# USER sets the user that the container's main process runs as.
USER flask

# ENV sets environment variables in the image, and every container
# inherits them; docker container run --env overrides them (lesson 07).
# entrypoint.sh reads the FLASK_ variables:
#   FLASK_APP    the application, as module:object
#   FLASK_PORT   the port that the server listens on in the container
#   FLASK_DEBUG  0 runs Gunicorn; 1 runs Flask's development server
# Gunicorn keeps some state in HOME, so HOME is the flask user's
# writable home.
ENV HOME=/opt/flask
ENV FLASK_APP="flask_test.flask_test:app"
ENV FLASK_PORT=5000
ENV FLASK_DEBUG=0

# EXPOSE documents the port that the server listens on. It does not
# publish the port: docker container run --publish does that.
EXPOSE 5000

# CMD runs entrypoint.sh in exec form. The script starts the server
# with exec, so the server replaces the shell as the main process.
CMD ["/opt/flask/entrypoint.sh"]
