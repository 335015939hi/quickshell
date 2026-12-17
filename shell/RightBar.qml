import QtQuick
import Quickshell
import QtQuick.Layouts
import QtQuick.Controls
import qs.widgets
import qs
import qs.rows as Rows
import qs.services

Slide {
    id: root
    background: Matugen.surface_a
    edge: "right"
    slideWidth: 500
    focusable: true
    suspendAutoHide: _suspendAutoHide > 0
    property int _suspendAutoHide: 0

    onHide: function () {}
    //border
    Rectangle {
        width: 1
        opacity: (!root.fullyHidden || root.expanded || root.preparing) ? 1 : 0
        color: Matugen.primary
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        Behavior on opacity {
            NumberAnimation {
                duration: Globals.animationTime
                easing.type: Easing.InOutCubic
            }
        }
    }

    Loader {
        height: parent.height
        width: parent.width - 2 * Globals.spacing
        anchors.centerIn: parent

        active: !root.fullyHidden || root.expanded || root.preparing

        sourceComponent: Component {
            PageStack {
                id: stack
                anchors.fill: parent
                Layout.fillHeight: true
                Layout.fillWidth: true
                initialPageView: defaultPageView

                onBusyChanged: {
                    root._suspendAutoHide += busy ? 1 : -1;
                }

                onExit: root.expanded = false

                PageView {
                    id: defaultPageView
                    title: ""
                    component: Component {
                        ColumnLayout {
                            ScrollColumnLayout {
                                Layout.fillHeight: true
                                Layout.fillWidth: true
                                Clock {
                                    Layout.alignment: Qt.AlignHCenter
                                    format: "dddd, MMMM d, yyyy\nhh:mm:ss"
                                    textSize: 24
                                    color: Matugen.on_surface
                                    horizontalAlignment: Text.AlignHCenter
                                }
                                BrightnessSlider {}
                                AudioSlider {}
                                CaffeineSlider {
                                    pageStack: stack
                                }
                                BatteryRow {
                                    pageStack: stack
                                }
                                NetworkRow {
                                    pageStack: stack
                                }
                                BluetoothRow {
                                    pageStack: stack
                                }
                                NotificationRow {
                                    pageStack: stack
                                }
                                WallpaperRow {
                                    pageStack: stack
                                }
                                ScreenRecordRow {
                                    pageStack: stack
                                }

                                Rows.Row {
                                    Icon {
                                        icon: "preferences-system-symbolic"
                                    }
                                    Text {
                                        text: "Settings"
                                        color: Matugen.on_surface
                                        Layout.fillWidth: true
                                    }
                                    onClicked: stack.pushPageView(shellConfigPage)
                                    ShellConfigPage {
                                        id: shellConfigPage
                                    }
                                    tooltip: "Settings"
                                }

                                SystemTrayColumn {
                                    id: systray
                                    property bool isBusy: busy > 0
                                    onIsBusyChanged: {
                                        root._suspendAutoHide += isBusy > 0 ? 1 : -1;
                                    }
                                }
                            }
                            Item {
                                Layout.fillWidth: true
                                height: sessionButtons.implicitHeight
                                RowLayout {
                                    id: sessionButtons
                                    anchors.centerIn: parent
                                    opacity: opened ? 1 : 0
                                    visible: opacity != 0
                                    property bool opened: !sessionConfirm.opened
                                    IconButton {
                                        icon: "system-shutdown-symbolic"
                                        iconSize: 40
                                        tooltip: "Shutdown"
                                        onClicked: {
                                            sessionConfirmText.text = "Shutdown?";
                                            sessionConfirm.opened = true;
                                            sessionConfirm.command = MiscConfig.shutdownCmd;
                                        }
                                    }
                                    IconButton {
                                        icon: "system-reboot-symbolic"
                                        iconSize: 40
                                        tooltip: "Reboot"
                                        onClicked: {
                                            sessionConfirmText.text = "Reboot?";
                                            sessionConfirm.opened = true;
                                            sessionConfirm.command = MiscConfig.rebootCmd;
                                        }
                                    }
                                    IconButton {
                                        icon: "system-log-out-symbolic"
                                        iconSize: 40
                                        tooltip: "Logout"
                                        onClicked: {
                                            sessionConfirmText.text = "Logout?";
                                            sessionConfirm.opened = true;
                                            sessionConfirm.command = MiscConfig.logoutCmd;
                                        }
                                    }
                                    IconButton {
                                        icon: "system-suspend-symbolic"
                                        iconSize: 40
                                        command: MiscConfig.sleepCmd
                                        tooltip: "Sleep"
                                    }
                                    IconButton {
                                        icon: "system-lock-screen-symbolic"
                                        iconSize: 40
                                        command: MiscConfig.lockCmd
                                        tooltip: "Lock screen"
                                    }
                                    Behavior on opacity {
                                        NumberAnimation {
                                            duration: Globals.animationTime
                                            easing.type: Easing.InOutCubic
                                        }
                                    }
                                }
                                RowLayout {
                                    id: sessionConfirm
                                    anchors.centerIn: parent
                                    opacity: opened ? 1 : 0
                                    visible: opacity != 0
                                    property bool opened: false
                                    property string command: ""
                                    Behavior on opacity {
                                        NumberAnimation {
                                            duration: Globals.animationTime
                                            easing.type: Easing.InOutCubic
                                        }
                                    }
                                    Text {
                                        id: sessionConfirmText
                                        color: Matugen.on_background
                                    }
                                    IconButton {
                                        command: sessionConfirm.command
                                        tooltip: "Confirm"
                                        icon: "dialog-ok"
                                        onClicked: {
                                            sessionConfirm.opened = false;
                                        }
                                    }
                                    IconButton {
                                        icon: "dialog-cancel"
                                        tooltip: "Cancel"
                                        onClicked: {
                                            sessionConfirm.opened = false;
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
