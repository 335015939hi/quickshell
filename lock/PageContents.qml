// PageContents.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs
import qs.services
import Quickshell.Services.Pam

Item {
    id: root

    // Wallpaper
    Image {
        id: wallpaper

        anchors.fill: parent

        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: true
        smooth: true

        sourceSize: Qt.size(Math.ceil(width * Screen.devicePixelRatio), Math.ceil(height * Screen.devicePixelRatio))

        source: WallpaperService.currentWallpaper
    }

    ColumnLayout {
        anchors.fill: parent

        Item {
            Layout.preferredHeight: root.height / 4
            Layout.fillWidth: true

            // Clock panel
            Item {
                id: clockPanel

                width: clock.width + 4 * Globals.spacing
                height: clock.height + 4 * Globals.spacing

                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom

                readonly property real cornerRadius: 2 * Globals.spacing
                readonly property int blurPadding: 32

                // Capture wallpaper beneath the panel.
                // Extra padding gives the blur room to sample
                // pixels outside the panel's boundaries.
                ShaderEffectSource {
                    id: wallpaperCapture

                    x: -clockPanel.blurPadding
                    y: -clockPanel.blurPadding

                    width: clockPanel.width + 2 * clockPanel.blurPadding
                    height: clockPanel.height + 2 * clockPanel.blurPadding

                    sourceItem: wallpaper
                    live: true
                    visible: false

                    sourceRect: {
                        const p = clockPanel.mapToItem(wallpaper, -clockPanel.blurPadding, -clockPanel.blurPadding);

                        return Qt.rect(p.x, p.y, width, height);
                    }
                }

                // Rounded mask for the blurred texture.
                Item {
                    id: roundedMask

                    x: -clockPanel.blurPadding
                    y: -clockPanel.blurPadding

                    width: wallpaperCapture.width
                    height: wallpaperCapture.height

                    layer.enabled: true
                    opacity: 0

                    Rectangle {
                        x: clockPanel.blurPadding
                        y: clockPanel.blurPadding

                        width: clockPanel.width
                        height: clockPanel.height

                        radius: clockPanel.cornerRadius
                        color: "white"
                        antialiasing: true
                    }
                }

                // Wallpaper blur.
                MultiEffect {
                    x: -clockPanel.blurPadding
                    y: -clockPanel.blurPadding

                    width: wallpaperCapture.width
                    height: wallpaperCapture.height

                    source: wallpaperCapture

                    blurEnabled: true
                    blur: 1.0
                    blurMax: 24

                    autoPaddingEnabled: false

                    maskEnabled: true
                    maskSource: roundedMask
                }

                // Matugen translucent tint.
                Rectangle {
                    anchors.fill: parent

                    radius: clockPanel.cornerRadius
                    color: Matugen.primary_a
                    antialiasing: true
                }

                // Clock
                ColumnLayout {
                    id: clock

                    anchors.centerIn: parent

                    Clock {
                        Layout.alignment: Qt.AlignHCenter
                        textSize: 64
                        hoverColor: "transparent"
                        color: Matugen.on_primary
                    }
                    Clock {
                        Layout.alignment: Qt.AlignHCenter
                        format: "dddd, MMMM d yyyy"
                        textSize: 24
                        hoverColor: "transparent"
                        color: Matugen.on_primary
                    }
                }
            }
        }

        Item {
            Layout.fillHeight: true
        }

        IconButton {
            visible: !CaffeineService.enabled
            Layout.alignment: Qt.AlignRight
            icon: "system-suspend-symbolic"
            text: "Sleep"
            iconSize: 40
            command: "systemctl suspend"
            tooltip: "Sleep"
        }
    }

    PamContext {
        id: pam

        config: "common-auth"
        onPamMessage: {
            if (responseRequired)
                respond(root.password);
        }
        onCompleted: result => {
            root.password = "";
            if (result === PamResult.Success) {
                root.authFailed = false;
                root.authenticated();
            } else {
                root.authFailed = true;
            }
        }
    }
    signal authenticated
    property string password: ""
    property bool authFailed: false

    function submitPassword() {
        if (password.length === 0 || pam.active)
            return;

        authFailed = false;

        if (!pam.start()) {
            password = "";
            authFailed = true;
        }
    }

    Item {
        id: keyboardSink

        anchors.fill: parent
        focus: true

        Component.onCompleted: forceActiveFocus()

        Keys.onPressed: event => {
            if (pam.active) {
                event.accepted = true;
                return;
            }

            // Ignore modified shortcuts.
            if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) {
                event.accepted = true;
                return;
            }

            if (event.key === Qt.Key_Backspace) {
                root.password = Array.from(root.password).slice(0, -1).join("");
            } else if (event.key === Qt.Key_Escape) {
                root.password = "";
                root.authFailed = false;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                root.submitPassword();
            } else if (event.text.length > 0) {
                root.password += event.text;
                root.authFailed = false;
            }

            event.accepted = true;
        }
    }
}
