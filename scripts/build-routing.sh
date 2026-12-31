#!/usr/bin/env bash
# Build car, walking and combined offline-routing ZIPs from the same OSM extract.
set -euo pipefail
source "$(dirname "$0")/pack-common.sh"

need_command cargo
need_command python3
need_command unzip
download_osm

if [[ "$CH_THREADS" != 1 && "$CH_THREADS" != 2 && "$CH_THREADS" != 4 ]]; then
  echo "CH_THREADS must be 1, 2 or 4." >&2
  exit 2
fi

BIN_DIR="$ROOT/native/target/release"
WORK_DIR="$ROOT/build/routing-work"
IMPORT_DIR="$ROOT/build/routing-import"
mkdir -p "$WORK_DIR" "$DIST_DIR"

echo "Compiling routing builder (first build can take several minutes)."
cargo +1.100.0 build --locked --release --manifest-path native/Cargo.toml \
  -p imu-nav-routing --features builder

echo "Building combined car + walking graph for $PACK_NAME."
/usr/bin/time -v -o "$ROOT/build/routing-build-time.txt" \
  "$BIN_DIR/build-routing" --osm "$OSM_FILE" --out "$WORK_DIR/graph" \
  --name "$PACK_NAME" --threads "$CH_THREADS"

combined="$DIST_DIR/routing-$PACK_SLUG-car-walk.zip"
mv "$WORK_DIR/graph.zip" "$combined"
python3 tools/verify_routing_pack.py "$combined"

for mode in car walk; do
  echo "Creating $mode-only pack."
  "$BIN_DIR/subset-routing" "$WORK_DIR/graph" "$WORK_DIR/$mode" "$mode"
  archive="$DIST_DIR/routing-$PACK_SLUG-$mode.zip"
  mv "$WORK_DIR/$mode.zip" "$archive"
  python3 tools/verify_routing_pack.py "$archive"
  rm -rf "$WORK_DIR/$mode"
  rm -rf "$IMPORT_DIR"
  mkdir -p "$IMPORT_DIR"
  unzip -q "$archive" -d "$IMPORT_DIR"
  "$BIN_DIR/check-routing" "$IMPORT_DIR"
done

# Verify the combined archive can also be opened by the native importer.
rm -rf "$IMPORT_DIR"
mkdir -p "$IMPORT_DIR"
unzip -q "$combined" -d "$IMPORT_DIR"
"$BIN_DIR/check-routing" "$IMPORT_DIR"

for mode in car walk car-walk; do
  (cd "$DIST_DIR" && sha256sum "routing-$PACK_SLUG-$mode.zip" > "routing-$PACK_SLUG-$mode.zip.sha256")
done

python3 - "$DIST_DIR/routing-build.json" "$PACK_NAME" "$OSM_URL" "$OSM_SHA256_ACTUAL" "$CH_THREADS" "$PACK_SLUG" <<'PY'
import json, sys
from pathlib import Path
out, name, url, checksum, threads, slug = sys.argv[1:]
archives = {}
for mode in ("car", "walk", "car-walk"):
    path = Path("dist") / f"routing-{slug}-{mode}.zip"
    archives[mode] = {"filename": path.name, "bytes": path.stat().st_size}
Path(out).write_text(json.dumps({
    "name": name, "source_url": url, "source_sha256": checksum,
    "ch_threads": int(threads), "archives": archives
}, indent=2) + "\n")
PY

echo "Routing packs ready in $DIST_DIR"
