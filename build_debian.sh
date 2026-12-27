#!/bin/bash
# Builds the dbx .deb (DBX) for one or all architectures by repackaging
# upstream's own .deb, after checking upstream's signature on it.

dbx_VERSION=$1
BUILD_VERSION=$2
ARCH=${3:-amd64}  # Default to amd64 if no architecture specified

if [ -z "$dbx_VERSION" ] || [ -z "$BUILD_VERSION" ]; then
    echo "Usage: $0 <dbx_version> <build_version> [architecture]"
    echo "Example: $0 0.6.85 1 arm64"
    echo "Example: $0 0.6.85 1 all    # Build for all architectures"
    echo "Supported architectures: amd64, arm64, all"
    exit 1
fi

# Upstream signs its updater artifacts with its Tauri updater key (minisign).
# This is the public key from upstream's src-tauri/tauri.conf.json
# (plugins.updater.pubkey, key id 914F2317BBB6C7DF). A download that doesn't
# verify against it is never packaged; if upstream rotates the key, the build
# fails here and the new key has to be checked and pinned by hand.
UPSTREAM_MINISIGN_KEY="RWTfx7a7FyNPkSgMFBEXIVLl9fJAaOT+ZqH2JSer4CSdfdIBBzawniaC"

# Runtime dependencies, measured on upstream's binaries (readelf -d,
# readelf --dyn-syms): glibc 2.34 on both architectures, so every suite takes
# both. The tray icon dlopen()s libayatana-appindicator3 (or the older
# libappindicator3), which upstream's own .deb also depends on.
DBX_DEPENDS="libc6 (>= 2.34), libgcc-s1, libwebkit2gtk-4.1-0, libjavascriptcoregtk-4.1-0, libsoup-3.0-0, libgtk-3-0t64 | libgtk-3-0, libglib2.0-0t64 | libglib2.0-0, libgdk-pixbuf-2.0-0 | libgdk-pixbuf2.0-0, libcairo2, libdbus-1-3, libwayland-client0, libfontconfig1, libayatana-appindicator3-1 | libappindicator3-1"

for tool in minisign jq; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "❌ $tool is required to verify upstream's signature (apt install $tool)"
        exit 1
    fi
done

BASE_URL="https://github.com/t8y2/dbx/releases/download/v${dbx_VERSION}"

# Upstream publishes no .sig next to its .debs: the signatures live in the
# release's latest.json (the Tauri updater manifest), which upstream uploads
# last, after the stable .debs. The stable DBX_<ver>_<arch>.deb is the promoted
# beta build the manifest points at (byte-identical), so the manifest's
# signature covers it.
fetch_manifest() {
    rm -f latest.json
    if ! wget -q "${BASE_URL}/latest.json" -O latest.json; then
        echo "❌ Failed to download latest.json for v${dbx_VERSION}"
        return 1
    fi
    local manifest_version
    manifest_version=$(jq -r .version latest.json)
    if [ "$manifest_version" != "$dbx_VERSION" ]; then
        echo "❌ latest.json of v${dbx_VERSION} describes version '${manifest_version}'"
        return 1
    fi
}

# Function to map Debian architecture to the upstream .deb asset name
get_dbx_release() {
    local arch=$1
    case "$arch" in
        "amd64"|"arm64")
            echo "DBX_${dbx_VERSION}_${arch}"
            ;;
        *)
            echo ""
            ;;
    esac
}

# Debian architecture -> the updater manifest's platform key
get_manifest_platform() {
    case "$1" in
        "amd64") echo "linux-x86_64-deb" ;;
        "arm64") echo "linux-aarch64-deb" ;;
    esac
}

