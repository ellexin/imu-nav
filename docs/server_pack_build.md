# Build offline packs on Ubuntu 24.04

[Documentation index](../README.md)

These scripts build the same Northwestern Federal District display-map and Rust routing packs as the manual GitHub Actions workflows, but on your own Linux server. They do not build the Android APK.

## 1. Install dependencies

Clone the repository and run:

```bash
git clone https://github.com/ellexin/imu-nav.git
cd imu-nav
sudo ./scripts/install-build-deps.sh
```

If the installer reports that Rust should be installed manually (for example, when run without `sudo`), install it as your normal user:

```bash
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
source "$HOME/.cargo/env"
rustup toolchain install 1.100.0 --profile minimal
```

Check the tools:

```bash
java -version
cargo +1.100.0 --version
python3 --version
```

## 2. Build the packs

The default source is Geofabrik's Northwestern Federal District extract:

`https://download.geofabrik.de/russia/northwestern-fed-district-latest.osm.pbf`

Run one or both builders:

```bash
./scripts/build-map.sh
./scripts/build-routing.sh
# or both:
./scripts/build-all.sh
```

The first run downloads the OSM extract into `build/source/`, downloads Planetiler for the map build and compiles the Rust routing builder. Subsequent runs reuse the OSM extract and compiled Rust binaries. Set `FORCE_DOWNLOAD=1` to fetch a fresh OSM extract.

Completed ZIPs and SHA-256 files are written to `dist/`. The routing build also writes `routing-build.json`. The scripts validate the archives and open routing packs with the native checker before reporting success.

## 3. Choose another region or tune the build

All options can be set as environment variables before a command:

```bash
PACK_NAME=Saint-Petersburg \
OSM_URL=https://download.geofabrik.de/russia/northwestern-fed-district-latest.osm.pbf \
CH_THREADS=2 ./scripts/build-routing.sh
```

Supported settings:

- `PACK_NAME`: name embedded in the pack and archive filenames.
- `OSM_URL`: HTTPS URL of an OSM PBF extract.
- `OSM_SHA256`: optional expected 64-character checksum.
- `CH_THREADS`: routing hierarchy worker count: `1`, `2` or `4`.
- `FORCE_DOWNLOAD=1`: replace the cached OSM extract.
- `OSM_FILE`: override the local PBF path.
- `DIST_DIR`: override the output directory.
- `MAP_JAVA_HEAP`: Java heap for Planetiler; default `5g`.
- `MAP_THREADS`: Planetiler worker threads; default `2`.
- `MAP_MAX_ZOOM`: map zoom; default `14`.
- `PLANETILER_VERSION`: Planetiler release; default `v0.10.2`.

Note: the default regional extract covers the Northwestern Federal District, not just Saint Petersburg city. If you need a smaller extract, provide a different Geofabrik or other HTTPS PBF URL and set a matching `PACK_NAME`.

## Notes

- Keep several times the PBF size free while building; intermediate graph and PMTiles files can be large.
- The map build needs outbound HTTPS access to Geofabrik, GitHub Releases and OpenFreeMap style/font resources.
- The routing builder needs Rust 1.100.0 and a C build toolchain. Java/Android SDK are not needed for routing.
- OSM data is © OpenStreetMap contributors and is available under the Open Database License (ODbL). Keep attribution with any redistribution.
