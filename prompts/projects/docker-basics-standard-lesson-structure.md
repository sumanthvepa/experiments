# Standard Structure of a docker/basics Lesson

This file describes how a lesson in docker/basics is written. Use it
to bring a lesson that has not been reviewed yet up to the standard
of the reviewed ones. The best examples are 10-docker-build-node.sh,
11-docker-build-node-optimized.sh, 12-docker-build-python.sh and
13-docker-logs.sh. Read one or two of them before you start.

Paths are relative to docker/basics/.

## Audience

The owner of this repository is also the student. They learn by
reading a lesson, running it, and then running variations of its
commands in another terminal. Judge what needs explaining by what
the earlier lessons have taught them, not by what a generic beginner
knows.

## Layout of a lesson script

A lesson has these parts, in this order:

1. The shebang, the coding line and the license header. The first
   line of the header names the file and says what it explores.
   Keep the existing copyright years.
2. An overview under the heading `What this lesson teaches`.
3. The setup: `set -euo pipefail`, `cd` to the lesson's directory,
   and `source` of the helpers, each with a one-line comment.
4. The banner and the prerequisite checks.
5. Numbered sections, one for each step of the lesson.
6. The last numbered section, `Clean up`.
7. Optional notes on what a killed run can leave behind, then
   `# References:` with links to the official documentation.

A skeleton:

```bash
#!/bin/bash
# -*- coding: utf-8 -*-
# -------------------------------------------------------------------
# NN-docker-topic.sh: Explore ...
# (license header)
# -------------------------------------------------------------------

# What this lesson teaches
# ------------------------
# (overview)

# Stop on unexpected errors, unset variables and failed pipelines.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
# die reports errors; cleanup_add/cleanup_cancel remove owned resources
# on success, failure, Ctrl-C (130) and SIGTERM (143).
source ./bash-utilities.sh

# Check the prerequisites: that the commands the script runs are
# installed, that docker can reach the Docker daemon, that no image or
# container already uses a name that the script creates, and that the
# base image, if it is already here, is built for the daemon's CPU. If
# a check fails, inspect what it names and fix it by hand before
# running the script again.
echo 'NN-docker-topic: one line on what the lesson does'
die_if_not_available dirname ...
die_if_not_docker_available
die_if_docker_image_exists topic-test
die_if_docker_container_exists docker-basics-topic
die_if_image_not_native almalinux:10-minimal

# 1. First step
# (concept comment)
docker ...
read -r -p 'Press ENTER to continue...'

# N. Clean up
# Remove the topic-test image. The base image is kept.
cleanup_now
echo 'Lesson complete; the container and the image are removed.'

# References:
# https://docs.docker.com/...
```

Leave out the checks that do not apply. For example, a lesson that
builds no image has no `die_if_docker_image_exists`. Check for Buildx
with `die_if_not_buildx_available` only in a lesson that needs it.

## The overview

The overview says what the lesson teaches, not how the script works.

- Start with what the lesson builds or does, and why it is useful.
- Say what is new compared with the earlier lessons, and name the
  lessons that it builds on, for example "Lesson 08 introduced COPY
  and ARG".
- Show the key Dockerfile instructions or command options in an
  indented table, with a short explanation of each.
- Use a small ASCII diagram only when it shows a mechanism more
  clearly than words do, as in 13-docker-logs.sh.
- End with what the lesson finally shows, and say that it removes
  everything it creates but always keeps almalinux:10-minimal.

Do not list host requirements, untested platforms or daemon modes in
a block of notes at the top. The prerequisite checks cover what the
script needs. Mention a platform limitation only where it affects
what the reader sees, in the section where it matters.

## Sections

- Number the sections `# 1. Title`, `# 2. Title` and so on.
- Comments explain Docker concepts: what an instruction or option
  does, and why. Use short paragraphs with one idea each. Do not
  explain the script's own mechanics, such as cleanup keys, retry
  counts or why a variable exists. A helper call needs at most a
  short line on the concept behind it.
- The Docker commands the lesson teaches appear in the lesson
  itself, where the reader can see and copy them. Use a helper for
  scaffolding, such as waiting for a server, downloading a file or
  checking a name, not to hide the command being taught.
- Use long options, such as `--detach` and `--interactive`. Mention
  the short form in a comment where the reader is likely to meet it.
- Use the full command group, such as `docker container run` and
  `docker image build`. Mention the short alias in a comment when it
  is common, such as `docker logs`.
- Prefer `docker container run --rm` to create, start, inspect and
  rm, unless the lesson needs the container after it exits.
- Name containers `docker-basics-<topic>`. Name images after their
  build context directory, such as `python-test`.
- Show what Docker does, rather than verify it at length. Print the
  output of the commands. A short check with `die` is fine where a
  wrong result would make the rest of the lesson misleading, such
  as the version of a runtime that was just installed.
- Where the reader can explore further, print the commands to run
  in another terminal, introduced by
  `echo 'To explore X, run these in another terminal:'`. If they
  must finish before the next step removes something, say so.

## Pauses and messages

- Pause with `read -r -p 'Press ENTER to continue...'` at the end of
  each section that the reader should look at.
- Prompts and messages do not predict what the script will do next.
  The exception is a prompt that tells the reader what to do, such as
  `Press ENTER to continue, then press Ctrl-C once after a data row...`.
- The final message says what was removed, for example
  `Lesson complete; the image is removed.`

## Resources and cleanup

Each lesson leaves Docker as it found it. The reader may run lessons
out of order, and months apart.

- A lesson builds or pulls everything it uses, and removes it at the
  end. It never relies on resources from another lesson, and never
  keeps an image for a later lesson.
- almalinux:10-minimal is always kept. Pull it with
  `pull_image_if_absent_and_keep`. Any other image that the run
  pulled is removed; an image that was already there is kept.
- Build cache is left alone.
- Register a cleanup command with `cleanup_add` as soon as the
  resource might exist, before the command that creates it can fail
  halfway. For a container with a fixed name, that is just before
  `docker container run`.
- End the lesson with `cleanup_now` in the `Clean up` section, so the
  reader sees each cleanup command as it runs. Use `cleanup_cancel`
  only when the lesson removes the resource itself earlier.
- A lesson can be run again straight after it finishes. A run stopped
  by Ctrl-C or an error still removes what it created.

## Build contexts and Dockerfiles

- A lesson's build context is a directory named after its image, such
  as `python-test/`, with its own license-headed Dockerfile.
- Dockerfile comments follow the same rule as the lesson: explain the
  instruction and why it is there.
- Python images use Python 3.14 from the AlmaLinux packages, as in
  python-test/Dockerfile, without a virtual environment: the
  container already keeps the application apart.

## Tests

Each lesson has an Expect driver, tests/NN-docker-topic.exp, which
`tests/run-tutorial-test.sh` finds by the lesson's file name. When a
lesson changes, update its driver to match: its prompts, messages,
names and checks. Then run every scenario:

```bash
tests/run-tutorial-test.sh NN-docker-topic.sh all
```

If a shared helper or build context changes, also run the tests of
every other lesson that uses it. Find them with `git grep`.

## Renumbering

When a lesson is renumbered, rename its test driver to match, and
change every reference to the old name or number: the header, the
banner, the driver's header and checksum list, and mentions such as
"lesson 13" in other lessons and build contexts. Check with
`git grep` that nothing in docker/basics still uses the old name.
