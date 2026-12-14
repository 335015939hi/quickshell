import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import qs
import qs.widgets.private as Private

ColumnLayout {
    id: root
    required property var workspace

    property string hoveringOverString: ""
    signal entered
    signal exited

    spacing: 8

    Text {
        id: wsName
        Layout.alignment: Qt.AlignHCenter
        text: workspace.name
        color: Matugen.on_surface
    }

    HoverArea {
        id: hover
        //height: parent.height - wsName.height - 2 * Globals.spacing
        Layout.fillHeight: true
        Layout.preferredWidth: workspace.monitor.width * height / workspace.monitor.height

        onEntered: {
            root.hoveringOverString = Qt.binding(() => {
                if (apps.window)
                    return "Workspace " + workspace.name + ": " + apps.window.title;
                return "Workspace " + workspace.name;
            });
            root.entered();
        }
        onExited: {
            root.hoveringOverString = "";
            root.exited();
        }

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: "transparent"
            border.width: 2
            border.color: workspace.focused ? Matugen.primary : Matugen.outline
            Behavior on border.color {
                ColorAnimation {
                    duration: Globals.animationTime
                    easing.type: Easing.InOutCubic
                }
            }
        }

        Flow {
            anchors.centerIn: parent
            width: parent.width - 2 * Globals.spacing
            height: parent.height - 2 * Globals.spacing
            Private.Windows {
                id: apps
                windows: workspace.toplevels
                onClicked: {
                    const address = window.address;
                    if (!address)
                        return;
                    if (workspace.focused) {
                        Hyprland.dispatch(`hl.dsp.window.move({
                        workspace = 'special:special',
                        window = 'address:0x${address}',
                        follow = false
                    })`);
                    } else {
                        Hyprland.dispatch(`hl.dsp.focus({ window = 'address:0x${address}' })`);
                    }
                }
            }
        }

        onClicked: workspace.activate()
    }
}
