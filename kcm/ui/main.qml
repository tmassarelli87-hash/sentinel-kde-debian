// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    implicitWidth: Kirigami.Units.gridUnit * 36
    ColumnLayout {
        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: true
            type: Kirigami.MessageType.Warning
            text: "La conferma senza password non protegge da programmi eseguiti con il tuo utente."
        }
        Controls.Label {
            Layout.fillWidth: true
            visible: kcm.status.length > 0
            text: kcm.status
            wrapMode: Text.Wrap
        }
        Kirigami.FormLayout {
            Layout.fillWidth: true
            enabled: !kcm.busy && kcm.values.timeout !== undefined
            Controls.SpinBox {
                Kirigami.FormData.label: "Rifiuta dopo (secondi, 0 = mai):"
                from: 0; to: 900
                value: kcm.values.timeout ?? 30
                onValueModified: kcm.setValue("timeout", value)
            }
            Controls.SpinBox {
                Kirigami.FormData.label: "Attesa minima (millisecondi):"
                from: 0; to: 5000; stepSize: 100
                value: kcm.values.min_display_time_ms ?? 500
                onValueModified: kcm.setValue("min_display_time_ms", value)
            }
            Controls.SpinBox {
                Kirigami.FormData.label: "Ricorda (secondi, 0 = disattivato):"
                from: 0; to: 900; stepSize: 30
                value: kcm.values.remember_seconds ?? 0
                onValueModified: kcm.setValue("remember_seconds", value)
                Controls.ToolTip.visible: hovered
                Controls.ToolTip.text: "Se attivato, la finestra offre di ricordare la scelta e saltare richieste successive."
            }
            Controls.SpinBox {
                Kirigami.FormData.label: "Larghezza finestra (unità KDE):"
                from: 18; to: 60
                value: kcm.values.dialog_width ?? 26
                onValueModified: kcm.setValue("dialog_width", value)
            }
            Controls.SpinBox {
                Kirigami.FormData.label: "Oscuramento sfondo (%):"
                from: 0; to: 90; stepSize: 5
                value: kcm.values.backdrop_opacity ?? 55
                onValueModified: kcm.setValue("backdrop_opacity", value)
            }
            Controls.CheckBox {
                Kirigami.FormData.label: "Pulsanti:"
                text: "Posizione casuale"
                checked: kcm.values.randomize ?? true
                onToggled: kcm.setValue("randomize", checked)
            }
            Controls.CheckBox {
                Kirigami.FormData.label: "Processo:"
                text: "Mostra informazioni sul programma"
                checked: kcm.values.show_process_info ?? true
                onToggled: kcm.setValue("show_process_info", checked)
            }
            Controls.CheckBox {
                Kirigami.FormData.label: "Dettagli:"
                text: "Espandi automaticamente"
                checked: kcm.values.details_expanded ?? false
                onToggled: kcm.setValue("details_expanded", checked)
            }
            Controls.CheckBox {
                Kirigami.FormData.label: "Tempo:"
                text: "Mostra barra di avanzamento"
                checked: kcm.values.show_progress ?? true
                onToggled: kcm.setValue("show_progress", checked)
            }
            Controls.CheckBox {
                Kirigami.FormData.label: "Notifiche:"
                text: "Notifica rifiuto"
                checked: kcm.values.on_deny ?? false
                onToggled: kcm.setValue("on_deny", checked)
            }
            Controls.CheckBox {
                text: "Notifica scadenza"
                checked: kcm.values.on_timeout ?? false
                onToggled: kcm.setValue("on_timeout", checked)
            }
            Controls.TextField {
                Kirigami.FormData.label: "Titolo:"
                Layout.fillWidth: true
                text: kcm.values.title ?? ""
                maximumLength: 256
                onTextEdited: kcm.setValue("title", text)
            }
            Controls.TextField {
                Kirigami.FormData.label: "Messaggio:"
                Layout.fillWidth: true
                text: kcm.values.message ?? ""
                maximumLength: 512
                onTextEdited: kcm.setValue("message", text)
            }
            Controls.TextField {
                Kirigami.FormData.label: "Testo secondario:"
                Layout.fillWidth: true
                text: kcm.values.secondary ?? ""
                maximumLength: 256
                onTextEdited: kcm.setValue("secondary", text)
            }
            Controls.TextField {
                Kirigami.FormData.label: "Suono (vuoto = muto):"
                Layout.fillWidth: true
                text: kcm.values.sound_name ?? ""
                maximumLength: 80
                onTextEdited: kcm.setValue("sound_name", text)
            }
        }
        Controls.Label {
            text: "Nel testo: %u = utente, %s = servizio, %p = programma."
            Layout.fillWidth: true
            wrapMode: Text.Wrap
        }
    }
    footer: RowLayout {
        Controls.Button {
            text: "Ricarica"
            enabled: !kcm.busy
            onClicked: kcm.reload()
        }
        Controls.Button {
            text: "Salva"
            enabled: !kcm.busy && kcm.values.timeout !== undefined
            onClicked: kcm.applySettings()
        }
    }
}
