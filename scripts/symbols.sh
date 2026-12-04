#!/bin/bash
source exports.sh

# The BugSplat CLI reads the database's OAuth Client ID and Client Secret from these variables.
if [ -z "$BUGSPLAT_CLIENT_ID" ] || [ -z "$BUGSPLAT_CLIENT_SECRET" ]; then
    echo "Warning: BUGSPLAT_CLIENT_ID and BUGSPLAT_CLIENT_SECRET are not set, so symbols were not uploaded."
    exit 0
fi

# The BugSplat CLI release to download. To move to a newer release, change the version and
# both checksums; each is in the .sha256 file beside its archive on the release page.
CLI_VERSION="0.2.0"
case "$(uname -m)" in
    x86_64)
        CLI_TARGET="x86_64-unknown-linux-musl"
        CLI_SHA256="REPLACE_WITH_V0.2.0_SHA256"
        ;;
    aarch64 | arm64)
        CLI_TARGET="aarch64-unknown-linux-musl"
        CLI_SHA256="REPLACE_WITH_V0.2.0_SHA256"
        ;;
    *)
        echo "Error: the BugSplat CLI has no build for $(uname -m)"
        exit 1
        ;;
esac

CLI_DIR="$CRASHPAD_DIR/tools/bugsplat-cli-$CLI_VERSION-$CLI_TARGET"
CLI="$CLI_DIR/bugsplat"

# Download the BugSplat CLI if this version isn't there yet
if [ ! -x "$CLI" ]; then
    if [[ "$CLI_SHA256" == REPLACE_WITH_* ]]; then
        echo "Error: the BugSplat CLI checksum in $0 is a placeholder. Set it to the SHA-256 of bugsplat-cli-$CLI_TARGET.tar.gz from v$CLI_VERSION."
        exit 1
    fi

    ARCHIVE="bugsplat-cli-$CLI_TARGET.tar.gz"
    TEMP_DIR="$(mktemp -d)"
    trap 'rm -rf "$TEMP_DIR"' EXIT

    echo "Downloading BugSplat CLI v$CLI_VERSION"
    if ! curl -fsSL "https://github.com/BugSplat-Git/bugsplat-cli/releases/download/v$CLI_VERSION/$ARCHIVE" -o "$TEMP_DIR/$ARCHIVE"; then
        echo "Error: Failed to download $ARCHIVE"
        exit 1
    fi

    ACTUAL="$(sha256sum "$TEMP_DIR/$ARCHIVE" | cut -d ' ' -f 1)"
    if [ "$ACTUAL" != "$CLI_SHA256" ]; then
        echo "Error: Checksum mismatch for $ARCHIVE: expected $CLI_SHA256, got $ACTUAL"
        exit 1
    fi

    tar -xzf "$TEMP_DIR/$ARCHIVE" -C "$TEMP_DIR"
    mkdir -p "$CLI_DIR"
    mv "$TEMP_DIR/bugsplat-cli-$CLI_TARGET/bugsplat" "$CLI"
    chmod +x "$CLI"
fi

"$CLI" symbols upload -b "$BUGSPLAT_DATABASE" \
    -a "$BUGSPLAT_APP_NAME" \
    -v "$BUGSPLAT_APP_VERSION" \
    -d "$PROJECT_DIR/out" \
    -f "{$MODULE_NAME,*.so.2}" \
    --dump-syms
