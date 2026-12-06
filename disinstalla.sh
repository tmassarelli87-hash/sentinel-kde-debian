#!/bin/bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
[[ $EUID -ne 0 ]] || { echo "Avvia lo script senza sudo." >&2; exit 1; }
sudo ./packaging-kde/uninstall.sh -y
if ! systemctl --user is-active --quiet plasma-polkit-agent.service; then
    echo "Attenzione: agente KDE non attivo. Consulta LEGGIMI.txt." >&2
    exit 1
fi
echo "Agente KDE ripristinato."
