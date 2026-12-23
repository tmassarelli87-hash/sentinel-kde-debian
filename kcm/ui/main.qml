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

        // ====== LIVE PREVIEW CARD ======
        // Preview Item fixed at top of ScrollablePage
        // Using explicit y positioning instead of anchors to avoid conflicts
        Item {
            id: previewCard
            x: 0  // CRITICAL: Start at left edge of page
            y: 0  // CRITICAL: Start at top of page (fixed position)
            implicitHeight: Kirigami.Units.gridUnit * 30
            implicitWidth: page.width - Kirigami.Units.gridUnit * 4
            Layout.fillWidth: true
            // CRITICAL: Align at top-center of page
            Layout.alignment: Qt.AlignTop | Qt.AlignHCenter

            // Preview rectangle matching DialogCard.qml structure
            // width based on page width with margins
            // height maintaining 16:9 ratio
            Rectangle {
                id: previewCardInner
                // Position within previewCard
                // Left margin from previewCard edge
                x: Kirigami.Units.gridUnit
                // Top margin from previewCard top (but previewCard y=0, so this positions inside)
                y: Kirigami.Units.gridUnit
                // Width: page width minus margins (left + right = 4 gridUnits total)
                width: page.width - Kirigami.Units.gridUnit * 4
                // Height: 16:9 ratio based on width
                height: Math.min(width * 9 / 16, Kirigami.Units.gridUnit * 24)
                color: "#1a1a1a"
                opacity: previewEnabled ? 0.9 : 0.5
                radius: Kirigami.Units.gridUnit / 2
                border.color: accentColor
                border.width: 1

                // Title - positioned within the rectangle
                Kirigami.Heading {
                    level: 1
                    text: previewEnabled
                        ? qsTr("Sentinel richiede la tua conferma")
                        : qsTr("Sentinel è disattivato")
                    textFormat: Text.PlainText
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    color: textColor
                    // Position: below top margin, centered
                    // y: 10 from top of rectangle (after the gridUnit margin)
                    y: Kirigami.Units.gridUnit * 1.5
                    // centered via x calculation
                    // Compute center: rectangle.x + (rectangle.width - text.width) / 2
                    // QML doesn't allow this math directly in y, so use implicit centering
                }

                // Message - below title
                Controls.Label {
                    text: qsTr("L'applicazione sta richiedendo privilegi elevati.")
                    textFormat: Text.PlainText
                    visible: previewEnabled
                    // Align center horizontally within rectangle
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    color: "#cccccc"
                    opacity: 0.9
                    // Position: below title, y = title.y + title.height + spacing
                    // Use implicit positioning - QML will place after previous item in Row/Column
                    // Since we're in a Rectangle without explicit layout, use y offset
                    y: Kirigami.Units.gridUnit * 5
                }

                // Process info section
                Kirigami.AbstractCard {
                    // Position within the preview rectangle
                    // Start y after the message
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
                                color: accentColor
                            }

                            ColumnLayout {
                                spacing: 0

                                Controls.Label {
                                    text: qsTr("sentinel")
                                    textFormat: Text.PlainText
                                    elide: Text.ElideMiddle
                                    font.family: "monospace"
                                    font.weight: Font.DemiBold
                                    color: textColor
                                }
                                Controls.Label {
                                    text: qsTr("richiede privilegi di root")
                                    textFormat: Text.PlainText
                                    visible: previewEnabled
                                    font.pixelSize: 10
                                    color: textColor
                                    opacity: 0.6
                                }
                            }
                        }

                        // Details (expandable)
                        Controls.ScrollView {
                            visible: previewDetails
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
                                    color: textColor
                                    opacity: 0.7
                                }
                                Controls.Label {
                                    text: kcm.values.title ?? qsTr("Autorizzazione richiesta")
                                    textFormat: Text.PlainText
                                    font.family: "monospace"
                                    color: textColor
                                }
                                Controls.Label {
                                    text: qsTr("Messaggio:")
                                    textFormat: Text.PlainText
                                    font.family: "monospace"
                                    font.pixelSize: 10
                                    color: textColor
                                    opacity: 0.7
                                }
                                Controls.Label {
                                    text: qsTr("L'applicazione sta richiedendo privilegi elevati.")
                                    textFormat: Text.PlainText
                                    color: textColor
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

        // ====== SETTINGS FORM BELOW PREVIEW ======
        // CRITICAL: FormLayout MUST have topMargin to leave space for the fixed preview card
        // previewCard height is ~gridUnit * 30, so margin must be at least 30+gridUnits
        Kirigami.FormLayout {
            Layout.fillWidth: true
            // CRITICAL: topMargin must be > preview card height to prevent overlap
            // Using gridUnit * 35 + largeSpacing ensures space for 30-high preview card
            Layout.topMargin: Kirigami.Units.gridUnit * 35 + Kirigami.Units.largeSpacing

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