import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.SystemTray
import qs
import qs.widgets.private as Private
import qs.rows as Rows

ColumnLayout {
    id: root

    property int busy: 0

    spacing: Globals.spacing

    Repeater {
        model: SystemTray.items

        delegate: Rectangle {
            id: containerRect
            required property var modelData

            Layout.fillWidth: true

            implicitHeight: col.implicitHeight + (menuContainer.showing ? 2 * Globals.spacing : -menuContainer.height)

            color: "transparent"
            clip: true
            radius: Globals.spacing

            Behavior on implicitHeight {
                NumberAnimation {
                    duration: Globals.animationTime
                    easing.type: Easing.InOutCubic
                }
            }

            ColumnLayout {
                id: col

                anchors.top: parent.top
                anchors.left: parent.left
                anchors.leftMargin: menuContainer.showing ? Globals.spacing : 0
                anchors.topMargin: menuContainer.showing ? Globals.spacing : 0

                width: parent.width - (menuContainer.showing ? 2 * Globals.spacing : 0)

                Behavior on width {
                    NumberAnimation {
                        duration: Globals.animationTime
                        easing.type: Easing.InOutCubic
                    }
                }

                Behavior on anchors.leftMargin {
                    NumberAnimation {
                        duration: Globals.animationTime
                        easing.type: Easing.InOutCubic
                    }
                }

                Behavior on anchors.topMargin {
                    NumberAnimation {
                        duration: Globals.animationTime
                        easing.type: Easing.InOutCubic
                    }
                }

                Rows.Row {
                    id: row

                    focusPolicy: Qt.StrongFocus
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton

                    Icon {
                        source: modelData.icon
                    }

                    Text {
                        text: modelData.title
                        color: Matugen.on_surface
                        Layout.fillWidth: true
                    }

                    onClicked: function (mouse) {
                        if (!mouse) {// keyboard
                            if (modelData.onlyMenu && modelData.hasMenu)
                                menuContainer.showing = !menuContainer.showing;
                            else
                                modelData.activate();
                            return;
                        }

                        row.focus = false; //unset focus
                        switch (mouse.button) {
                        case Qt.LeftButton:
                            if (modelData.onlyMenu && modelData.hasMenu)
                                menuContainer.showing = !menuContainer.showing;
                            else
                                modelData.activate();
                            break;
                        case Qt.MiddleButton:
                            modelData.secondaryActivate();
                            break;
                        case Qt.RightButton:
                            if (modelData.hasMenu)
                                menuContainer.showing = !menuContainer.showing;
                            break;
                        }
                    }
                }

                Private.SysTrayMenu {
                    id: menuContainer
                    property bool showing: false
                    menu: modelData.menu
                    Layout.fillWidth: true
                    onBusyChanged: {
                        root.busy += busy ? 1 : -1;
                    }
                }
            }

            Rectangle {
                anchors.fill: parent
                z: 1

                color: "transparent"
                radius: parent.radius
                border.width: 1
                border.color: Matugen.primary

                opacity: menuContainer.showing ? 1 : 0

                Behavior on opacity {
                    NumberAnimation {
                        duration: Globals.animationTime
                        easing.type: Easing.InOutCubic
                    }
                }
            }
        }
    }
}
