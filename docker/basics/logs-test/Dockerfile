# -*- coding: utf-8 -*-
# -------------------------------------------------------------------
# logs-test/Dockerfile: Build the image whose main process prints the
# log records for lesson 13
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

FROM almalinux:10-minimal

# --chmod makes the copied script executable inside the image.
COPY --chmod=0755 generate-logs.sh /usr/local/bin/generate-logs.sh

# A container started without a command runs this script as its main
# process.
CMD ["/usr/local/bin/generate-logs.sh"]
