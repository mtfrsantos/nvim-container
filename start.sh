#!/usr/bin/env bash

# Exit immediately if a command exits with a non-zero status
set -e

cd "$(dirname "$0")"
sudo USER_UID=$(id -u) USER_GID=$(id -g) docker compose run --rm dev-container
