// PageContents.qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import qs
import qs.widgets
import qs.services
import Quickshell.Services.Pam
import Quickshell

MouseArea {
    id: root

    Wallpaper {
        anchors.fill: parent
    }

    ColumnLayout {
        anchors.fill: parent

        Item {
            Layout.preferredHeight: root.height / 4
            Layout.fillWidth: true

            // Clock panel
            Rectangle {
                width: clock.width + 4 * Globals.spacing
                height: clock.height + 4 * Globals.spacing
                radius: 2 * Globals.spacing
                color: Matugen.primary_a
                antialiasing: true
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom

                Behavior on color {
                    ColorAnimation {
                        duration: Globals.animationTime
                        easing.type: Easing.InOutCubic
                    }
                }

                // Clock
                ColumnLayout {
                    id: clock
                    anchors.centerIn: parent
                    property color color: Matugen.on_primary
                    Behavior on color {
                        ColorAnimation {
                            duration: Globals.animationTime
                            easing.type: Easing.InOutCubic
                        }
                    }

                    Clock {
                        Layout.alignment: Qt.AlignHCenter
                        textSize: 64
                        hoverColor: "transparent"
                        color: parent.color
                    }
                    Clock {
                        Layout.alignment: Qt.AlignHCenter
                        format: "dddd, MMMM d yyyy"
                        textSize: 24
                        hoverColor: "transparent"
                        color: parent.color
                    }
                }
            }
        }

        Item {
            Layout.preferredHeight: root.height / 3
        }
        Lock {
            id: lockUI
            Layout.alignment: Qt.AlignHCenter
            height: 300
            width: 300
        }

        Item {
            Layout.fillHeight: true
        }

        RowLayout {
            IconButton {
                visible: !IdleService.caffeineEnabled
                icon: "system-suspend-symbolic"
                iconSize: 40
                command: MiscConfig.sleepCmd
            }
            Item {
                Layout.fillWidth: true
            }
            IconButton {
                icon: "viewimage-symbolic"
                iconSize: 40
                onClicked: {
                    wallpaperSlide.showing = true;
                }
            }
        }
    }

    onClicked: {
        keyboardSink.forceActiveFocus();
        wallpaperSlide.showing = false;
    }

    Rectangle {
        id: wallpaperSlide
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: Screen.width / 4
        property bool showing: false
        x: Screen.width - (showing ? width : 0)
        Behavior on x {
            NumberAnimation {
                duration: Globals.animationTime
                easing.type: Easing.InOutCubic
            }
        }
        color: Matugen.surface_a
        Rectangle {
            width: 1
            anchors.left: parent.left
            height: parent.height
            color: Matugen.primary
        }
        Loader {
            anchors.fill: parent
            active: wallpaperSlide.x != Screen.width
            sourceComponent: Component {
                RowLayout {
                    anchors.fill: parent
                    Item {
                        Layout.preferredWidth: Globals.spacing
                    }
                    PageStack {
                        id: pageStack
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        initialPageView: wallpaperPickerPage
                        WallpaperPickerPage {
                            id: wallpaperPickerPage
                            cardsPerRow: 3
                            cardHeight: 132
                            configPage: null//disable config for better security
                        }
                        onExit: {
                            wallpaperSlide.showing = false;
                            keyboardSink.forceActiveFocus();
                        }
                    }
                    Item {
                        Layout.preferredWidth: Globals.spacing
                    }
                }
            }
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
                lockUI.clear();
                root.authFailed = false;
                root.authenticated();
            } else {
                lockUI.failed();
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
        lockUI.submit();

        if (!pam.start()) {
            password = "";
            authFailed = true;
            lockUI.failed();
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
                lockUI.backspace();
            } else if (event.key === Qt.Key_Escape) {
                root.password = "";
                lockUI.clear();
                root.authFailed = false;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                root.submitPassword();
            } else if (event.text.length > 0) {
                lockUI.input();
                root.password += event.text;
                root.authFailed = false;
            }

            event.accepted = true;
        }
    }
}
