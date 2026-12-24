// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.plasma.plasma5support as P5Support

// AbstractKCM non scorre: lo scroll è solo nella ScrollView delle impostazioni.
KCM.AbstractKCM {
    id: root

    implicitWidth: Kirigami.Units.gridUnit * 40
    implicitHeight: Kirigami.Units.gridUnit * 36

    readonly property string selectedTheme: kcm.values.theme ?? "system"
    readonly property bool sentinelOn: kcm.values.enabled ?? true
    readonly property color dialogBackground: selectedTheme === "light" ? "#eff0f1"
        : selectedTheme === "dark" ? "#2a2e32" : Kirigami.Theme.backgroundColor
    readonly property color dialogForeground: selectedTheme === "light" ? "#232629"
        : selectedTheme === "dark" ? "#fcfcfc" : Kirigami.Theme.textColor

    property url wallpaperSource: ""

    function shellQuote(s) {
        return "'" + s.replace(/'/g, "'\\''") + "'"
    }

    function toFileUrl(path) {
        return "file://" + encodeURI(path).replace(/#/g, "%23").replace(/\?/g, "%3F")
    }

    // Legge lo sfondo del primo schermo direttamente da plasmashell.
    P5Support.DataSource {
        id: shell
        engine: "executable"

        readonly property string query: "gdbus call --session --dest org.kde.plasmashell"
            + " --object-path /PlasmaShell --method org.kde.PlasmaShell.wallpaper 0"

        onNewData: (command, data) => {
            disconnectSource(command)
            if (data["exit code"] !== 0)
                return
            const out = data.stdout.trim()

            if (command !== query) { // risultato della ricerca in un pacchetto sfondo
                if (out)
                    root.wallpaperSource = root.toFileUrl(out)
                return
            }

            const match = out.match(/'Image': <(['"])(.*?)\1>/)
            if (!match)
                return
            let path = match[2].replace(/^file:\/\//, "")
            try { path = decodeURIComponent(path) } catch (e) {}

            if (/\.(png|jpe?g|webp|svg|avif|jxl)$/i.test(path)) {
                root.wallpaperSource = root.toFileUrl(path)
            } else { // cartella tipo /usr/share/wallpapers/Next
                connectSource("find " + root.shellQuote(path + "/contents/images")
                    + " \\( -type f -o -type l \\) | sort -V | tail -n 1")
            }
        }

        Component.onCompleted: connectSource(query)
    }

    footer: Controls.ToolBar {
        position: Controls.ToolBar.Footer
        contentItem: RowLayout {
            spacing: Kirigami.Units.smallSpacing
            Item { Layout.fillWidth: true }
            Controls.Button {
                text: qsTr("Ricarica")
                icon.name: "view-refresh"
                enabled: !kcm.busy
                onClicked: kcm.reload()
            }
            Controls.Button {
                text: qsTr("Salva")
                icon.name: "document-save"
                enabled: !kcm.busy
                onClicked: kcm.applySettings()
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Kirigami.Units.largeSpacing

        // ====== ANTEPRIMA ======
        Rectangle {
            id: stage
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(Kirigami.Units.gridUnit * 18, root.height * 0.45)
            color: Kirigami.Theme.alternateBackgroundColor // se lo sfondo non è disponibile
            clip: true

            Image {
                anchors.fill: parent
                source: root.wallpaperSource
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 1600
            }

            // Oscuramento impostato dallo slider (0 = sfondo originale)
            Rectangle {
                anchors.fill: parent
                color: "black"
                opacity: (kcm.values.backdrop_opacity ?? 55) / 100
                Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration } }
            }

            Rectangle {
                id: card
                anchors.centerIn: parent
                width: Math.min(parent.width - Kirigami.Units.gridUnit * 2,
                                (kcm.values.dialog_width ?? 26) * Kirigami.Units.gridUnit)
                implicitHeight: cardContent.implicitHeight + Kirigami.Units.largeSpacing * 4
                height: implicitHeight
                // Rimpicciolisce il dialogo se non entra nell'anteprima
                scale: Math.min(1, (stage.height - Kirigami.Units.gridUnit) / implicitHeight)
                radius: Kirigami.Units.cornerRadius
                color: root.dialogBackground
                opacity: root.sentinelOn ? 1 : 0.5

                Behavior on width { NumberAnimation { duration: Kirigami.Units.longDuration; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: Kirigami.Units.longDuration } }
                Behavior on opacity { NumberAnimation { duration: Kirigami.Units.longDuration } }

                ColumnLayout {
                    id: cardContent
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Kirigami.Units.largeSpacing * 2
                    spacing: Kirigami.Units.largeSpacing

                    RowLayout {
                        spacing: Kirigami.Units.largeSpacing

                        Kirigami.Icon {
                            source: "dialog-password"
                            fallback: "system-lock-screen"
                            Layout.preferredWidth: Kirigami.Units.iconSizes.large
                            Layout.preferredHeight: Kirigami.Units.iconSizes.large
                        }
                        Kirigami.Heading {
                            Layout.fillWidth: true
                            level: 2
                            text: root.sentinelOn
                                ? (kcm.values.title || qsTr("Autorizzazione richiesta"))
                                : qsTr("Sentinel è disattivato")
                            textFormat: Text.PlainText
                            color: root.dialogForeground
                            wrapMode: Text.Wrap
                        }
                    }

                    Controls.Label {
                        Layout.fillWidth: true
                        text: kcm.values.message || qsTr("L'applicazione sta richiedendo privilegi elevati.")
                        textFormat: Text.PlainText
                        color: root.dialogForeground
                        wrapMode: Text.Wrap
                    }

                    Controls.Label {
                        Layout.fillWidth: true
                        visible: text.length > 0
                        text: kcm.values.secondary ?? ""
                        textFormat: Text.PlainText
                        color: root.dialogForeground
                        opacity: 0.7
                        wrapMode: Text.Wrap
                    }

                    Controls.Label {
                        Layout.fillWidth: true
                        visible: kcm.values.details_expanded ?? false
                        text: qsTr("Programma: /usr/bin/esempio\nServizio: sudo")
                        color: root.dialogForeground
                        opacity: 0.7
                        font.family: "monospace"
                        wrapMode: Text.Wrap
                    }

                    Controls.ProgressBar {
                        Layout.fillWidth: true
                        visible: (kcm.values.show_progress ?? true) && (kcm.values.timeout ?? 30) > 0
                        value: 0.65
                    }

                    RowLayout {
                        spacing: Kirigami.Units.smallSpacing
                        Item { Layout.fillWidth: true }
                        Controls.Button {
                            text: qsTr("Nega")
                            icon.name: "dialog-cancel"
                            focusPolicy: Qt.NoFocus
                        }
                        Controls.Button {
                            text: qsTr("Consenti")
                            icon.name: "dialog-ok"
                            focusPolicy: Qt.NoFocus
                        }
                    }
                }
            }
        }

        // ====== IMPOSTAZIONI (unica parte che scorre) ======
        Controls.ScrollView {
            id: settingsScroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: availableWidth
            clip: true

            Kirigami.FormLayout {
                width: settingsScroll.availableWidth

                Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: qsTr("Generale") }

                Controls.CheckBox {
                    Kirigami.FormData.label: qsTr("Stato:")
                    text: qsTr("Abilita Sentinel")
                    checked: root.sentinelOn
                    onToggled: kcm.setValue("enabled", checked)
                    enabled: !kcm.busy
                }
                Controls.SpinBox {
                    Kirigami.FormData.label: qsTr("Rifiuta dopo (s, 0 = mai):")
                    from: 0; to: 900
                    value: kcm.values.timeout ?? 30
                    onValueModified: kcm.setValue("timeout", value)
                    enabled: !kcm.busy
                }
                Controls.SpinBox {
                    Kirigami.FormData.label: qsTr("Attesa prima di confermare (ms):")
                    from: 0; to: 5000; stepSize: 100
                    value: kcm.values.min_display_time_ms ?? 500
                    onValueModified: kcm.setValue("min_display_time_ms", value)
                    enabled: !kcm.busy
                }
                Controls.CheckBox {
                    Kirigami.FormData.label: qsTr("Memorizzazione:")
                    text: qsTr("Offri di ricordare la scelta")
                    checked: kcm.values.remember_enabled ?? false
                    onToggled: kcm.setValue("remember_enabled", checked)
                    enabled: !kcm.busy
                }
                Controls.SpinBox {
                    Kirigami.FormData.label: qsTr("Ricorda per (s):")
                    from: 0; to: 900; stepSize: 30
                    value: kcm.values.remember_seconds ?? 0
                    onValueModified: kcm.setValue("remember_seconds", value)
                    enabled: !kcm.busy && (kcm.values.remember_enabled ?? false)
                }

                Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: qsTr("Aspetto") }

                Controls.ComboBox {
                    Kirigami.FormData.label: qsTr("Tema:")
                    textRole: "text"
                    model: [
                        { text: qsTr("Sistema"), value: "system" },
                        { text: qsTr("Chiaro"), value: "light" },
                        { text: qsTr("Scuro"), value: "dark" }
                    ]
                    currentIndex: root.selectedTheme === "light" ? 1 : root.selectedTheme === "dark" ? 2 : 0
                    onActivated: index => kcm.setValue("theme", model[index].value)
                    enabled: !kcm.busy
                }
                Controls.SpinBox {
                    Kirigami.FormData.label: qsTr("Larghezza finestra:")
                    from: 18; to: 60
                    value: kcm.values.dialog_width ?? 26
                    onValueModified: kcm.setValue("dialog_width", value)
                    enabled: !kcm.busy
                }
                Controls.Slider {
                    Kirigami.FormData.label: qsTr("Oscuramento sfondo:")
                    from: 0; to: 90; stepSize: 5
                    value: kcm.values.backdrop_opacity ?? 55
                    onMoved: kcm.setValue("backdrop_opacity", Math.round(value))
                    enabled: !kcm.busy
                }
                Controls.CheckBox {
                    Kirigami.FormData.label: qsTr("Pulsanti:")
                    text: qsTr("Posizione casuale")
                    checked: kcm.values.randomize ?? true
                    onToggled: kcm.setValue("randomize", checked)
                    enabled: !kcm.busy
                }
                Controls.CheckBox {
                    Kirigami.FormData.label: qsTr("Avanzamento:")
                    text: qsTr("Mostra la barra")
                    checked: kcm.values.show_progress ?? true
                    onToggled: kcm.setValue("show_progress", checked)
                    enabled: !kcm.busy
                }
                Controls.CheckBox {
                    Kirigami.FormData.label: qsTr("Dettagli:")
                    text: qsTr("Espandi automaticamente")
                    checked: kcm.values.details_expanded ?? false
                    onToggled: kcm.setValue("details_expanded", checked)
                    enabled: !kcm.busy
                }

                Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: qsTr("Testi della finestra") }

                Controls.TextField {
                    Kirigami.FormData.label: qsTr("Titolo:")
                    text: kcm.values.title ?? ""
                    maximumLength: 256
                    placeholderText: qsTr("Autorizzazione richiesta")
                    onTextEdited: kcm.setValue("title", text)
                    enabled: !kcm.busy
                }
                Controls.TextField {
                    Kirigami.FormData.label: qsTr("Messaggio:")
                    text: kcm.values.message ?? ""
                    maximumLength: 512
                    onTextEdited: kcm.setValue("message", text)
                    enabled: !kcm.busy
                }
                Controls.TextField {
                    Kirigami.FormData.label: qsTr("Testo secondario:")
                    text: kcm.values.secondary ?? ""
                    maximumLength: 256
                    onTextEdited: kcm.setValue("secondary", text)
                    enabled: !kcm.busy
                }
                Controls.Label {
                    text: qsTr("%u = utente, %s = servizio, %p = programma")
                    textFormat: Text.PlainText
                    opacity: 0.7
                }

                Item { Kirigami.FormData.isSection: true; Kirigami.FormData.label: qsTr("Notifiche e suono") }

                Controls.CheckBox {
                    Kirigami.FormData.label: qsTr("Notifica:")
                    text: qsTr("Quando una richiesta viene rifiutata")
                    checked: kcm.values.on_deny ?? false
                    onToggled: kcm.setValue("on_deny", checked)
                    enabled: !kcm.busy
                }
                Controls.CheckBox {
                    text: qsTr("Quando una richiesta scade")
                    checked: kcm.values.on_timeout ?? false
                    onToggled: kcm.setValue("on_timeout", checked)
                    enabled: !kcm.busy
                }
                Controls.TextField {
                    Kirigami.FormData.label: qsTr("Suono (vuoto = muto):")
                    text: kcm.values.sound_name ?? ""
                    maximumLength: 80
                    placeholderText: qsTr("Es. device-removed")
                    onTextEdited: kcm.setValue("sound_name", text)
                    enabled: !kcm.busy
                }
            }
        }
    }
}
