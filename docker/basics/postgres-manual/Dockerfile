# -*- coding: utf-8 -*-
# -------------------------------------------------------------------
# postgres-manual/Dockerfile: Exploratory Dockerfile to explore
# creation of a postgres container. This one requires manual
# invocation of a setup script inside the container.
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

# This Dockerfile comes with postgres installed and a shell script
# to initialize and start the postgres database server within
# the container. However, this script is not run as an entrypoint
# script or a command script. Instead the user is dropped into
# a bash shell and can run the script manually.

# The purpose of this Docker image is to explore the initialization
# and startup of a postgres database server.

# Use the almalinux:10-minimal image as the base image
FROM almalinux:10-minimal

# ARCH_SUFFIX, amd64 or arm64, chooses the repository RPM for the CPU
# of the image. The RPM sets up PGDG's repository for that CPU. There
# is no default: the build fails unless the caller chooses.
ARG ARCH_SUFFIX
RUN test "$ARCH_SUFFIX" = amd64 || test "$ARCH_SUFFIX" = arm64

# EL10 uses ordinary PostgreSQL packages, not EL8/9 module streams.
# We choose PGDG's versioned PG19 packages and /usr/pgsql-19 paths.
# The lesson refreshes the repository RPMs before it builds the image.
# util-linux provides setpriv, which runs a command as another user:
# PostgreSQL refuses to run as root.
COPY ${ARCH_SUFFIX}/pgdg-redhat-repo-latest.noarch.rpm /tmp/pgdg.rpm
RUN rpm -i /tmp/pgdg.rpm \
    && microdnf -y --disablerepo='pgdg*' --enablerepo=pgdg-common --enablerepo=pgdg19 install \
         postgresql19-server util-linux tzdata vim zstd gzip xz procps-ng iproute \
    && microdnf clean all \
    && rm /tmp/pgdg.rpm \
    && test -f /usr/share/zoneinfo/Asia/Kolkata \
    && setpriv --reuid=postgres --regid=postgres --init-groups \
         /usr/pgsql-19/bin/postgres --version

COPY --chmod=0755 setup-postgres.sh initialize-postgres.sh /usr/local/bin/
RUN mkdir -p /docker-entrypoint-initdb.d
ENV PATH="/usr/pgsql-19/bin:${PATH}"
STOPSIGNAL SIGINT
EXPOSE 5432
# No entrypoint: the reader explicitly invokes setup-postgres.sh.
CMD ["/bin/bash"]
