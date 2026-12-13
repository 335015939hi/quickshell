import QtQuick.Layouts
import qs

HoverArea {
    id: root

    // This is a layout/click target that wraps child controls. Let the
    // contained controls participate in the focus chain instead of adding
    // an otherwise redundant tab stop for the row itself.
    focusPolicy: Qt.NoFocus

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
