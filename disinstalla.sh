#!/bin/bash
set -euo pipefail
cd -- "$(dirname -- "$0")"

fail() { printf 'Errore: %s\n' "$*" >&2; exit 1; }
step() { printf '==> %s\n' "$*"; }

[[ $EUID -ne 0 ]] || fail "Avvia lo script come utente grafico, senza sudo."
[[ -t 0 ]] || fail "Esegui lo script da un terminale interattivo."
if ! id -nG | tr ' ' '\n' | grep -Fxq sudo; then
    fail "L'utente '$USER' non appartiene al gruppo sudo.

Procedi così:
  1. Da root: usermod -aG sudo $USER
  2. Esegui logout e login (o newgrp sudo)
  3. Rilancia: ./disinstalla.sh"
fi

if [[ -z "${SENTINEL_SKIP_ENV_CHECKS:-}" ]]; then
    systemctl --user is-active --quiet graphical-session.target ||
        fail "La sessione grafica systemd non è attiva."
else
    step "SENTINEL_SKIP_ENV_CHECKS attivo: salto controlli ambientali (test)."
fi

state=/var/lib/sentinel/install.state
PACKAGE_PKG="sentinel-kde"

echo "============================================================"
echo "           Disinstallazione di Sentinel-KDE"
echo "============================================================"
echo ""
echo "Questo ripristinerà il sistema allo stato default del SO."
echo ""

# --- Rilevamento modalità di installazione ---
MODE=""
if dpkg -s "$PACKAGE_PKG" >/dev/null 2>&1; then
    MODE="deb"
    step "Rilevata installazione tramite pacchetto .deb ($PACKAGE_PKG)."
elif [[ -f "$state" ]]; then
    MODE="direct"
    step "Rilevata installazione diretta (stato in /var/lib/sentinel/install.state)."
else
    # Nessuno stato noto: verifica residui comunque
    step "Nessuna installazione Sentinel rilevata tramite stato o pacchetto."
    step "Verifico residui…"
fi

# --- Disinstalla pacchetto .deb se presente ---
if [[ "$MODE" == "deb" ]]; then
    step "Rimuovo il pacchetto .deb $PACKAGE_PKG…"
    sudo -A apt-get remove -y --purge "$PACKAGE_PKG" || fail "Impossibile rimuovere il pacchetto .deb."
    echo ""
    echo "Il pacchetto .deb ha eseguito il ripristino automatico dei file originali"
    echo "e del wiring PAM tramite i suoi script pre/post-rimozione."
    echo ""
fi

# --- Disinstalla installazione diretta tramite packaging-kde/uninstall.sh ---
if [[ "$MODE" == "direct" ]]; then
    if [[ -f packaging-kde/uninstall.sh ]]; then
        step "Eseguo il ripristino tramite packaging-kde/uninstall.sh…"
        sudo -A apt-get update -qq >/dev/null 2>&1 || true
        sudo -A apt-get install -y --no-install-recommends runuser >/dev/null 2>&1 || true
        sudo -v
        sudo ./packaging-kde/uninstall.sh -y || fail "Il ripristino tramite uninstall.sh ha fallito."
    else
        fail "Nessuno stato di installazione Sentinel trovato. Non c'è nulla da disinstallare."
    fi
fi

# --- Pulizia residui (best-effort, idempotente) ---
step "Verifico e rimuovo eventuali residui di Sentinel…"
sudo -v

sudo -A rm -f -- \
    /usr/lib64/security/pam_sentinel.so \
    /usr/lib/security/pam_sentinel.so \
    /usr/lib/sentinel-helper-kde \
    /usr/lib/$(uname -m)-linux-gnu/sentinel-helper-kde \
    /usr/lib/$(uname -m)-linux-gnu/sentinel-config \
    /usr/lib/$(uname -m)-linux-gnu/qt6/plugins/plasma/kcms/systemsettings/kcm_sentinel.so \
    /usr/share/applications/kcm_sentinel.desktop \
    /usr/lib/sentinel-polkit-agent \
    /usr/lib/sentinel-broker \
    /usr/lib/systemd/user/sentinel-polkit-agent.service \
    /etc/systemd/system/sentinel-broker.service \
    /etc/security/sentinel.conf \
    /etc/sudoers.d/sentinel-timestamp \
    /etc/polkit-1/rules.d/49-sentinel-admin.rules \
    /usr/share/dbus-1/system.d/org.sentinel.Agent.conf \
    /usr/lib/tmpfiles.d/sentinel.conf \
    /etc/systemd/system/polkit.service.d/sentinel.conf \
    /etc/systemd/system/polkit-agent-helper@.service.d/sentinel.conf \
    /usr/share/man/man1/sentinel-polkit-agent.1 \
    /usr/share/man/man5/sentinel.conf.5 \
    /usr/share/man/man8/pam_sentinel.8 \
    /usr/share/bash-completion/completions/sentinel-polkit-agent \
    /usr/share/fish/vendor_completions.d/sentinel-polkit-agent.fish \
    /usr/share/zsh/site-functions/_sentinel-polkit-agent \
    2>/dev/null || true

# Rimuovi wiring PAM se presente
if grep -q 'pam_sentinel\.so' /etc/pam.d/polkit-1 2>/dev/null; then
    step "Rimuovo pam_sentinel.so da /etc/pam.d/polkit-1…"
    if [[ -f /etc/pam.d/polkit-1.pre-sentinel.bak ]]; then
        sudo -A mv -f -- /etc/pam.d/polkit-1.pre-sentinel.bak /etc/pam.d/polkit-1
    else
        sudo -A sed -i '/pam_sentinel\.so/d' /etc/pam.d/polkit-1
    fi
fi

# Ripristina plasma-polkit-agent per l'utente corrente
step "Ripristino l'agente polkit di KDE per la sessione corrente…"
runuser -u "$USER" -- env \
    XDG_RUNTIME_DIR="/run/user/$(id -u)" \
    DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$(id -u)/bus" \
    systemctl --user unmask plasma-polkit-agent.service 2>/dev/null || true
runuser -u "$USER" -- env \
    XDG_RUNTIME_DIR="/run/user/$(id -u)" \
    DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$(id -u)/bus" \
    systemctl --user start plasma-polkit-agent.service 2>/dev/null || true

sudo -A systemctl daemon-reload 2>/dev/null || true
sudo -A systemctl reload dbus.service 2>/dev/null || sudo -A systemctl reload dbus-broker.service 2>/dev/null || true
sudo -A systemctl try-restart polkit.service 2>/dev/null || true
sudo -A rm -rf -- /run/sentinel 2>/dev/null || true
sudo -A rm -rf -- /var/lib/sentinel 2>/dev/null || true

echo ""
echo "============================================================"
echo "           Disinstallazione completata"
echo "============================================================"
echo ""
echo "Il sistema è stato riportato allo stato default del sistema operativo."
echo ""
if [[ "$MODE" == "deb" ]]; then
    echo "Nota: il pacchetto .deb ha già ripristinato automaticamente i file originali"
    echo "e rimosso il wiring PAM durante la rimozione del pacchetto."
else
    echo "Nota: esci e rientra nella sessione Plasma (o riavvia) perché"
    echo "l'agente polkit di KDE torni attivo correttamente."
fi
echo ""
