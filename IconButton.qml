import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets

HoverArea {
    id: root

    property string icon: "system-shutdown"
    property string text: ""
    property color textColor: Matugen.on_surface
    property string command: ""
    property color iconColor: Matugen.on_surface

    property int iconSize: 24
    property int textPixelSize: iconSize / 2
    property int buttonMargins: 16
    property int cornerRadius: 8

    implicitWidth: iconSize + iconText.implicitWidth + buttonMargins
    implicitHeight: Math.max(iconText.implicitHeight, iconSize) + buttonMargins

    Row {
        anchors.centerIn: parent
        IconImage {
            id: icon
            anchors.verticalCenter: parent.verticalCenter

            width: root.iconSize
            height: root.iconSize

            source: Quickshell.iconPath(root.icon)
            MultiEffect {
                anchors.fill: icon
                source: icon
                antialiasing: true

                brightness: 1.0
                colorization: 1.0
                colorizationColor: root.iconColor
            }
        }

        Text {
            id: iconText
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            font.pixelSize: root.textPixelSize
            color: root.textColor
        }
    }

    onClicked: {
        if (root.command !== "")
            Quickshell.execDetached(["/bin/sh", "-c", root.command]);
    }
}
