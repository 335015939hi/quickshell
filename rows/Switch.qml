import QtQuick.Layouts
import QtQuick
import qs
import qs.rows as Rows

Rows.Row {
    id: root

    property alias text: _text.text
    property alias textColor: _text.color
    property alias checked: _switch.checked
    property alias disabled: _switch.disabled
    property string icon: ""

    signal toggle

    Loader {
        active: root.icon != ""
        sourceComponent: Icon {
            id: _icon
            icon: root.icon
        }
    }
    Text {
        id: _text
        color: Matugen.on_surface
        Layout.fillWidth: true
    }
    ToggleSwitch {
        id: _switch
        onCheck: function () {
            root.toggle();
        }
        showBorder: !root.disabled && root.containsMouse
    }

    onClicked: {
        root.toggle();
    }
}
