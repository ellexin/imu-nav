#!/usr/bin/env bash
# Shared configuration and helpers for local offline-pack builds.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

PACK_NAME="${PACK_NAME:-Northwestern-Federal-District}"
OSM_URL="${OSM_URL:-https://download.geofabrik.de/russia/northwestern-fed-district-latest.osm.pbf}"
OSM_SHA256="${OSM_SHA256:-}"
CH_THREADS="${CH_THREADS:-2}"
PACK_SLUG="$(printf '%s' "$PACK_NAME" | tr '[:upper:]' '[:lower:]')"
OSM_FILE="${OSM_FILE:-$ROOT/build/source/$PACK_SLUG.osm.pbf}"
DIST_DIR="${DIST_DIR:-$ROOT/dist}"

if [[ ! "$PACK_NAME" =~ ^[A-Za-z][A-Za-z0-9_-]{0,31}$ ]]; then
  echo "PACK_NAME must start with a letter and contain only letters, digits, _ or - (max 32 chars)." >&2
  exit 2
fi
if [[ ! "$OSM_URL" =~ ^https:// ]]; then
  echo "OSM_URL must use HTTPS." >&2
  exit 2
fi
if [[ -n "$OSM_SHA256" && ! "$OSM_SHA256" =~ ^[0-9a-fA-F]{64}$ ]]; then
  echo "OSM_SHA256 must be 64 hexadecimal characters." >&2
  exit 2
fi
if [[ "$CH_THREADS" != 1 && "$CH_THREADS" != 2 && "$CH_THREADS" != 4 ]]; then
  echo "CH_THREADS must be 1, 2 or 4." >&2
  exit 2
fi

mkdir -p "$(dirname "$OSM_FILE")" "$DIST_DIR" "$ROOT/build"

download_osm() {
  if [[ "${FORCE_DOWNLOAD:-0}" == "1" || ! -s "$OSM_FILE" ]]; then
    echo "Downloading OSM extract: $OSM_URL"
    rm -f "$OSM_FILE.part"
    curl --fail --location --retry 5 --retry-all-errors --retry-delay 3 \
      --connect-timeout 30 --proto '=https' --proto-redir '=https' \
      "$OSM_URL" --output "$OSM_FILE.part"
    mv "$OSM_FILE.part" "$OSM_FILE"
  else
    echo "Reusing existing extract: $OSM_FILE"
  fi

  # Reject empty/truncated responses and HTML error pages before expensive builds.
  if [[ ! -s "$OSM_FILE" || "$(stat -c '%s' "$OSM_FILE")" -lt 1048576 ]]; then
    echo "OSM extract is missing or unexpectedly small: $OSM_FILE" >&2
    exit 1
  fi
  local actual
  actual="$(sha256sum "$OSM_FILE" | cut -d' ' -f1)"
  if [[ -n "$OSM_SHA256" && "$actual" != "${OSM_SHA256,,}" ]]; then
    echo "OSM SHA-256 mismatch: expected $OSM_SHA256, got $actual" >&2
    exit 1
  fi
  OSM_SHA256_ACTUAL="$actual"
  export OSM_SHA256_ACTUAL
  echo "OSM SHA-256: $actual"
}

need_command() {
  command -v "$1" >/dev/null 2>&1 || {
    echo "Missing command '$1'. Run: sudo ./scripts/install-build-deps.sh" >&2
    exit 1
  }
}
