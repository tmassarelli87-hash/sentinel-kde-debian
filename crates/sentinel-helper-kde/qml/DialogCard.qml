// SPDX-FileCopyrightText: 2025 Atay Özcan <atay@oezcan.me>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// The dialog itself: a translucent backdrop plus a centered Breeze card.
// Used by both Main.qml (layer-shell overlay) and Windowed.qml (fallback
// window). All state and the verdict live in the Rust DialogController.
//
// Every text element that shows controller-supplied strings forces
// `Text.PlainText`: the requesting process's exe/cmdline/cwd are
// attacker-influenceable and Qt's default `Text.AutoText` would render
// HTML-looking input as rich text (markup, links,  loads, prompt
// spoofing).

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.sentinel.kde 1.0

Item {
    id: rootItem

    // Colori risolti in base al tema scelto. Quando `system` si usano i
    // colori del tema Plasma corrente; altrimenti si forzano chiari o
    // scuri per coerenza visiva indipendentemente dall'ambiente.
    readonly property color textColor:     ctrl.theme === "light" ? "#1a1a1a" : ctrl.theme === "dark" ? "#e0e0e0" : Kirigami.Theme.textColor
    readonly property color accentColor:   ctrl.theme === "light" ? "#0078d7" : ctrl.theme === "dark" ? "#3790ff" : Kirigami.Theme.accentColor
    readonly property color destructiveColor: ctrl.theme === "light" ? "#c00000" : ctrl.theme === "dark" ? "#ff5555" : Kirigami.Theme.negativeTextColor

    DialogController {
        id: ctrl
    }

    // 100 ms clock. The min-time gate, countdown and auto-deny timeout all
    // live in Rust; QML just ticks the controller.
    Timer {
        interval: 100
        running: true
        repeat: true
        onTriggered: ctrl.tick()
    }

    // Escape always denies, regardless of which control holds focus.
    Shortcut {
        sequences: [StandardKey.Cancel]
        context: Qt.ApplicationShortcut
        onActivated: ctrl.deny()
    }

    // Translucent backdrop covering the whole surface.
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, ctrl.backdropOpacity)
    }

    // Modern elevated card using Kirigami.Card instead of a plain Control.
    Kirigami.Card {
        id: card
        anchors.centerIn: parent
        width: Math.min(parent.width - Kirigami.Units.gridUnit * 4,
                        Kirigami.Units.gridUnit * ctrl.dialogWidth)

        contentItem: ColumnLayout {
            spacing: Kirigami.Units.largeSpacing
            Layout.alignment: Qt.AlignCenter

            // Context icon above the title.
            Kirigami.Icon {
                source: "dialog-password"
                Layout.preferredWidth: Kirigami.Units.iconSizes.large
                Layout.preferredHeight: Kirigami.Units.iconSizes.large
                color: rootItem.accentColor
                Layout.alignment: Qt.AlignHCenter
            }

            Kirigami.Heading {
                level: 1
                text: ctrl.title
                textFormat: Text.PlainText
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }

            QQC2.Label {
                text: ctrl.message
                textFormat: Text.PlainText
                visible: text.length > 0
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                color: rootItem.textColor
                opacity: 0.9
            }

            // Requesting process: icon + executable path, with expandable
            // details. UAC-style visual anchor for what's asking.
            Kirigami.AbstractCard {
                Layout.fillWidth: true
                visible: ctrl.processExe.length > 0

                contentItem: ColumnLayout {
                    spacing: Kirigami.Units.smallSpacing

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Kirigami.Units.largeSpacing

                        Kirigami.Icon {
                            source: ctrl.iconName
                            fallback: "system-lock-screen"
                            Layout.preferredWidth: Kirigami.Units.iconSizes.large
                            Layout.preferredHeight: Kirigami.Units.iconSizes.large
                            color: rootItem.textColor
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            QQC2.Label {
                                text: ctrl.processExe
                                textFormat: Text.PlainText
                                Layout.fillWidth: true
                                elide: Text.ElideMiddle
                                font.family: "monospace"
                                font.weight: Font.DemiBold
                                color: rootItem.textColor
                            }
                            QQC2.Label {
                                text: ctrl.requestingUser.length > 0
                                    ? ctrl.translate("detail-requested-by") + ": " + ctrl.requestingUser
                                    : ""
                                textFormat: Text.PlainText
                                visible: ctrl.requestingUser.length > 0
                                font.pixelSize: Kirigami.Units.smallFont.pixelSize
                                color: rootItem.textColor
                                opacity: 0.6
                            }
                        }
                    }

                    QQC2.Button {
                        visible: ctrl.hasDetails
                        flat: true
                        text: ctrl.showDetails ? ctrl.translate("hide-details") : ctrl.translate("show-details")
                        onClicked: ctrl.toggleDetails()
                        Layout.alignment: Qt.AlignLeft
                    }

                    QQC2.ScrollView {
                        visible: ctrl.showDetails
                        Layout.fillWidth: true
                        Layout.preferredHeight: Kirigami.Units.gridUnit * 9
                        clip: true
                        contentWidth: availableWidth

                        ColumnLayout {
                            width: parent.width
                            spacing: Kirigami.Units.smallSpacing

                            DetailRow {
                                label: ctrl.translate("detail-command")
                                value: ctrl.processCmdline
                                visible: ctrl.processCmdline.length > 0
                            }
                            DetailRow {
                                label: ctrl.translate("detail-pid")
                                value: ctrl.processPid > 0 ? ("" + ctrl.processPid) : ""
                                visible: ctrl.processPid > 0
                            }
                            DetailRow {
                                label: ctrl.translate("detail-cwd")
                                value: ctrl.processCwd
                                visible: ctrl.processCwd.length > 0
                            }
                            DetailRow {
                                label: ctrl.translate("detail-requested-by")
                                value: ctrl.requestingUser
                                visible: ctrl.requestingUser.length > 0
                            }
                            DetailRow {
                                label: ctrl.translate("detail-action")
                                value: ctrl.action
                                visible: ctrl.action.length > 0
                            }
                        }
                    }
                }
            }

            QQC2.Label {
                text: ctrl.secondary
                textFormat: Text.PlainText
                visible: text.length > 0
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                color: rootItem.textColor
                opacity: 0.75
            }

            // Auto-deny progress + countdown (only when a timeout is set).
            RowLayout {
                visible: ctrl.timeoutSecs > 0
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing

                QQC2.ProgressBar {
                    visible: ctrl.showProgress
                    Layout.fillWidth: true
                    from: 0
                    to: 1
                    value: ctrl.progressFraction
                }
                QQC2.Label {
                    text: ctrl.translate("auto-deny-in").arg(ctrl.remainingSecs)
                    font.pixelSize: Kirigami.Units.smallFont.pixelSize
                    color: Kirigami.Theme.textColor
                    opacity: 0.7
                }
            }

            // "Remember" opt-in checkbox — only shown when the backend
            // passes a non-zero remember window.
            QQC2.CheckBox {
                visible: ctrl.rememberOffered
                text: ctrl.rememberLabel
                checked: ctrl.rememberChecked
                onToggled: ctrl.rememberChecked = checked
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignHCenter
            }

            // Allow / Deny. Declared Allow-first; when allowFirst is false
            // (randomized) RightToLeft flips them so Deny is on the left.
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: Kirigami.Units.smallSpacing
                spacing: Kirigami.Units.largeSpacing
                layoutDirection: ctrl.allowFirst ? Qt.LeftToRight : Qt.RightToLeft

                QQC2.Button {
                    text: ctrl.translate("allow")
                    icon.name: "dialog-ok"
                    enabled: ctrl.allowEnabled
                    highlighted: true
                    Layout.fillWidth: true
                    onClicked: ctrl.allow()
                }
                QQC2.Button {
                    text: ctrl.translate("deny")
                    icon.name: "dialog-cancel"
                    Layout.fillWidth: true
                    onClicked: ctrl.deny()
                    Kirigami.Theme.inherit: false
                    Kirigami.Theme.textColor: rootItem.destructiveColor
                }
            }
        }
    }
}
