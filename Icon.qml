import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import Quickshell
import qs

IconImage {
    id: root
    property color color: "transparent"
    property bool enableColor: color != "transparent"
    property string icon: ""
    property int size: 24

    width: size
    height: size

    source: Quickshell.iconPath(icon)
    layer.enabled: enableColor
    layer.effect: MultiEffect {
        colorization: 1.0
        colorizationColor: root.color
    }
}
