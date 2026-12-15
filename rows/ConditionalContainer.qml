import QtQuick
import QtQuick.Layouts
import qs

Rectangle {
    id: root

    default property alias content: col.data
    required property bool showing

    color: "transparent"
    width: parent.width
    Layout.preferredHeight: height
    clip: true

    height: showing ? col.implicitHeight : 0
    visible: height > 0

    Behavior on height {
        NumberAnimation {
            duration: Globals.animationTime
            easing.type: Easing.InOutCubic
        }
    }

    ColumnLayout {
        id: col
        width: parent.width
    }
}
