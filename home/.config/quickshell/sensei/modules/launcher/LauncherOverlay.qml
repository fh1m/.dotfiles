import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.config
import qs.services

// The full-screen surface handles dismissal. Blur can be scoped to the card.
Variants {
    model: ShellState.overlayScreens

    PanelWindow {
        id: overlay

        required property ShellScreen modelData

        readonly property bool shown: ShellState.launcherOpen
        // Card material and motion are independent preferences.
        readonly property bool frosted: Quickshell.env("SENSEI_LAUNCHER_BLUR") !== "0"
        property Region cardBlurRegion: Region { item: panel }
        BackgroundEffect.blurRegion: shown && frosted ? cardBlurRegion : null

        screen: modelData
        color: "transparent"
        // Hyprland's `animation = fade` layer rule fades the whole surface,
        // blur included. Fading it again in QML would double it.
        visible: shown

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "sensei-overlay"
        // It is a text field; it needs the keyboard outright.
        WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        exclusionMode: ExclusionMode.Ignore

        // The keyboard is this overlay's while it is up. Escape closes from the
        // field, and from anywhere else the field has let go of the focus.
        OverlayKeys {
            anchors.fill: parent
            active: overlay.shown
            onEscaped: Launcher.close()
        }

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        onShownChanged: if (shown) input.forceActiveFocus()

        // A bounded modal scrim, with no sampled blur or live backdrop shader.
        Rectangle {
            anchors.fill: parent
            color: "black"
            opacity: 0.32
        }

        // Anywhere outside the panel closes.
        MouseArea {
            anchors.fill: parent
            onClicked: Launcher.close()
        }

        ChamferPanel {
            id: panel

            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.max(16, Math.min(190, (overlay.height - height) / 2))

            width: Math.min(560, overlay.width-32)
            height: header.height + search.height + list.height + footer.height + 2

            chamfer: Theme.radiusPanel
            fillColor: overlay.frosted ? Theme.alpha(Theme.ink, 0.86) : Theme.ink
            borderColor: Theme.rule

            // Swallows clicks so they do not reach the dismiss layer behind.
            MouseArea {
                anchors.fill: parent
            }

            // --- Header ----------------------------------------------------
            Item {
                id: header

                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: 38

                Text {
                    textFormat: Text.PlainText
                    id: title
                    anchors.left: parent.left
                    anchors.leftMargin: 18
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Launch"
                    color: Theme.paper
                    font.family: Appearance.font.heading
                    font.pixelSize: 17
                    font.weight: Font.DemiBold
                    renderType: Text.NativeRendering
                }

                Text {
                    textFormat: Text.PlainText
                    anchors.left: title.right
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter

                    text: "Apps · files · actions"
                    color: Theme.paperMuted
                    font.family: Appearance.font.accent
                    font.letterSpacing: 0
                    font.pixelSize: Appearance.size.katakana
                    font.weight: Appearance.font.weightMedium
                    renderType: Text.NativeRendering
                }

                NrLabel {
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    // Six rows, and no paging: when there are more, say how
                    // many are shown rather than let "166 matches" read as a
                    // list the user can reach.
                    text: Launcher.matches > Launcher.count ? `${Launcher.count} OF ${Launcher.matches}` : `${Launcher.matches} matches`
                }
            }

            // --- Search ----------------------------------------------------
            Item {
                id: search

                anchors.top: header.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                height: 40

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    height: Appearance.metrics.hairline
                    color: Theme.hair
                }

                Text {
                    textFormat: Text.PlainText
                    renderType: Text.NativeRendering
                    id: prompt

                    anchors.left: parent.left
                    anchors.leftMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    text: ">"
                    color: Theme.accent
                    font.family: Appearance.font.data
                    font.pixelSize: Appearance.size.body
                    font.weight: Appearance.font.weightBold
                }

                Text {
                    anchors.left: prompt.right
                    anchors.leftMargin: 15
                    anchors.verticalCenter: parent.verticalCenter
                    visible: input.text.length === 0 && !input.inputMethodComposing
                    text: "Find apps, or type project"
                    textFormat: Text.PlainText
                    color: Theme.paperMuted
                    font.family: Appearance.font.data
                    font.pixelSize: Appearance.size.body
                }

                TextInput {
                    id: input

                    anchors.left: prompt.right
                    anchors.leftMargin: 10
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter

                    color: Theme.bright
                    selectionColor: Theme.alpha(Theme.accent, 0.35)
                    selectedTextColor: Theme.bright
                    font.family: Appearance.font.data
                    font.pixelSize: Appearance.size.body
                    renderType: Text.NativeRendering

                    cursorDelegate: Rectangle {
                        width: 2
                        color: Theme.accent
                    }

                    onTextChanged: Launcher.query = text
                    Keys.onUpPressed: Launcher.move(-1)
                    Keys.onDownPressed: Launcher.move(1)
                    Keys.onReturnPressed: Launcher.activate()
                    Keys.onEnterPressed: Launcher.activate()
                    Keys.onEscapePressed: Launcher.close()
                }

                // Cleared on every open, so the field never keeps a stale query.
                Connections {
                    target: ShellState

                    function onLauncherOpenChanged(): void {
                        if (ShellState.launcherOpen) {
                            input.text = "";
                            input.forceActiveFocus();
                        }
                    }
                }
            }

            // --- Results ---------------------------------------------------
            Column {
                id: list

                anchors.top: search.bottom
                anchors.left: parent.left
                anchors.right: parent.right

                Repeater {
                    model: Launcher.results

                    ResultRow {
                        // `index` is a required property on ResultRow itself,
                        // which the Repeater fills directly -- redeclaring it
                        // here made the binding refer to itself.
                        required property var modelData

                        width: list.width
                        result: modelData
                        selected: index === Launcher.selected

                        onActivated: {
                            Launcher.selected = index;
                            Launcher.activate();
                        }
                    }
                }
            }

            // --- Footer ----------------------------------------------------
            Item {
                id: footer

                anchors.top: list.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                height: 34

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    height: Appearance.metrics.hairline
                    color: Theme.hair
                }

                // Keys in keycaps. The row's own spacing supplies the air the
                // separator's spaces would have given.
                //
                // The hint does not mention the mouse: clicking a row you can
                // already see is the first thing anyone tries, so saying it
                // cost a third of the line to tell people what they were about
                // to do anyway.
                Row {
                    anchors.left: parent.left
                    anchors.leftMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    Keycap {
                        anchors.verticalCenter: parent.verticalCenter
                        key: "↑↓"
                        color: Theme.mute
                    }

                    NrLabel {
                        anchors.verticalCenter: parent.verticalCenter
                        color: Theme.mute
                        text: "SELECT"
                    }

                    Keycap {
                        anchors.verticalCenter: parent.verticalCenter
                        key: "ENTER"
                        color: Theme.mute
                    }

                    NrLabel {
                        anchors.verticalCenter: parent.verticalCenter
                        color: Theme.mute
                        text: "EXEC"
                    }

                    Keycap {
                        anchors.verticalCenter: parent.verticalCenter
                        key: "ESC"
                        color: Theme.mute
                    }

                    NrLabel {
                        anchors.verticalCenter: parent.verticalCenter
                        color: Theme.mute
                        text: "ABORT"
                    }
                }
            }
        }
    }
}
