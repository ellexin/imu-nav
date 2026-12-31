#!/usr/bin/env bash
# Build both offline map and routing packs, reusing the downloaded OSM extract.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
"$SCRIPT_DIR/build-map.sh"
"$SCRIPT_DIR/build-routing.sh"
echo "All packs are ready in $(cd "$SCRIPT_DIR/.." && pwd)/dist"
