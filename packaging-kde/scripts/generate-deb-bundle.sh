#!/bin/bash
# SPDX-FileCopyrightText: 2026 Atay Özcan <atay@oezcan.me>
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Genera bundle.tar.gz richiesto da packaging-kde/packaging/deb/postinst.
# Compila il workspace in release e impacchetta i binari + file di supporto
# nel formato atteso dall'installer debian.

set -euo pipefail

cd -- "$(dirname -- "$0")/.."

RELEASE_DIR="target/release"
BUNDLE_NAME="sentinel-kde-debian"
STAGING="$(mktemp -d)"
cleanup() { rm -rf -- "$STAGING"; }
trap cleanup EXIT

step() { printf '==> %s\n' "$*"; }

step "Compilo il workspace in modalità release…"
cargo build --release

step "Preparo lo staging per $BUNDLE_NAME…"
PKG="$STAGING/$BUNDLE_NAME"
mkdir -p "$PKG"

# Binari del workspace
for bin in libpam_sentinel.so sentinel-polkit-agent sentinel-helper-kde sentinel-broker; do
    src="$RELEASE_DIR/$bin"
    [[ -f "$src" ]] || { echo "Binario mancante: $src" >&2; exit 1; }
    install -m 755 "$src" "$PKG/$bin"
done

# File di configurazione e supporto (esistenti o vuoti se assenti)
for f in config/sentinel.conf config/polkit-1; do
    if [[ -f "$f" ]]; then
        cp -a "$f" "$PKG/"
    fi
done

# File di sistema (systemd, dbus, man) se presenti
for d in packaging-kde/packaging/systemd packaging-kde/packaging/dbus packaging-kde/packaging/man; do
    if [[ -d "$d" ]]; then
        cp -a "$d" "$PKG/"
    fi
done

# Script di installazione root (transactionale, con rollback)
cp -a packaging-kde/install.sh packaging-kde/uninstall.sh "$PKG/"

step "Creo bundle.tar.gz…"
tar -C "$STAGING" -czf "packaging-kde/packaging/deb/bundle.tar.gz" "$BUNDLE_NAME"
echo "Creato: packaging-kde/packaging/deb/bundle.tar.gz"
