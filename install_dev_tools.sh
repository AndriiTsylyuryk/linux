#!/usr/bin/env bash
set -euo pipefail

command -v apt-get >/dev/null || { echo "Ubuntu or Debian is required." >&2; exit 1; }

SUDO=""
[ "$(id -u)" -eq 0 ] || SUDO="sudo"

python_ok() {
  python3 -c 'import sys; sys.exit(sys.version_info < (3, 9))' 2>/dev/null
}

$SUDO apt-get update

if command -v docker >/dev/null; then
  echo "Docker is already installed"
else
  $SUDO apt-get install -y curl ca-certificates
  curl -fsSL https://get.docker.com | $SUDO sh
fi

if docker compose version >/dev/null 2>&1; then
  echo "Docker Compose is already installed"
else
  $SUDO apt-get install -y docker-compose-plugin || $SUDO apt-get install -y docker-compose-v2
fi

if python_ok; then
  echo "Python 3.9+ is already installed"
else
  $SUDO apt-get install -y python3
  python_ok || { echo "Python 3.9+ is not available in the system repositories." >&2; exit 1; }
fi

if python3 -c 'import django' 2>/dev/null; then
  echo "Django is already installed"
else
  python3 -m pip --version >/dev/null 2>&1 || $SUDO apt-get install -y python3-pip
  $SUDO env PIP_BREAK_SYSTEM_PACKAGES=1 python3 -m pip install django
fi

docker --version
docker compose version
python3 --version
echo "Django $(python3 -m django --version)"
