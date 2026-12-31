#!/usr/bin/env bash
# Build the offline display-map ZIP for the selected OSM extract.
set -euo pipefail
source "$(dirname "$0")/pack-common.sh"

need_command java
need_command python3
need_command curl
download_osm

PLANETILER_VERSION="${PLANETILER_VERSION:-v0.10.2}"
PLANETILER_JAR="${PLANETILER_JAR:-$ROOT/build/planetiler-$PLANETILER_VERSION.jar}"
MAP_JAVA_HEAP="${MAP_JAVA_HEAP:-5g}"
MAP_THREADS="${MAP_THREADS:-2}"
MAP_MAX_ZOOM="${MAP_MAX_ZOOM:-14}"
RESOURCES_DIR="$ROOT/build/map-resources"
TILES_FILE="$ROOT/build/$PACK_SLUG.pmtiles"
OUTPUT="$DIST_DIR/map-$PACK_SLUG.zip"

if [[ ! -s "$PLANETILER_JAR" ]]; then
  echo "Downloading Planetiler $PLANETILER_VERSION"
  curl --fail --location --retry 5 --retry-all-errors \
    "https://github.com/onthegomap/planetiler/releases/download/$PLANETILER_VERSION/planetiler.jar" \
    -o "$PLANETILER_JAR"
fi

rm -rf "$RESOURCES_DIR"
python3 tools/make_map_pack.py --prepare-resources "$RESOURCES_DIR"
layers="$(python3 tools/make_map_pack.py --print-layers --resources-dir "$RESOURCES_DIR")"
if [[ -z "$layers" ]]; then
  echo "No map layers were selected from the downloaded styles." >&2
  exit 1
fi

echo "Building map tiles for $PACK_NAME (this may take a long time)."
java "-Xmx$MAP_JAVA_HEAP" -jar "$PLANETILER_JAR" \
  --osm-path="$OSM_FILE" --download --output="$TILES_FILE" \
  --maxzoom="$MAP_MAX_ZOOM" --tile-compression=gzip --only-layers="$layers" \
  --languages=en,uk,ru --exclude-ids=true --threads="$MAP_THREADS" \
  --storage=mmap --tmpdir="$ROOT/build/map-tmp"

python3 tools/make_map_pack.py --tiles "$TILES_FILE" --name "$PACK_NAME" \
  --out "$OUTPUT" --resources-dir "$RESOURCES_DIR" \
  --source-sha256 "$OSM_SHA256_ACTUAL"
python3 tools/verify_map_pack.py "$OUTPUT"
(cd "$DIST_DIR" && sha256sum "$(basename "$OUTPUT")" > "$(basename "$OUTPUT").sha256")
echo "Map pack ready: $OUTPUT"