# Function to build for a specific architecture
build_architecture() {
    local build_arch=$1
    local dbx_release
    local platform

    dbx_release=$(get_dbx_release "$build_arch")
    if [ -z "$dbx_release" ]; then
        echo "❌ Unsupported architecture: $build_arch"
        echo "Supported architectures: amd64, arm64"
        return 1
    fi
    platform=$(get_manifest_platform "$build_arch")

    echo "Building for architecture: $build_arch using $dbx_release"

    # Clean up any previous builds for this architecture
    rm -rf "$dbx_release" || true
    rm -f "${dbx_release}.deb" "${dbx_release}.deb.minisig" || true

    if ! wget -q "${BASE_URL}/${dbx_release}.deb"; then
        echo "❌ Failed to download ${dbx_release}.deb"
        return 1
    fi

    # Tauri's signature is a base64-encoded minisign signature
    if ! jq -er --arg p "$platform" '.platforms[$p].signature' latest.json | base64 -d > "${dbx_release}.deb.minisig" \
        || ! minisign -V -P "$UPSTREAM_MINISIGN_KEY" -x "${dbx_release}.deb.minisig" -m "${dbx_release}.deb"; then
        echo "❌ ${dbx_release}.deb does not verify against upstream's signing key"
        return 1
    fi
    rm -f "${dbx_release}.deb.minisig"

    if [ "$(dpkg-deb -f "${dbx_release}.deb" Package)" != "dbx" ]; then
        echo "❌ ${dbx_release}.deb is not upstream's dbx package"
        return 1
    fi

    # Unpack only the payload; the control data (and its Depends) is replaced by ours
    if ! dpkg-deb -x "${dbx_release}.deb" "$dbx_release"; then
        echo "❌ Failed to extract DBX .deb for $build_arch"
        return 1
    fi

    rm -f "${dbx_release}.deb"

    if [ ! -f "$dbx_release/usr/bin/dbx" ] || [ ! -f "$dbx_release/usr/share/applications/DBX.desktop" ]; then
        echo "❌ Unexpected package layout: $dbx_release/usr/bin/dbx or DBX.desktop not found"
        return 1
    fi

    # One package for every suite, versioned <ver>-<build>~griffo: the ~ keeps
    # it below a distro's own build of the same version.
    FULL_VERSION="$dbx_VERSION-${BUILD_VERSION}~griffo_${build_arch}"
    echo "  Building $FULL_VERSION"

    if ! docker build . -t "dbx-$build_arch" \
        --build-arg dbx_VERSION="$dbx_VERSION" \
        --build-arg BUILD_VERSION="$BUILD_VERSION" \
        --build-arg FULL_VERSION="$FULL_VERSION" \
        --build-arg ARCH="$build_arch" \
        --build-arg DBX_RELEASE="$dbx_release" \
        --build-arg DBX_DEPENDS="$DBX_DEPENDS"; then
        echo "❌ Failed to build Docker image for $build_arch"
        return 1
    fi

    id="$(docker create "dbx-$build_arch")"
    if ! docker cp "$id:/dbx_$FULL_VERSION.deb" - > "./dbx_$FULL_VERSION.deb"; then
        echo "❌ Failed to extract .deb package for $build_arch"
        return 1
    fi
    docker rm "$id" >/dev/null || true

    if ! tar -xf "./dbx_$FULL_VERSION.deb"; then
        echo "❌ Failed to extract .deb contents for $build_arch"
        return 1
    fi

    # Clean up extracted directory
    rm -rf "$dbx_release" || true

    echo "✅ Successfully built for $build_arch"
    return 0
}

if ! fetch_manifest; then
    exit 1
fi

# Main build logic
if [ "$ARCH" = "all" ]; then
    echo "🚀 Building dbx $dbx_VERSION-$BUILD_VERSION for all supported architectures..."
    echo ""

    # All supported architectures (upstream publishes amd64 and arm64 .debs only)
    ARCHITECTURES=("amd64" "arm64")

    for build_arch in "${ARCHITECTURES[@]}"; do
        echo "==========================================="
        echo "Building for architecture: $build_arch"
        echo "==========================================="

        if ! build_architecture "$build_arch"; then
            echo "❌ Failed to build for $build_arch"
            exit 1
        fi

        echo ""
    done

    rm -f latest.json
    echo "🎉 All architectures built successfully!"
    echo "Generated packages:"
    ls -la dbx_*.deb
else
    # Build for single architecture
    if ! build_architecture "$ARCH"; then
        exit 1
    fi
    rm -f latest.json
fi
