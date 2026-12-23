# Sentinel — UAC-style privilege confirmation for KDE Plasma on Debian

[![CI](https://github.com/tmassarelli87-hash/sentinel-kde-debian/actions/workflows/ci.yml/badge.svg)](https://github.com/tmassarelli87-hash/sentinel-kde-debian/actions/workflows/ci.yml)
[![Latest release](https://img.shields.io/github/v/release/tmassarelli87-hash/sentinel-kde-debian?include_prereleases&sort=semver)](https://github.com/tmassarelli87-hash/sentinel-kde-debian/releases/latest)
[![License: GPL-3.0-or-later](https://img.shields.io/badge/License-GPL--3.0--or--later-blue.svg)](LICENSE)
[![MSRV: 1.85](https://img.shields.io/badge/MSRV-1.85-blue.svg)](rust-toolchain.toml)

> **Sentinel** è una finestra di conferma in stile Windows UAC per l'elevazione dei privilegi su **Debian 13 + Plasma 6 (Wayland)**. Intercetta le richieste di privilegi (polkit/pkexec) e mostra una finestra grafica con "Consenti / Nega" invece di chiedere la password nel terminale.

Sentinel si inserisce nel percorso di autenticazione PAM e polkit: quando un'azione richiede privilegi elevati, appare una schermata di autorizzazione a tutto schermo (backdrop oscurante, focus esclusivo) dove puoi approvare o rifiutare. Nessuna password digitata a tastiera per le azioni GUI — solo un clic consapevole.

---

## 🎯 Cosa fa Sentinel

| Scenario | Senza Sentinel | Con Sentinel |
|----------|---------------|--------------|
| `pkexec` / azione polkit | Password nel terminale | Finestra grafica "Consenti / Nega" |
| `sudo` / `su` nel terminale | Password (classico) | Password (classico — Sentinel non tocca il terminale) |
| Login / sddm | Password | Password (non coperto) |

**Punto chiave:** Sentinel intercetta solo la via **polkit** (e opzionalmente sudo se lo scegli tu). Il terminale mantiene il suo comportamento classico: `sudo apt update` chiede la password come sempre, non appare mai Sentinel lì.

---

## 📦 Installazione

Sentinel si installa tramite lo script `install.sh` nella cartella `packaging-kde/`. Lo script è **transazionale**: ogni modifica viene registrata e, in caso di errore, esegue automaticamente il rollback allo stato precedente.

### Prerequisiti (Debian 13)

Prima di compilare, installa le dipendenze di compilazione per Qt6 e KDE Frameworks 6:

```bash
sudo apt update
sudo apt install -y \
    build-essential cargo rustc \
    cmake extra-cmake-modules \
    libqt6core6 libqt6qml6 libqt6quick6 \
    qtbase6-dev qtdeclarative6-dev \
    libkf6coreaddons-dev libkf6kcmutils-dev \
    libkf6kirigami2-dev qt6-qmake \
    python3-tomlkit libpam0g-dev \
    libpolkit-agent-1-dev libpolkit-gobject-1-dev \
    dbus dbus-x11
```

Nota: `python3-tomlkit` è obbligatorio — senza di esso `sentinel-config` (il backend di configurazione usato dal KCM) non parte.

### Installazione da sorgente

```bash
# 1. Clona il repository
git clone https://github.com/tmassarelli87-hash/sentinel-kde-debian.git
cd sentinel-kde-debian

# 2. Installa le dipendenze di sistema (vedi sopra)

# 3. Avvia l'installazione come root (pkexec consiglia l'elevazione via polkit)
pkexec ./packaging-kde/install.sh

# 4. Al termine, esci e rientra nella sessione Plasma
#    (o riavvia) perché l'agente polkit di Sentinel si attivi.
```

L'installer compila il backend Rust (`cargo build --release`), compila il modulo KCM (cmake), installa file, wiring PAM, regole polkit e il modulo in **Impostazioni di sistema → Sicurezza e privacy → Sentinel**.

### Disinstallazione

```bash
pkexec ./packaging-kde/disinstalla.sh
```

Ripristina tutti i file originali (backup `.pre-sentinel.bak`) e rimuove il modulo PAM.

---

## 🖥️ Dove si trovano le impostazioni

Dopo l'installazione, le impostazioni di Sentinel non compaiono come applicazione autonoma nel menu K, bensì all'interno di **Impostazioni di sistema**:

1. Apri **Impostazioni di sistema** (`systemsettings`).
2. Vai in **Sicurezza e privacy**.
3. Cerca la voce **Sentinel** (icona di sicurezza).

Da qui puoi configurare:
* **Abilitato** — attiva/disattiva la conferma grafica.
* **Tema della finestra** — Sistema / Chiaro / Scuro.
* **Larghezza finestra**, **oscuramento sfondo**, **pulsanti in posizione casuale**, **barra di avanzamento**, **dettagli processo**.
* **Testi della finestra** (titolo, messaggio, testo secondario con placeholder `%u`, `%s`, `%p`).
* **Notifiche** su rifiuto e scadenza.
* **Suono** di avviso.
* **Ricorda le scelte** e finestra di ricordo.

Nella parte alta della schermata vedi un'**anteprima live** della finestra di autorizzazione: cambia tema, larghezza e oscuramento e vedi subito come apparirà il dialog quando compare davvero.

---

## 🎨 Design dell'alert (personalizzazione)

L'aspetto della finestra di conferma si controlla da `/etc/security/sentinel.conf` nella sezione `[appearance]`, oppure comodamente dal KCM:

| Chiave | Valori | Default | Effetto |
|--------|--------|---------|---------|
| `theme` | `system`, `light`, `dark` | `system` | Colori della finestra: segue il tema Plasma o li forza chiari/scuri. |
| `dialog_width` | 18–60 (grid unit) | `26` | Larghezza della card di conferma. |
| `backdrop_opacity` | 0–90 (%) | `55` | Oscuramento dello sfondo dietro la finestra. |
| `show_progress` | `true`/`false` | `true` | Barra di avanzamento + conto alla rovescia. |
| `details_expanded` | `true`/`false` | `false` | Dettagli del processo già espansi. |
| `title`, `message`, `secondary` | testo libero | vedi config | Testi mostrati nella finestra. |

Esempio `[appearance]`:

```toml
[appearance]
theme = "dark"
dialog_width = 22
backdrop_opacity = 70
show_progress = true
title = "Autorizzazione richiesta"
message = 'L\'applicazione "%p" richiede privilegi elevati.'
```

---

## 📦 Pacchetto `.deb` e release

Le release di GitHub includono:

* **Bundle tarball** precompilato: `sentinel-kde-<ver>-<arch>-linux.tar.gz`
* **Pacchetto `.deb`** (Debian/Ubuntu): `sentinel-kde_<ver>_<arch>.deb`

Scarica l'asset `.deb` dalla [pagina delle release](https://github.com/tmassarelli87-hash/sentinel-kde-debian/releases) e installalo con:

```bash
sudo apt install ./sentinel-kde_<ver>_amd64.deb
```

Per costruire il `.deb` localmente usa `packaging-kde/packaging/deb/` oppure lo script di release `scripts/release-local.sh`.

---

## ⚠️ Avvertenze di sicurezza

Sentinel si inserisce nel **percorso PAM di autenticazione**. Una configurazione errata può bloccare l'accesso a `sudo`, polkit o il login.

Prima di installare:

1. Apri un **secondo terminale root** (`pkexec bash` o `sudo -i`) e tienilo aperto finché non hai verificato che `sudo` funzioni ancora.
2. Testa con `pkexec true` dopo l'installazione: deve apparire la finestra grafica di Sentinel.
3. Verifica che `sudo apt update` nel terminale continui a chiedere la password normalmente.

Sentinel è fornito **così com'è**, senza garanzia di alcun tipo. Vedi [LICENSE](LICENSE) (GPL-3.0 sezioni 15 e 16).

---

## 🏗️ Architettura

```
pam_sentinel.so        → modulo PAM intercetta auth (polkit-1, opzionalmente sudo)
sentinel-polkit-agent  → agente polkit D-Bus (org.sentinel.Agent)
sentinel-helper-kde    → finestra grafica Kirigami/Qt6 (layer-shell overlay)
sentinel-broker        → demone per la "finestra di ricordo" delle scelte
sentinel-config        → backend Python TOML per leggere/scrivere la config
kcm_sentinel           → modulo KCM per Impostazioni di sistema
```

Il flusso: azione polkit → `pam_sentinel.so` → polkit agent → `sentinel-helper-kde` mostra il dialog → utente clicca Consenti/Nega → risultato via D-Bus → PAM permette o nega.

---

## 🧪 Test

Il progetto include test del workspace Rust. Per eseguirli:

```bash
cargo test --workspace
```

I test del dialog KDE richiedono una sessione Wayland attiva e vengono esclusi automaticamente in assenza di display.

---

## 🤝 Contribuire

Le pull request sono benvenute. Per modifiche importanti, apri prima una issue per discutere l'approccio.

Vedi [CONTRIBUTING.md](CONTRIBUTING.md) e il [CHANGELOG](CHANGELOG.md).

---

## 📄 Licenza

**GPL-3.0-or-later.** Vedi [LICENSE](LICENSE).
