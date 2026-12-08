import QtQuick.Layouts
import qs

HoverArea {
    id: root

    default property alias content: row.data

    height: row.height + 2 * Globals.spacing

    RowLayout {
        id: row
        width: parent.width - 2 * Globals.spacing
        anchors.centerIn: parent
    }
}
