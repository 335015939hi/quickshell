import QtQuick
import QtQuick.Controls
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
        color: workspace.focused ? Matugen.primary : Matugen.outline
        Behavior on color {
            ColorAnimation {
                duration: Globals.animationTime
                easing.type: Easing.InOutCubic
            }
        }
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

        ScrollView {
            id: windowView

            anchors.fill: parent
            anchors.margins: Globals.spacing

            clip: true

            contentWidth: availableWidth
            contentHeight: grid.height

            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ScrollBar.vertical.policy: grid.height > windowView.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff

            GridLayout {
                id: grid

                width: windowView.availableWidth

                columnSpacing: Globals.spacing / 2
                rowSpacing: Globals.spacing / 2

                // Maximum columns while respecting the minimum cell width.
                readonly property int maxColumns: Math.max(1, Math.floor((width + columnSpacing) / (apps.minimumCell + columnSpacing)))

                // Prefer approximately square cells.
                columns: apps.count > 0 ? Math.max(1, Math.min(apps.count, maxColumns, Math.ceil(Math.sqrt(apps.count * width / Math.max(1, windowView.height))))) : 1

                readonly property int rowCount: apps.count > 0 ? Math.ceil(apps.count / columns) : 0

                readonly property real cellWidth: (width - (columns - 1) * columnSpacing) / columns
                readonly property real cellHeight: rowCount > 0 ? (height - (rowCount - 1) * rowSpacing) / rowCount : 0

                // Grow to fill the viewport, but never shrink below
                // the minimum height required by the rows.
                height: Math.max(hover.height - 2 * Globals.spacing, rowCount * apps.minimumCell + Math.max(0, rowCount - 1) * rowSpacing)

                Private.Windows {
                    id: apps

                    windows: workspace.toplevels
                    cellSize: Math.min(grid.cellWidth, grid.cellHeight)

                    iconSize: Math.max(16, Math.min(48, Math.min(grid.cellWidth, grid.cellHeight) * 0.45))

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
        }
        onClicked: workspace.activate()
    }
}
