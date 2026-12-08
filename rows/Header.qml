import QtQuick
import QtQuick.Layouts
import qs
import qs.rows as Rows

ColumnLayout {
    id: root
    property alias text: _text.text
    property alias color: _text.color
    default property alias content: row.data
    FontMetrics {
        id: _font
    }
    spacing: Globals.spacing
    RowLayout {
        id: row
        Layout.fillWidth: true
        Text {
            id: _text
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignBottom
            color: Matugen.on_surface
            font.pixelSize: _font.font.pixelSize * 1.2
        }
    }
    Rows.Seperator {
        width: root.parent.width
    }
}
