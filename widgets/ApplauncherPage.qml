import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Widgets
import Quickshell.Io
import qs

ColumnLayout {
    id: root
    property int columns: 4

    signal launchApp(string id)

    ScriptModel {
        id: sortedApps

        values: [...DesktopEntries.applications.values].sort((a, b) => a.name.localeCompare(b.name))
    }

    property var appsList: sortedApps.values

    InputBox {
        id: searchBox
        width: parent.implicitWidth
        Layout.fillWidth: true
        height: 50
        placeholderText: "Search"
    }
    ScrollView {
        id: scrollView
        Layout.fillHeight: true
        Layout.fillWidth: true
        contentWidth: availableWidth
        contentHeight: appFlow.childrenRect.height
        clip: true
        Flow {
            id: appFlow
            width: scrollView.availableWidth

            // Calculate tile width to fit exactly `columns` tiles.
            property real tileWidth: Math.max(0, (width - spacing * (root.columns - 1)) / Math.max(1, root.columns))
            spacing: Globals.spacing

            Repeater {
                id: grid
                Layout.fillHeight: true
                Layout.fillWidth: true
                model: root.appsList
                //cellWidth: root.width / root.columns
                //cellHeight: cellWidth
                delegate: Item {
                    required property var modelData
                    width: appFlow.tileWidth
                    height: width

                    HoverArea {
                        id: iconRoot
                        anchors.fill: parent
                        Column {
                            anchors.fill: parent
                            Icon {
                                height: iconRoot.height - appText.height
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: height
                                icon: modelData.icon
                            }
                            Text {
                                id: appText
                                width: parent.width
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData.name
                                color: Matugen.on_surface
                                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                                horizontalAlignment: Text.AlignHCenter
                            }
                        }
                        //border
                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            color: "transparent"
                            border.width: 1
                            border.color: Matugen.primary
                            opacity: parent.containsMouse ? 1 : 0
                            Behavior on opacity {
                                NumberAnimation {
                                    duration: Globals.animationTime
                                    easing.type: Easing.InOutCubic
                                }
                            }
                        }
                        onClicked: {
                            Quickshell.execDetached(["gtk-launch", modelData.id + ".desktop"]);
                            root.launchApp(modelData.id);
                        }
                    }
                }
            }
        }
    }
}
