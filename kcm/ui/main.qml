// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    implicitWidth: Kirigami.Units.gridUnit * 70
    implicitHeight: Kirigami.Units.gridUnit * 70

    // Live preview state mirrored from the form values so the preview
    // card below reacts immediately as the user edits settings.
    property string previewTheme: kcm.values.theme ?? "system"
    property int previewDialogWidth: kcm.values.dialog_width ?? 26
    property real previewBackdrop: (kcm.values.backdrop_opacity ?? 55) / 100.0
    property bool previewRandomize: kcm.values.randomize ?? true
    property bool previewShowProgress: kcm.values.show_progress ?? true
    property bool previewDetails: kcm.values.details_expanded ?? false
    property bool previewEnabled: kcm.values.enabled ?? true

    // Colore di accento coerente col tema Plasma corrente.
    property color accentColor: Kirigami.Theme.accentColor !== undefined
        ? Kirigami.Theme.accentColor : "#3790ff"
    property color textColor: Kirigami.Theme.textColor !== undefined
        ? Kirigami.Theme.textColor : "#e0e0e0"
    property color negativeColor: Kirigami.Theme.negativeTextColor !== undefined
        ? Kirigami.Theme.negativeTextColor : "#c00000"

    Kirigami.ScrollablePage {
        id: page
        width: parent.width

        Kirigami.FormLayout {
            Layout.fillWidth: true

            // ------------------------------------------------------------------
            // Status banner.
            // ------------------------------------------------------------------
            Kirigami.InlineMessage {
                Layout.fillWidth: true
                visible: kcm.status.length > 0
                type: kcm.status.toLowerCase().indexOf("errore") !== -1
                    ? Kirigami.MessageType.Error
                    : kcm.status.toLowerCase().indexOf("salvate") !== -1
                        ? Kirigami.MessageType.Positive
                        : Kirigami.MessageType.Warning
                text: kcm.status
            }

            // Avviso di sicurezza: conferma senza password.
            Kirigami.InlineMessage {
                Layout.fillWidth: true
                type: Kirigami.MessageType.Warning
                text: qsTr("La conferma senza password non protegge da programmi eseguiti con il tuo utente.")
            }

            // ------------------------------------------------------------------
            // Anteprima live della finestra di autorizzazione.
            // ------------------------------------------------------------------
            Kirigami.Heading {
                text: qsTr("Anteprima della finestra di conferma")
                Layout.fillWidth: true
            }

            Kirigami.AbstractCard {
                Layout.fillWidth: true
                contentItem: ColumnLayout {
                    spacing: 0
                    Layout.alignment: Qt.AlignHCenter

                    // Anteprima del backdrop oscurante.
                    Rectangle {
                        width: page.width - Kirigami.Units.gridUnit * 4
                        height: Kirigami.Units.gridUnit * 18
                        color: Qt.rgba(0, 0, 0, previewBackdrop * 0.6)
                        opacity: previewEnabled ? 1 : 0.35
                        border.color: Qt.rgba(0, 0, 0, 0.15)
                        border.width: 1

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: Kirigami.Units.smallSpacing

                            Kirigami.Icon {
                                source: "dialog-password"
                                Layout.preferredWidth: Kirigami.Units.iconSizes.large
                                Layout.preferredHeight: Kirigami.Units.iconSizes.large
                                color: previewEnabled ? accentColor : "#888888"
                                Layout.alignment: Qt.AlignHCenter
                            }

                            Controls.Label {
                                text: previewEnabled
                                    ? qsTr("Sentinel richiede la tua conferma")
                                    : qsTr("Sentinel è disattivato")
                                font.pixelSize: Kirigami.Theme.fontSizes.large
                                font.weight: Font.DemiBold
                                color: previewEnabled ? textColor : "#888888"
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.WordWrap
                                Layout.alignment: Qt.AlignHCenter
                            }

                            Controls.Label {
                                text: qsTr("L'applicazione sta richiedendo privilegi elevati.")
                                font.pixelSize: Kirigami.Theme.fontSizes.medium
                                color: previewEnabled ? "#cccccc" : "#aaaaaa"
                                opacity: previewEnabled ? 1 : 0.5
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.WordWrap
                                Layout.alignment: Qt.AlignHCenter
                            }

                            RowLayout {
                                Layout.alignment: Qt.AlignHCenter
                                spacing: Kirigami.Units.smallSpacing

                                Controls.Button {
                                    text: qsTr("Consenti")
                                    enabled: previewEnabled
                                    highlighted: true
                                    onClicked: {}
                                }
                                Controls.Button {
                                    text: qsTr("Nega")
                                    enabled: previewEnabled
                                    onClicked: {}
                                }
                            }
                        }
                    }
                }
            }

            // ------------------------------------------------------------------
            // Generale.
            // ------------------------------------------------------------------
            Kirigami.Heading {
                text: qsTr("Generale")
                Layout.fillWidth: true
            }

            Controls.CheckBox {
                Kirigami.FormData.label: qsTr("Abilitato")
                text: qsTr("Attiva la conferma grafica per le richieste di privilegi.")
                checked: kcm.values.enabled ?? true
                onToggled: {
                    kcm.setValue("enabled", checked)
                    previewEnabled = checked
                }
                enabled: !kcm.busy
            }

            Controls.SpinBox {
                Kirigami.FormData.label: qsTr("Rifiuta automaticamente dopo (secondi, 0 = mai):")
                from: 0; to: 900
                value: kcm.values.timeout ?? 30
                onValueModified: kcm.setValue("timeout", value)
                enabled: !kcm.busy
            }

            Controls.SpinBox {
                Kirigami.FormData.label: qsTr("Attesa minima prima di poter confermare (ms):")
                from: 0; to: 5000; stepSize: 100
                value: kcm.values.min_display_time_ms ?? 500
                onValueModified: kcm.setValue("min_display_time_ms", value)
                enabled: !kcm.busy
            }

            Controls.CheckBox {
                Kirigami.FormData.label: qsTr("Ricorda le scelte")
                text: qsTr("Offri di ricordare la scelta per saltare richieste successive entro la finestra temporale.")
                checked: kcm.values.remember_enabled ?? false
                onToggled: kcm.setValue("remember_enabled", checked)
                enabled: !kcm.busy
                Controls.ToolTip.visible: hovered
                Controls.ToolTip.text: qsTr("Quando attivato, la finestra mostra una casella per ricordare la decisione.")
            }

            Controls.SpinBox {
                Kirigami.FormData.label: qsTr("Finestra di ricordo (secondi, 0 = disattivato):")
                from: 0; to: 900; stepSize: 30
                value: kcm.values.remember_seconds ?? 0
                onValueModified: kcm.setValue("remember_seconds", value)
                enabled: !kcm.busy && (kcm.values.remember_enabled ?? false)
            }

            // ------------------------------------------------------------------
            // Aspetto.
            // ------------------------------------------------------------------
            Kirigami.Heading {
                text: qsTr("Aspetto")
                Layout.fillWidth: true
            }

            Controls.ComboBox {
                Kirigami.FormData.label: qsTr("Tema della finestra")
                model: [
                    { text: qsTr("Sistema"), value: "system" },
                    { text: qsTr("Chiaro"), value: "light" },
                    { text: qsTr("Scuro"), value: "dark" }
                ]
                currentIndex: previewTheme === "system" ? 0
                             : previewTheme === "light" ? 1 : 2
                onCurrentIndexChanged: {
                    const theme = model[currentIndex].value
                    kcm.setValue("theme", theme)
                    previewTheme = theme
                }
                enabled: !kcm.busy
                Layout.fillWidth: true
            }

            Controls.SpinBox {
                Kirigami.FormData.label: qsTr("Larghezza finestra (unità KDE):")
                from: 18; to: 60
                value: kcm.values.dialog_width ?? 26
                onValueModified: {
                    kcm.setValue("dialog_width", value)
                    previewDialogWidth = value
                }
                enabled: !kcm.busy
            }

            Controls.SpinBox {
                Kirigami.FormData.label: qsTr("Oscuramento sfondo (%):")
                from: 0; to: 90; stepSize: 5
                value: kcm.values.backdrop_opacity ?? 55
                onValueModified: {
                    kcm.setValue("backdrop_opacity", value)
                    previewBackdrop = value / 100.0
                }
                enabled: !kcm.busy
            }

            Controls.CheckBox {
                Kirigami.FormData.label: qsTr("Pulsanti")
                text: qsTr("Posizione casuale (contro il clic automatico).")
                checked: kcm.values.randomize ?? true
                onToggled: {
                    kcm.setValue("randomize", checked)
                    previewRandomize = checked
                }
                enabled: !kcm.busy
            }

            Controls.CheckBox {
                Kirigami.FormData.label: qsTr("Barra di avanzamento")
                text: qsTr("Mostra la barra di avanzamento e il conto alla rovescia.")
                checked: kcm.values.show_progress ?? true
                onToggled: {
                    kcm.setValue("show_progress", checked)
                    previewShowProgress = checked
                }
                enabled: !kcm.busy
            }

            Controls.CheckBox {
                Kirigami.FormData.label: qsTr("Dettagli processo")
                text: qsTr("Espandi automaticamente le informazioni sul programma richiedente.")
                checked: kcm.values.details_expanded ?? false
                onToggled: {
                    kcm.setValue("details_expanded", checked)
                    previewDetails = checked
                }
                enabled: !kcm.busy
            }

            // ------------------------------------------------------------------
            // Testi della finestra.
            // ------------------------------------------------------------------
            Kirigami.Heading {
                text: qsTr("Testi della finestra")
                Layout.fillWidth: true
            }

            Controls.TextField {
                Kirigami.FormData.label: qsTr("Titolo:")
                Layout.fillWidth: true
                text: kcm.values.title ?? qsTr("Autorizzazione richiesta")
                maximumLength: 256
                placeholderText: qsTr("Titolo della finestra di conferma")
                onTextEdited: kcm.setValue("title", text)
                enabled: !kcm.busy
            }

            Controls.TextField {
                Kirigami.FormData.label: qsTr("Messaggio:")
                Layout.fillWidth: true
                text: kcm.values.message ?? ""
                maximumLength: 512
                placeholderText: qsTr("Messaggio mostrato all'utente")
                onTextEdited: kcm.setValue("message", text)
                enabled: !kcm.busy
            }

            Controls.TextField {
                Kirigami.FormData.label: qsTr("Testo secondario:")
                Layout.fillWidth: true
                text: kcm.values.secondary ?? ""
                maximumLength: 256
                placeholderText: qsTr("Testo aggiuntivo sotto il messaggio principale")
                onTextEdited: kcm.setValue("secondary", text)
                enabled: !kcm.busy
            }

            Controls.Label {
                text: qsTr("Nel testo: %u = utente, %s = servizio, %p = programma.")
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                color: Kirigami.Theme.textColor
                opacity: 0.6
            }

            // ------------------------------------------------------------------
            // Notifiche.
            // ------------------------------------------------------------------
            Kirigami.Heading {
                text: qsTr("Notifiche")
                Layout.fillWidth: true
            }

            Controls.CheckBox {
                Kirigami.FormData.label: qsTr("Rifiuto")
                text: qsTr("Notifica quando una richiesta di elevazione viene rifiutata.")
                checked: kcm.values.on_deny ?? false
                onToggled: kcm.setValue("on_deny", checked)
                enabled: !kcm.busy
            }

            Controls.CheckBox {
                Kirigami.FormData.label: qsTr("Scadenza")
                text: qsTr("Notifica quando una richiesta scade per timeout.")
                checked: kcm.values.on_timeout ?? false
                onToggled: kcm.setValue("on_timeout", checked)
                enabled: !kcm.busy
            }

            // ------------------------------------------------------------------
            // Suono.
            // ------------------------------------------------------------------
            Kirigami.Heading {
                text: qsTr("Suono")
                Layout.fillWidth: true
            }

            Controls.TextField {
                Kirigami.FormData.label: qsTr("Nome suono (vuoto = muto):")
                Layout.fillWidth: true
                text: kcm.values.sound_name ?? ""
                maximumLength: 80
                placeholderText: qsTr("Es. auth-obsolete, device-removed")
                onTextEdited: kcm.setValue("sound_name", text)
                enabled: !kcm.busy
            }

            // Azioni in fondo.
            RowLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignRight
                Layout.topMargin: Kirigami.Units.largeSpacing
                spacing: Kirigami.Units.largeSpacing

                Controls.Button {
                    text: qsTr("Ricarica")
                    enabled: !kcm.busy
                    onClicked: kcm.reload()
                }

                Controls.Button {
                    text: qsTr("Salva")
                    flat: false
                    enabled: !kcm.busy
                    onClicked: kcm.applySettings()
                }
            }
        }
    }
}
