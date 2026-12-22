// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    implicitWidth: Kirigami.Units.gridUnit * 42
    implicitHeight: Kirigami.Units.gridUnit * 48

    ColumnLayout {
        Layout.fillWidth: true
        spacing: Kirigami.Units.smallSpacing

        // Status banner.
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

        // Warning about passwordless confirmation security.
        Kirigami.InlineMessage {
            Layout.fillWidth: true
            type: Kirigami.MessageType.Warning
            text: qsTr("La conferma senza password non protegge da programmi eseguiti con il tuo utente.")
        }

        // Separatore prima delle sezioni.
        Kirigami.FormLayout {
            Layout.fillWidth: true

            // ------------------------------------------------------------------
            // General section
            // ------------------------------------------------------------------
            Kirigami.Heading {
                text: qsTr("Generale")
                Layout.fillWidth: true
            }

            Controls.CheckBox {
                Kirigami.FormData.label: qsTr("Abilitato")
                text: qsTr("Attiva la conferma grafica per le richieste di privilegi.")
                checked: kcm.values.enabled ?? true
                onToggled: kcm.setValue("enabled", checked)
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
                Kirigami.FormData.label: qsTr("Attesa minima prima di poter confermare (millisecondi):")
                from: 0; to: 5000; stepSize: 100
                value: kcm.values.min_display_time_ms ?? 500
                onValueModified: kcm.setValue("min_display_time_ms", value)
                enabled: !kcm.busy
            }

            Controls.CheckBox {
                Kirigami.FormData.label: qsTr("Ricorda le scelte")
                text: qsTr("Offri di ricordare la scelta per saltare richieste successive entro la finestra temporale.")
                checked: kcm.values.remember_seconds ?? 0 > 0
                onToggled: kcm.setValue("remember_enabled", checked)
                enabled: !kcm.busy
                Controls.ToolTip.visible: hovered
                Controls.ToolTip.text: qsTr("Quando attivato, la finestra mostra una casella di spunta per ricordare la decisione.")
            }

            Controls.SpinBox {
                Kirigami.FormData.label: qsTr("Finestra di ricordo (secondi, 0 = disattivato):")
                from: 0; to: 900; stepSize: 30
                value: kcm.values.remember_seconds ?? 0
                onValueModified: kcm.setValue("remember_seconds", value)
                enabled: !kcm.busy && (kcm.values.remember_enabled ?? (kcm.values.remember_seconds ?? 0 > 0))
            }

            // ------------------------------------------------------------------
            // Appearance section
            // ------------------------------------------------------------------
            Kirigami.Heading {
                text: qsTr("Aspetto")
                Layout.fillWidth: true
            }

            Controls.SpinBox {
                Kirigami.FormData.label: qsTr("Larghezza finestra (unità KDE):")
                from: 18; to: 60
                value: kcm.values.dialog_width ?? 26
                onValueModified: kcm.setValue("dialog_width", value)
                enabled: !kcm.busy
            }

            Controls.SpinBox {
                Kirigami.FormData.label: qsTr("Oscuramento sfondo (%):")
                from: 0; to: 90; stepSize: 5
                value: kcm.values.backdrop_opacity ?? 55
                onValueModified: kcm.setValue("backdrop_opacity", value)
                enabled: !kcm.busy
            }

            Controls.CheckBox {
                Kirigami.FormData.label: qsTr("Pulsanti")
                text: qsTr("Posizione casuale (contro il clic automatico).")
                checked: kcm.values.randomize ?? true
                onToggled: kcm.setValue("randomize", checked)
                enabled: !kcm.busy
            }

            Controls.CheckBox {
                Kirigami.FormData.label: qsTr("Barra di avanzamento")
                text: qsTr("Mostra la barra di avanzamento e il conto alla rovescia.")
                checked: kcm.values.show_progress ?? true
                onToggled: kcm.setValue("show_progress", checked)
                enabled: !kcm.busy
            }

            Controls.CheckBox {
                Kirigami.FormData.label: qsTr("Dettagli processo")
                text: qsTr("Espandi automaticamente le informazioni sul programma richiedente.")
                checked: kcm.values.details_expanded ?? false
                onToggled: kcm.setValue("details_expanded", checked)
                enabled: !kcm.busy
            }

            // ------------------------------------------------------------------
            // Text customization section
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
            // Notifications section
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
            // Sound section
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

            // Footer actions.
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
