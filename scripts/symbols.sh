#!/bin/bash
source exports.sh

# The BugSplat CLI reads the database's OAuth Client ID and Client Secret from these variables.
# Without them, fail the build: crash reports need symbols to show function names and line numbers.
MISSING=""
for NAME in BUGSPLAT_CLIENT_ID BUGSPLAT_CLIENT_SECRET; do
    if [ -z "${!NAME}" ]; then
        MISSING="${MISSING:+$MISSING and }$NAME"
    fi
done
if [ -n "$MISSING" ]; then
    echo "Error: Missing $MISSING. Set BUGSPLAT_CLIENT_ID and BUGSPLAT_CLIENT_SECRET in the build's environment to upload symbols to BugSplat." >&2
    exit 1
fi

# The BugSplat CLI release to download. To move to a newer release, change the version and
# both checksums; each is in the .sha256 file beside its archive on the release page.
CLI_VERSION="0.5.0"
case "$(uname -m)" in
    x86_64)
        CLI_TARGET="x86_64-unknown-linux-musl"
        CLI_SHA256="70f69f95829c4cfa8701dc9fba9a9e142206b110b57d3bf28f8d293ca5364dda"
        ;;
    aarch64 | arm64)
        CLI_TARGET="aarch64-unknown-linux-musl"
        CLI_SHA256="78399a67c9e5015b85fdd56db497929ee7b15bd83b0bbc3ffef4ac204b38c6d0"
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
