#!/bin/bash
set -euo pipefail

cd -- "$(dirname -- "$0")"

fail() { printf 'Errore: %s\n' "$*" >&2; exit 1; }
step() { printf '==> %s\n' "$*"; }
warn() { printf 'Attenzione: %s\n' "$*" >&2; }

# --- Rilevamento installazione esistente ---
if [[ -f /var/lib/sentinel/install.state ]] || \
   grep -q 'pam_sentinel\.so' /etc/pam.d/polkit-1 2>/dev/null || \
   [[ -e /usr/lib/sentinel-helper-kde ]] || \
   [[ -e /usr/lib/$(uname -m)-linux-gnu/security/pam_sentinel.so ]] || \
   [[ -e /usr/lib64/security/pam_sentinel.so ]]; then
    fail "Sentinel risulta già installato nel sistema. Esegui ./disinstalla.sh prima di reinstallare."
fi

# --- Verifica ambiente di esecuzione ---
[[ $EUID -ne 0 ]] || fail "Avvia lo script come utente grafico, senza sudo."

if [[ -z "${SENTINEL_SKIP_ENV_CHECKS:-}" ]]; then
    [[ -t 0 ]] || fail "Esegui lo script da un terminale interattivo."
    [[ -t 0 ]] || fail "Esegui lo script da un terminale interattivo."
    case $(dpkg --print-architecture) in
        amd64) DEB_ARCH=amd64 ;;
        arm64) DEB_ARCH=arm64 ;;
        *) fail "Architettura non supportata: previste amd64 e arm64." ;;
    esac
    source /etc/os-release
    [[ ${ID:-} == debian && ${VERSION_ID:-} == 13 ]] || fail "Richiede Debian 13."
    [[ ${XDG_SESSION_TYPE:-} == wayland && ${XDG_CURRENT_DESKTOP:-} == *KDE* ]] ||
        fail "Avvia lo script da una sessione KDE Wayland."
    [[ -n ${XDG_SESSION_ID:-} ]] || fail "Sessione grafica non identificata."
    [[ $(loginctl show-session "$XDG_SESSION_ID" -p Active --value) == yes ]] ||
        fail "La sessione grafica non è attiva."
else
    step "SENTINEL_SKIP_ENV_CHECKS attivo: salto controlli ambientali (test)."
    case $(dpkg --print-architecture) in
        amd64) DEB_ARCH=amd64 ;;
        arm64) DEB_ARCH=arm64 ;;
        *) fail "Architettura non supportata: previste amd64 e arm64." ;;
    esac
    source /etc/os-release
    [[ ${ID:-} == debian && ${VERSION_ID:-} == 13 ]] || fail "Richiede Debian 13."
fi

if ! id -nG | tr ' ' '\n' | grep -Fxq sudo; then
    fail "L'utente '$USER' non appartiene al gruppo sudo.

Procedi così:
  1. Da root: usermod -aG sudo $USER
  2. Esegui logout e login (o newgrp sudo)
  3. Rilancia: ./installa.sh"
fi

if [[ -z "${SENTINEL_SKIP_ENV_CHECKS:-}" ]]; then
    systemctl --user is-active --quiet graphical-session.target ||
        fail "La sessione grafica systemd non è attiva."
fi

# --- Scelta modalità operativa ---
echo ""
echo "Sentinel non è installato nel sistema."
echo "Scegli come procedere:"
echo "  1) Installa nel sistema (compila, testa e installa direttamente)"
echo "  2) Crea solo il pacchetto .deb (per distribuzione e installazione successiva)"
echo ""
read -r -p "Scelta [1/2]: " choice

case "$choice" in
    1) MODE="install" ;;
    2) MODE="deb" ;;
    *) fail "Scelta non valida." ;;
esac

