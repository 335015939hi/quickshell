import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs
import qs.widgets
import qs.services

Scope {
    id: root

    Variants {
        id: monitorWindows
        model: Quickshell.screens

        PanelWindow {
            id: monitorWindow

            required property var modelData
            readonly property string monitorName: modelData.name

            screen: modelData

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            WlrLayershell.namespace: "qs-wallpaper-" + monitorName

            focusable: false
            exclusionMode: ExclusionMode.Ignore
            color: "black"

            Wallpaper {
                anchors.fill: parent
            }
        }
    }
}
