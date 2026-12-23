// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: root

    ColumnLayout {
        anchors.fill: parent
        spacing: Kirigami.Units.largeSpacing

        // =============================================
        // 1. ANTEPRIMA FISSA IN ALTO
        // =============================================
        Item {
            id: previewStage
            Layout.fillWidth: true
            Layout.preferredHeight: Kirigami.Units.gridUnit * 30

            // Preview rectangle matching DialogCard.qml structure
            // 16:9 ratio rectangle representing desktop frame
            Rectangle {
                id: previewCardInner
                // Left margin from Stage edge
                x: Kirigami.Units.gridUnit
                // Top margin from Stage top
                y: Kirigami.Units.gridUnit
                // Width: Stage width minus margins
                width: root.width - Kirigami.Units.gridUnit * 4
                // Height: 16:9 ratio based on width, capped at gridUnit * 33
                height: Math.min(width * 9 / 16, Kirigami.Units.gridUnit * 33)
                color: "#1a1a1a"
                opacity: kcm.values.enabled?.toBool() ? 0.9 : 0.5
                radius: Kirigami.Units.gridUnit / 2
                border.color: Kirigami.Theme.accentColor
                border.width: 1

                // Title - positioned within the rectangle
                Kirigami.Heading {
                    level: 1
                    text: kcm.values.enabled?.toBool()
                        ? qsTr("Sentinel richiede la tua conferma")
                        : qsTr("Sentinel è disattivato")
                    textFormat: Text.PlainText
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    color: Kirigami.Theme.textColor
                    // Position: below top margin, centered
                    y: Kirigami.Units.gridUnit * 1.5
                }

                // Message - below title
                Controls.Label {
                    text: qsTr("L'applicazione sta richiedendo privilegi elevati.")
                    textFormat: Text.PlainText
                    visible: kcm.values.enabled?.toBool()
                    // Align center horizontally within rectangle
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    color: "#cccccc"
                    opacity: 0.9
                    // Position: below title
                    y: Kirigami.Units.gridUnit * 5
                }

                // Process info section
                Kirigami.AbstractCard {
                    // Position within the preview rectangle
                    y: Kirigami.Units.gridUnit * 9

                    contentItem: ColumnLayout {
                        spacing: Kirigami.Units.smallSpacing

                        RowLayout {
                            spacing: Kirigami.Units.largeSpacing

                            Kirigami.Icon {
                                source: "dialog-password"
                                fallback: "system-lock-screen"
                                // Fixed size
                                Layout.preferredWidth: Kirigami.Units.iconSizes.large
                                Layout.preferredHeight: Kirigami.Units.iconSizes.large
                                color: Kirigami.Theme.accentColor
                            }

                            ColumnLayout {
                                spacing: 0

                                Controls.Label {
                                    text: qsTr("sentinel")
                                    textFormat: Text.PlainText
                                    elide: Text.ElideMiddle
                                    font.family: "monospace"
                                    font.weight: Font.DemiBold
                                    color: Kirigami.Theme.textColor
                                }
                                Controls.Label {
                                    text: qsTr("richiede privilegi di root")
                                    textFormat: Text.PlainText
                                    visible: kcm.values.enabled?.toBool()
                                    font.pixelSize: 10
                                    color: Kirigami.Theme.textColor
                                    opacity: 0.6
                                }
                            }
                        }

                        // Details (expandable)
                        Controls.ScrollView {
                            visible: kcm.values.details_expanded?.toBool()
                            // Use height property, not preferredHeight (avoid undefined)
                            height: Kirigami.Units.gridUnit * 14
                            clip: true

                            ColumnLayout {
                                width: parent.width
                                spacing: Kirigami.Units.smallSpacing

                                Controls.Label {
                                    text: qsTr("Programma richiedente:")
                                    textFormat: Text.PlainText
                                    font.family: "monospace"
                                    font.pixelSize: 10
                                    color: Kirigami.Theme.textColor
                                    opacity: 0.7
                                }
                                Controls.Label {
                                    text: kcm.values.title ?? qsTr("Autorizzazione richiesta")
                                    textFormat: Text.PlainText
                                    font.family: "monospace"
                                    color: Kirigami.Theme.textColor
                                }
                                Controls.Label {
                                    text: qsTr("Messaggio:")
                                    textFormat: Text.PlainText
                                    font.family: "monospace"
                                    font.pixelSize: 10
                                    color: Kirigami.Theme.textColor
                                    opacity: 0.7
                                }
                                Controls.Label {
                                    text: qsTr("L'applicazione sta richiedendo privilegi elevati.")
                                    textFormat: Text.PlainText
                                    color: Kirigami.Theme.textColor
                                    opacity: 0.7
                                }
                            }
                        }

                        // Allow/Deny buttons
                        RowLayout {
                            spacing: Kirigami.Units.largeSpacing
                            layoutDirection: Qt.LeftToRight

                            Controls.Button {
                                text: qsTr("Consenti")
                                icon.name: "dialog-ok"
                            }
                            Controls.Button {
                                text: qsTr("Nega")
                                icon.name: "dialog-cancel"
                            }
                        }
                    }
                }
            }
        }

        Kirigami.Separator {
            Layout.fillWidth: true
        }

        // =============================================
        // 2. IMPOSTAZIONI SCORREBBILI IN BASSO
        // =============================================
        Controls.ScrollView {
            id: settingsScroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            ColumnLayout {
                width: settingsScroll.availableWidth

                Kirigami.FormLayout {
                    Layout.fillWidth: true

                    Controls.CheckBox {
                        Kirigami.FormData.label: qsTr("Abilitato")
                        text: qsTr("Attiva la conferma grafica per le richieste di privilegi.")
                        checked: kcm.values.enabled ?? true
                        onToggled: {
                            kcm.setValue("enabled", checked)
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
                        currentIndex: kcm.values.theme === "system" ? 0
                                 : kcm.values.theme === "light" ? 1 : 2
                        onCurrentIndexChanged: {
                            const theme = model[currentIndex].value
                            kcm.setValue("theme", theme)
                            kcm.values.theme = theme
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
                            kcm.setValue("dialog_width", value)
                            kcm.setValue("dialog_width", value)
                        }
                        enabled: !kcm.busy
                    }

                    Controls.SpinBox {
                        Kirigami.FormData.label: qsTr("Oscuramento sfondo (%):")
                        from: 0; to: 90; stepSize: 5
                        value: kcm.values.backdrop_opacity ?? 55
                        onValueModified: {
                            kcm.setValue("backdrop_opacity", value)
                            kcm.setValue("backdrop_opacity", value)
                            kcm.setValue("backdrop_opacity", value)
                        }
                        enabled: !kcm.busy
                    }

                    Controls.CheckBox {
                        Kirigami.FormData.label: qsTr("Pulsanti")
                        text: qsTr("Posizione casuale (contro il clic automatico).")
                        checked: kcm.values.randomize ?? true
                        onToggled: {
                            kcm.setValue("randomize", checked)
                            kcm.setValue("randomize", checked)
                            kcm.setValue("randomize", checked)
                        }
                        enabled: !kcm.busy
                    }

                    Controls.CheckBox {
                        Kirigami.FormData.label: qsTr("Barra di avanzamento")
                        text: qsTr("Mostra la barra di avanzamento e il conto alla rovescia.")
                        checked: kcm.values.show_progress ?? true
                        onToggled: {
                            kcm.setValue("show_progress", checked)
                            kcm.setValue("show_progress", checked)
                            kcm.setValue("show_progress", checked)
                        }
                        enabled: !kcm.busy
                    }

                    Controls.CheckBox {
                        Kirigami.FormData.label: qsTr("Dettagli processo")
                        text: qsTr("Espandi automaticamente le informazioni sul programma richiedente.")
                        checked: kcm.values.details_expanded ?? false
                        onToggled: {
                            kcm.setValue("details_expanded", checked)
                            kcm.setValue("details_expanded", checked)
                            kcm.setValue("details_expanded", checked)
                        }
                        enabled: !kcm.busy
                    }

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
    }
}
