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
            Layout.preferredHeight: root.height / 4 - 128
            Layout.fillWidth: true
        }

        // Clock panel
        ColumnLayout {
            id: clock
            readonly property int shadowOffset: 4
            readonly property color shadowColor: Matugen.on_primary
            readonly property color textColor: Matugen.primary
            //anchors.horizontalCenter: parent.horizontalCenter
            //anchors.bottom: parent.bottom
            Layout.alignment: Qt.AlignHCenter

            // Clock
            Text {
                Layout.alignment: Qt.AlignHCenter
                font.pixelSize: 96
                text: Qt.formatDateTime(Globals.currentTime, "hh:mm:ss")
                color: clock.shadowColor
                Text {
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    anchors.rightMargin: clock.shadowOffset
                    anchors.bottomMargin: clock.shadowOffset
                    font.pixelSize: parent.font.pixelSize
                    text: parent.text
                    color: clock.textColor
                }
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Qt.formatDateTime(Globals.currentTime, "dddd, MMMM d yyyy")
                font.pixelSize: 48
                color: clock.shadowColor
                Text {
                    anchors.bottom: parent.bottom
                    anchors.right: parent.right
                    anchors.rightMargin: clock.shadowOffset
                    anchors.bottomMargin: clock.shadowOffset
                    text: parent.text
                    font.pixelSize: parent.font.pixelSize
                    color: clock.textColor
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
