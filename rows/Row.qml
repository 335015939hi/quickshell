import QtQuick.Layouts
import qs

HoverArea {
    id: root

    default property alias content: row.data
    property alias spacing: row.spacing

    height: row.height + 2 * Globals.spacing
    Layout.preferredHeight: height
    Layout.fillWidth: true

    RowLayout {
        id: row
        spacing: Globals.spacing
        width: parent.width - 2 * Globals.spacing
        anchors.centerIn: parent
    }
}
