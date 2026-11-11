#!/bin/sh
# Wrapper for docker compose with this repo's settings.
#   ./es setup       download the pinned eScriptorium into vendor/
#   ./es up          start everything (any other args go to docker compose)
set -e
cd "$(dirname "$0")"
VERSION=$(cat ESCRIPTORIUM_VERSION)
if [ "$1" = setup ]; then
  if [ ! -d vendor/escriptorium ]; then
    git clone --depth 1 --branch "$VERSION" https://gitlab.com/scripta/escriptorium.git vendor/escriptorium
  fi
  [ -f variables.env ] || { cp variables.env.example variables.env; echo "Created variables.env; edit the passwords."; }
  # upstream compose reads variables.env from its own folder
  ln -sf ../../variables.env vendor/escriptorium/variables.env
  exit 0
fi
[ -f variables.env ] || { echo "Run ./es setup first"; exit 1; }
export ESCRIPTORIUM_VERSION="$VERSION"
. ./compose.env
exec docker compose -p escriptorium-local \
  --project-directory vendor/escriptorium \
  -f vendor/escriptorium/docker-compose.yml -f compose.local.yml "$@"
