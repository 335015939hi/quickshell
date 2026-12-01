import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets

HoverArea {
    id: root

    property alias icon: icon.icon
    property alias source: icon.source
    property alias text: iconText.text
    property color textColor: Matugen.on_surface
    property string command: ""

    property alias tint: icon.color

    property alias iconSize: icon.size
    property alias size: icon.size
    property int textPixelSize: iconSize / 2
    property int buttonMargins: 16
    property int cornerRadius: 8

    property alias content: row.data

    implicitWidth: iconSize + iconText.implicitWidth + buttonMargins
    implicitHeight: Math.max(iconText.implicitHeight, iconSize) + buttonMargins

    Row {
        id: row
        anchors.centerIn: parent
        Icon {
            id: icon
            anchors.verticalCenter: parent.verticalCenter
        }

        Text {
            id: iconText
            anchors.verticalCenter: parent.verticalCenter
            font.pixelSize: root.textPixelSize
            color: root.textColor
        }
    }

    onClicked: {
        if (root.command !== "")
            Quickshell.execDetached(["/bin/sh", "-c", root.command]);
    }
}