# --- Dipendenze di sistema (compilazione + runtime) ---
ensure_apt_installed() {
    local pkgs=("$@")
    local missing=()
    for p in "${pkgs[@]}"; do
        if [[ $(dpkg-query -W -f='${db:Status-Status}' "$p" 2>/dev/null || true) != "install ok installed" ]]; then
            missing+=("$p")
        fi
    done
    if (( ${#missing[@]} > 0 )); then
        step "Installo dipendenze mancanti: ${missing[*]}"
        sudo apt-get update -qq
        if ! sudo apt-get install -y --no-install-recommends "${missing[@]}" 2>/dev/null; then
            warn "Installazione in blocco fallita, provo i pacchetti singolarmente…"
            local failed=()
            for p in "${missing[@]}"; do
                if ! sudo apt-get install -y --no-install-recommends "$p" 2>/dev/null; then
                    warn "Pacchetto non disponibile: $p (saltato)"
                    failed+=("$p")
                fi
            done
            if (( ${#failed[@]} > 0 )); then
                warn "Pacchetti saltati: ${failed[*]}"
            fi
        fi
    fi
}

step "Verifico e installo le dipendenze di sistema…"

# Strumenti di compilazione di base
ensure_apt_installed \
    build-essential pkg-config libpam0g-dev \
    libxkbcommon-dev libwayland-dev libfontconfig1-dev libfreetype-dev \
    mold git tar gzip curl ca-certificates cmake extra-cmake-modules \
    qmake6 qt6-base-dev qt6-base-private-dev

# Qt6 / KF6 per la compilazione di sentinel-helper-kde e del KCM
ensure_apt_installed \
    qt6-base-dev qt6-declarative-dev qt6-wayland-dev \
    kirigami-addons-dev libkf6qqc2desktopstyle-dev liblayershellqtinterface-dev \
    qt6-qpa-plugins \
    libkf6coreaddons-dev libkf6kcmutils-dev

# Runtime dell'applicazione installata
ensure_apt_installed \
    polkitd \
    qt6-wayland \
    qml6-module-org-kde-layershell qml6-module-org-kde-kirigami \
    qml6-module-org-kde-desktop qml6-module-qtquick-controls qml6-module-qtquick-layouts \
    kf6-breeze-icon-theme qml6-module-org-kde-breeze

# Python tomlkit per sentinel-config (backend KCM)
ensure_apt_installed python3-tomlkit

# Esporto QMAKE per cxx-qt (cerca il binario qmake, su Debian è qmake6)
export QMAKE=qmake6

# Rust toolchain (MSRV 1.85)
if ! command -v cargo >/dev/null 2>&1; then
    step "Installo Rust toolchain…"
    if command -v rustup >/dev/null 2>&1; then
        rustup toolchain install stable
        export PATH="$HOME/.cargo/bin:$PATH"
    else
        sudo apt-get install -y --no-install-recommends rustc cargo || true
        if ! command -v cargo >/dev/null 2>&1; then
            step "Rust apt non disponibile o troppo vecchio, installo rustup…"
            curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --default-toolchain stable
            export PATH="$HOME/.cargo/bin:$PATH"
        fi
    fi
fi

if ! command -v cargo >/dev/null 2>&1; then
    fail "cargo non trovata: installa Rust (MSRV 1.85) prima di procedere."
fi

# Verifica versione cargo: MSRV dichiarata 1.85, ma le dipendenze (zbus, time, zvariant)
# richiedono >= 1.87/1.88. Se troppo vecchio, installo rustup con toolchain stabile.
cargo_ver="$(cargo --version 2>/dev/null | sed -E 's/.*([0-9]+\.[0-9]+\.[0-9]+).*/\1/')"
cargo_major="${cargo_ver%%.*}"
cargo_minor="${cargo_ver#*.}"; cargo_minor="${cargo_minor%%.*}"
cargo_ok=0
if [[ "$cargo_major" -gt 1 ]] || { [[ "$cargo_major" -eq 1 && "$cargo_minor" -ge 88 ]]; }; then
    cargo_ok=1
fi
if [[ $cargo_ok -ne 1 ]]; then
    warn "cargo $cargo_ver troppo vecchio per le dipendenze (serve >= 1.88). Installo rustup stable…"
    if command -v rustup >/dev/null 2>&1; then
        rustup toolchain install stable
        export PATH="$HOME/.cargo/bin:$PATH"
    else
        curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --default-toolchain stable
        export PATH="$HOME/.cargo/bin:$PATH"
    fi
    cargo_ver="$(cargo --version 2>/dev/null | sed -E 's/.*([0-9]+\.[0-9]+\.[0-9]+).*/\1/')"
    cargo_major="${cargo_ver%%.*}"
    cargo_minor="${cargo_ver#*.}"; cargo_minor="${cargo_minor%%.*}"
fi

# Verifica minima MSRV 1.85
cargo_min_ok=0
if [[ "$cargo_major" -gt 1 ]] || { [[ "$cargo_major" -eq 1 && "$cargo_minor" -ge 85 ]]; }; then
    cargo_min_ok=1
fi
if [[ $cargo_min_ok -ne 1 ]]; then
    fail "cargo $cargo_ver troppo vecchia: Sentinel richiede MSRV 1.85."
fi

# --- Versione e arch per il pacchetto .deb ---
VERSION="$(sed -n 's/^version *= *"\([^"]*\)".*/\1/p' Cargo.toml | head -1)"
case "$(uname -m)" in
    x86_64) BUILD_ARCH=amd64 ;;
    aarch64) BUILD_ARCH=arm64 ;;
    *) BUILD_ARCH="$DEB_ARCH" ;;
esac

# --- Modalità: crea solo il pacchetto .deb ---
if [[ "$MODE" == "deb" ]]; then
    step "Modalità: creazione pacchetto .deb"

    # cargo-deb per il pacchettizzamento .deb (opzionale: se non disponibile,
    # si crea comunque il bundle e si forniscono istruzioni manuali).
    if ! command -v cargo-deb >/dev/null 2>&1; then
        step "Tento di installare cargo-deb per il pacchettizzamento .deb…"
        if ! cargo install cargo-deb 2>/dev/null; then
            warn "cargo-deb non installabile (toolchain troppo vecchia o dipendenze mancanti)."
            warn "Si creerà solo il bundle precompilato senza il .deb."
            CARGO_DEB_AVAILABLE=0
        else
            CARGO_DEB_AVAILABLE=1
        fi
    else
        CARGO_DEB_AVAILABLE=1
    fi

    step "Compilo il progetto (cargo build --release)…"
    cargo build --release --locked -p pam-sentinel -p sentinel-polkit-agent -p sentinel-helper-kde -p sentinel-broker

    step "Compilo il KCM (cmake)…"
    rm -rf kcm/kcm-build
    cmake -S kcm -B kcm/kcm-build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr
    cmake --build kcm/kcm-build -j"$(nproc)"

    step "Assemblo il bundle precompilato…"
    ./scripts/release-local.sh --bundle

    if [[ $CARGO_DEB_AVAILABLE -eq 1 ]]; then
        step "Creo il pacchetto .deb…"
        ./scripts/release-local.sh --debrpm
    fi

    echo ""
    echo "============================================================"
    echo " ISTRUZIONI PER L'INSTALLAZIONE DEL PACCHETTO .deb"
    echo "============================================================"
    echo "Il bundle precompilato è stato creato in dist/."
    echo ""
    if [[ $CARGO_DEB_AVAILABLE -eq 1 ]]; then
        echo "Il pacchetto .deb è stato creato in dist/."
        echo ""
        echo "Per installarlo sul sistema di destinazione (Debian 13, $DEB_ARCH):"
        echo "  sudo apt install ./dist/sentinel-kde_${VERSION}-1_${DEB_ARCH}.deb"
    else
        echo "cargo-deb non è disponibile su questo sistema."
        echo "Il bundle precompilato si trova in: dist/sentinel-kde-${VERSION}-${DEB_ARCH}-linux.tar.gz"
        echo ""
        echo "Per creare il .deb su un sistema con toolchain Rust >= 1.88:"
        echo "  cargo install cargo-deb"
        echo "  ./scripts/release-local.sh --debrpm"
        echo ""
        echo "Oppure installare manualmente estraendo il bundle e eseguendo:"
        echo "  SENTINEL_SKIP_BUILD=1 ./packaging-kde/install.sh --no-sudo"
    fi
    echo ""
    echo "Il pacchetto eseguirà automaticamente l'installazione completa:"
    echo "  - wiring PAM (polkit-1) con pam_sentinel.so"
    echo "  - polkit agent (systemd --user service)"
    echo "  - broker di sistema per la finestra di ricordo"
    echo "  - file di configurazione in /etc/security/sentinel.conf"
    echo "  - modulo KCM per Impostazioni di sistema"
    echo ""
    echo "Per disinstallare e riportare il sistema al default del sistema operativo:"
    echo "  sudo apt remove sentinel-kde"
    echo ""
    echo "Lo script di pre-rimozione del .deb ripristina tutti i file"
    echo "originali e rimuove il wiring PAM di Sentinel."
    echo ""
    exit 0
fi

# --- Modalità: installa nel sistema ---
step "Modalità: installazione diretta nel sistema"

printf '%s\n' \
    "ATTENZIONE: verrà modificata l'autenticazione Polkit del sistema." \
    "Sentinel intercetta le richieste di privilegi (polkit) e mostra" \
    "una finestra grafica 'Consenti / Nega' invece della password." \
    "sudo e su NON verranno modificati (modalità polkit-only)." \
    "Leggi LEGGIMI.txt e README.md prima di procedere."
read -r -p "Scrivi CONFERMO per installare: " answer
[[ $answer == CONFERMO ]] || fail "Installazione annullata."

# Compila se necessario
need_build=0
for binary in libpam_sentinel.so sentinel-polkit-agent sentinel-helper-kde sentinel-broker; do
    [[ -f target/release/$binary ]] || need_build=1
done
[[ -f kcm/kcm-build/bin/plasma/kcms/systemsettings/kcm_sentinel.so ]] || need_build=1

if [[ $need_build -eq 1 ]]; then
    step "Compilo il progetto (cargo build --release)…"
    cargo build --release --locked -p pam-sentinel -p sentinel-polkit-agent -p sentinel-helper-kde -p sentinel-broker

    step "Compilo il KCM (cmake)…"
    rm -rf kcm/kcm-build
    cmake -S kcm -B kcm/kcm-build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr
    cmake --build kcm/kcm-build -j"$(nproc)"
fi

# Test
step "Eseguo i test del workspace Rust…"
cargo test --workspace || fail "I test non sono passati. Interrompo l'installazione."

# Installazione tramite lo script di packaging (eseguito come root)
sudo -v
sudo ./packaging-kde/install.sh --no-sudo

systemctl --user is-active --quiet sentinel-polkit-agent.service ||
    fail "Agente non attivo. Esegui ./disinstalla.sh per ripristinare."

printf '%s\n' "Installazione completata. Verifica Accetta, Rifiuta e ripristino seguendo README.md."
