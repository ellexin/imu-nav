#!/usr/bin/env bash
# Install the host tools needed to build offline map and routing packs on Ubuntu 24.04.
set -euo pipefail

if [[ ! -r /etc/os-release ]] || ! grep -q '^VERSION_ID="24.04"' /etc/os-release; then
  echo "This installer targets Ubuntu 24.04." >&2
  exit 1
fi
if [[ "$EUID" -ne 0 ]]; then
  echo "Run with sudo: sudo ./scripts/install-build-deps.sh" >&2
  exit 1
fi

apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
  ca-certificates curl unzip zip time python3 python3-venv \
  openjdk-21-jdk-headless build-essential pkg-config libssl-dev

if ! id -u "${SUDO_USER:-}" >/dev/null 2>&1 || [[ -z "${SUDO_USER:-}" ]]; then
  echo "Packages installed. Now install Rust as your normal login user:" >&2
  echo "  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh" >&2
  echo "  source \"\$HOME/.cargo/env\"" >&2
  echo "  rustup toolchain install 1.100.0 --profile minimal" >&2
  exit 0
fi

# Install Rust for the invoking user, never as root.
sudo -u "$SUDO_USER" -H bash -lc '
  if ! command -v rustup >/dev/null 2>&1; then
    curl --proto "=https" --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --profile minimal
  fi
  source "$HOME/.cargo/env"
  rustup toolchain install 1.100.0 --profile minimal
'
echo "Dependencies installed. Log out/in if your shell cannot find cargo."
