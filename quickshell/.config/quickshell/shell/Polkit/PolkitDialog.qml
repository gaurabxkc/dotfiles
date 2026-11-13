import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Polkit
import "root:/Config"
import "root:/Widgets"

// The "an app wants admin rights" dialog, replacing hyprpolkitagent.
//
// It shows whatever the PAM stack for polkit asks. Here that is
// pam_fprintd first -- the dialog says to touch the sensor while nothing is
// typed -- then the password (/etc/pam.d/polkit-1). Enter submits, Escape or
// Cancel refuses, a wrong password shakes the card and says so.
//
// Only one polkit agent can be registered in a session. While
// hyprpolkitagent is running this one fails to register and stays idle.
Scope {
    id: root

    PolkitAgent {
        id: agent
        onAuthenticationRequestStarted: {
            pass.text = "";
            root.wrong = false;
        }
    }

    readonly property var flow: agent.flow
    readonly property bool active: agent.isActive && flow !== null
    property bool wrong: false

    Connections {
        target: root.flow
        function onAuthenticationFailed() {
            root.wrong = true;
            pass.text = "";
            shake.restart();
        }
        function onIsResponseRequiredChanged() {
            if (root.flow && root.flow.isResponseRequired)
                pass.forceActiveFocus();
        }
    }

    function submit() {
        if (flow && flow.isResponseRequired) {
            root.wrong = false;
            flow.submit(pass.text);
        }
    }

    function cancel() {
        if (flow)
            flow.cancelAuthenticationRequest();
    }

    PanelWindow {
        id: win

        visible: root.active
        screen: Quickshell.screens[0]
        WlrLayershell.namespace: "quickshell:polkit"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.active ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore
        color: Qt.rgba(0, 0, 0, 0.55)

        RectangularShadow {
            anchors.fill: card
            radius: card.radius
            offset.y: 6
            blur: 26
            color: Style.shadow
        }

        Rectangle {
            id: card

            readonly property real cx: (parent.width - width) / 2
            x: cx
            y: (parent.height - height) / 2 - 40
            width: 420
            height: content.implicitHeight + 40
            radius: Style.rLarge
            color: Style.s0
            border.width: Style.outlineWidth
            border.color: Style.outline

            SequentialAnimation {
                id: shake
                NumberAnimation { target: card; property: "x"; to: card.cx - 10; duration: 45 }
                NumberAnimation { target: card; property: "x"; to: card.cx + 10; duration: 70 }
                NumberAnimation { target: card; property: "x"; to: card.cx - 6; duration: 60 }
                NumberAnimation { target: card; property: "x"; to: card.cx; duration: 45 }
            }

            Column {
                id: content

                x: 22
                y: 20
                width: parent.width - 44
                spacing: Style.gap

                Row {
                    spacing: 12

                    Rectangle {
                        width: 40
                        height: 40
                        radius: Style.rMedium
                        color: Style.onFill
                        Text {
                            anchors.centerIn: parent
                            text: "\u{F0483}"
                            font.family: Style.symbols
                            font.pixelSize: 20
                            color: Style.accent
                        }
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Txt {
                            text: "Authentication required"
                            px: Style.title
                            weight: Style.strong
                            color: Style.ink
                        }
                        Txt {
                            text: root.flow ? root.flow.actionId : ""
                            px: Style.small
                            color: Style.inkDim
                            wrapWidth: content.width - 52
                            maxLines: 1
                        }
                    }
                }

                // What the app says it wants to do.
                Txt {
                    text: root.flow ? root.flow.message : ""
                    px: Style.body
                    color: Style.inkSoft
                    wrapWidth: content.width
                    lineFactor: 1.2
                }

                // PAM's own words: "Place your finger on the reader", a
                // retry count, an error. Red when PAM marks it as one.
                Txt {
                    visible: text !== ""
                    text: root.wrong ? "Wrong password, try again" : root.flow ? root.flow.supplementaryMessage : ""
                    px: Style.small
                    color: root.wrong || (root.flow && root.flow.supplementaryIsError) ? Style.danger : Style.accent
                    wrapWidth: content.width
                }

                Rectangle {
                    width: content.width
                    height: 40
                    radius: Style.rMedium
                    color: Style.s1
                    border.width: Style.outlineWidth
                    border.color: pass.activeFocus ? Style.accent : Style.outline
                    opacity: root.flow && root.flow.isResponseRequired ? 1 : 0.5

                    TextInput {
                        id: pass
                        x: 14
                        width: parent.width - 28
                        anchors.verticalCenter: parent.verticalCenter
                        enabled: root.flow ? root.flow.isResponseRequired : false
                        echoMode: root.flow && root.flow.responseVisible ? TextInput.Normal : TextInput.Password
                        font.family: Style.font
                        font.pixelSize: Style.body + 1
                        color: Style.ink
                        clip: true
                        focus: root.active
                        Keys.onReturnPressed: root.submit()
                        Keys.onEnterPressed: root.submit()
                        Keys.onEscapePressed: root.cancel()

                        Text {
                            visible: pass.text === ""
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.flow && root.flow.isResponseRequired ? (root.flow.inputPrompt.replace(/:\s*$/, "") || "Password") : "Touch the fingerprint sensor"
                            font: pass.font
                            color: Style.inkDim
                        }
                    }
                }

                Item {
                    width: content.width
                    height: 34

                    Row {
                        anchors.right: parent.right
                        spacing: 8

                        component Btn: Rectangle {
                            id: b
                            property string label
                            property bool primary: false
                            signal hit
                            width: t.implicitWidth + 30
                            height: 34
                            radius: Style.rSmall
                            color: primary ? (h.hovered ? Style.a(Style.accent, 0.32) : Style.onFill) : (h.hovered ? Style.s3 : Style.s2)
                            border.width: Style.outlineWidth
                            border.color: primary ? Style.accent : Style.outline
                            Txt {
                                id: t
                                anchors.centerIn: parent
                                text: b.label
                                px: Style.body
                                weight: Style.strong
                                color: b.primary ? Style.accent : Style.ink
                            }
                            HoverHandler {
                                id: h
                            }
                            TapHandler {
                                onTapped: b.hit()
                            }
                        }

                        Btn {
                            label: "Cancel"
                            onHit: root.cancel()
                        }
                        Btn {
                            label: "Authenticate"
                            primary: true
                            opacity: root.flow && root.flow.isResponseRequired ? 1 : 0.5
                            onHit: root.submit()
                        }
                    }
                }
            }
        }
    }
}
