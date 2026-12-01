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
    property int columns: 3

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
        Layout.fillHeight: true
        Layout.fillWidth: true
        clip: true
        GridView {
            id: grid
            Layout.fillHeight: true
            Layout.fillWidth: true
            model: root.appsList
            cellWidth: root.width / root.columns
            cellHeight: cellWidth
            delegate: Item {
                required property var modelData
                width: grid.cellWidth
                height: grid.cellHeight
                HoverArea {
                    id: iconRoot
                    anchors.centerIn: parent
                    implicitWidth: grid.cellWidth - 2 * Globals.spacing
                    implicitHeight: grid.cellWidth - 2 * Globals.spacing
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
                    onClicked: {
                        Quickshell.execDetached(["gtk-launch", modelData.id + ".desktop"]);
                        root.launchApp(modelData.id);
                    }
                }
            }
        }
    }
}
