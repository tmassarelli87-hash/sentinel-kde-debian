#!/bin/bash
set -euo pipefail

cd -- "$(dirname -- "$0")"

fail() { printf 'Errore: %s\n' "$*" >&2; exit 1; }
step() { printf '==> %s\n' "$*"; }

[[ $EUID -ne 0 ]] || fail "Avvia lo script come utente grafico, senza sudo."
[[ -t 0 ]] || fail "Esegui lo script da un terminale interattivo."
case $(dpkg --print-architecture) in
    amd64) pam_triplet=x86_64-linux-gnu ;;
    arm64) pam_triplet=aarch64-linux-gnu ;;
    *) fail "Architettura non supportata: sono previste amd64 e arm64." ;;
esac
source /etc/os-release
[[ ${ID:-} == debian && ${VERSION_ID:-} == 13 ]] || fail "Richiede Debian 13."
[[ ${XDG_SESSION_TYPE:-} == wayland && ${XDG_CURRENT_DESKTOP:-} == *KDE* ]] ||
    fail "Avvia lo script da una sessione KDE Wayland."
[[ -n ${XDG_SESSION_ID:-} ]] || fail "Sessione grafica non identificata."
[[ $(loginctl show-session "$XDG_SESSION_ID" -p Active --value) == yes ]] ||
    fail "La sessione grafica non è attiva."
id -nG | tr ' ' '\n' | grep -Fxq sudo ||
    fail "L'utente deve già appartenere al gruppo sudo."
systemctl --user is-active --quiet graphical-session.target ||
    fail "La sessione grafica systemd non è attiva."

# -------------- dipendenze di sistema (sistema vergine) --------------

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
        sudo -A apt-get update -qq
        sudo -A apt-get install -y --no-install-recommends "${missing[@]}"
    fi
}

step "Verifico e installo le dipendenze di sistema…"

# Strumenti di compilazione (build-essential copre gcc, g++, make, dpkg-dev)
ensure_apt_installed \
    build-essential pkg-config libpam0g-dev \
    libxkbcommon-dev libwayland-dev libfontconfig1-dev libfreetype6-dev \
    mold git tar gzip curl ca-certificates

# Qt6 / KF6 per la compilazione di sentinel-helper-kde (cxx-qt)
ensure_apt_installed \
    qt6-base-dev qt6-declarative-dev qt6-wayland-dev \
    kirigami-addons-dev libkf6qqc2desktopstyle-dev liblayershellqtinterface-dev \
    qt6-qpa-plugins

# Runtime dell'app installata (QML moduli usati da DialogCard + KCM)
ensure_apt_installed \
    polkitd \
    qt6-wayland \
    qml6-module-org-kde-layershell qml6-module-org-kde-kirigami \
    qml6-module-org-kde-desktop qml6-module-qtquick-controls qml6-module-qtquick-layouts \
    kf6-breeze-icon-theme qml6-module-org-kde-breeze

# Rust toolchain (MSRV 1.85; apt su Debian 13 potrebbe essere troppo vecchio)
if ! command -v cargo >/dev/null 2>&1; then
    step "Installo Rust toolchain…"
    if command -v rustup >/dev/null 2>&1; then
        rustup toolchain install stable
        export PATH="$HOME/.cargo/bin:$PATH"
    else
        sudo -A apt-get install -y --no-install-recommends rustc cargo || true
        if ! command -v cargo >/dev/null 2>&1; then
            step "Rust apt non disponibile o troppo vecchio, installo rustup…"
            curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --default-toolchain stable
            export PATH="$HOME/.cargo/bin:$PATH"
        fi
    fi
fi

# Verifica che cargo sia effettivamente disponibile (MSRV >= 1.85)
if ! command -v cargo >/dev/null 2>&1; then
    fail "cargo non trovata: installa Rust (MSRV 1.85) prima di procedere."
fi
cargo_min_ver_ok=0
if cargo_ver="$(cargo --version 2>/dev/null | sed -E 's/.*([0-9]+\.[0-9]+\.[0-9]+).*/\1/')"; then
    cargo_major="${cargo_ver%%.*}"
    cargo_minor="${cargo_ver#*.}"; cargo_minor="${cargo_minor%%.*}"
    if [[ "$cargo_major" -gt 1 ]] || { [[ "$cargo_major" -eq 1 && "$cargo_minor" -ge 85 ]]; }; then
        cargo_min_ver_ok=1
    fi
fi
if [[ $cargo_min_ver_ok -ne 1 ]]; then
    fail "cargo versione $cargo_ver troppo vecchia: Sentinel richiede MSRV 1.85."
fi

for binary in libpam_sentinel.so sentinel-polkit-agent sentinel-helper-kde sentinel-broker; do
    [[ -f target/release/$binary ]] || fail "File mancante: $binary."
    if ! ldd "target/release/$binary" >/dev/null; then
        fail "Librerie incompatibili o mancanti per $binary."
    fi
done

printf '%s\n' \
    "ATTENZIONE: verrà modificata l'autenticazione Polkit del sistema." \
    "Senza password un programma del tuo utente può aggirare la conferma." \
    "Su un sistema condiviso informa gli altri utenti e conserva accesso root di recupero." \
    "sudo e su non verranno modificati. Leggi LEGGIMI.txt prima di procedere."
read -r -p "Scrivi CONFERMO per installare: " answer
[[ $answer == CONFERMO ]] || fail "Installazione annullata."

sudo -v
for path in /var/lib/sentinel/install.state /etc/security/sentinel.conf \
    /etc/pam.d/polkit-1.pre-sentinel.bak /etc/polkit-1/rules.d/49-sentinel-admin.rules \
    /usr/lib/sentinel-polkit-agent /usr/lib/sentinel-helper-kde /usr/lib/sentinel-broker \
    "/usr/lib/$pam_triplet/security/pam_sentinel.so" \
    /usr/lib/security/pam_sentinel.so /usr/lib64/security/pam_sentinel.so \
    /lib/security/pam_sentinel.so /lib64/security/pam_sentinel.so \
    /usr/lib/systemd/user/sentinel-polkit-agent.service \
    /usr/share/dbus-1/system.d/org.sentinel.Agent.conf \
    /etc/systemd/system/sentinel-broker.service; do
    if sudo test -e "$path" || sudo test -L "$path"; then
        fail "Installazione o file preesistente: $path. Non verrà sovrascritto."
    fi
done

sudo ./packaging-kde/install.sh --no-sudo
systemctl --user is-active --quiet sentinel-polkit-agent.service ||
    fail "Agente non attivo. Esegui ./disinstalla.sh per ripristinare."
printf '%s\n' "Installazione completata. Verifica Accetta, Rifiuta e ripristino seguendo LEGGIMI.txt."
