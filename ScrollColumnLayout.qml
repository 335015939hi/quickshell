//ScrollColumnLayout.qml
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs

ScrollView {
    id: root
    contentWidth: availableWidth
    contentHeight: content.implicitHeight

    ScrollBar.vertical.policy: ScrollBar.AsNeeded
    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

    default property alias content: column.data
    spacing: Globals.spacing

    ColumnLayout {
        id: column
        width: parent.width
        spacing: Globals.spacing
    }
}
