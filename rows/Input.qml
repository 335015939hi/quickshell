//Input.qml
import QtQuick.Layouts
import QtQuick
import qs
import qs.rows as Rows

Rows.Row {
    id: root

    property alias text: box.text
    property alias label: _label.text
    property alias labelColor: _label.color
    property string icon: ""

    signal accepted

    Loader {
        active: root.icon != ""
        sourceComponent: Icon {
            id: _icon
            icon: root.icon
        }
    }
    Text {
        id: _label
        color: Matugen.on_surface
    }
    InputBox {
        id: box
        Layout.fillWidth: true
        height: _label.height + 2 * Globals.spacing
        onAccepted: {
            root.accepted();
        }
    }

    onClicked: {
        box.forceActiveFocus();
    }
}
