import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Hyprland
import qs
import qs.widgets.private as Private

HoverArea {
    id: root
    required property var workspace

    property string hoveringOverString: ""

    signal workspaceActivated
    signal windowActivated

    //width: border.width
    width: workspace.monitor.width * height / workspace.monitor.height

    onEntered: {
        root.hoveringOverString = Qt.binding(() => {
            if (apps.window)
                return "Workspace " + workspace.name + ": " + apps.window.title;
            return "Workspace " + workspace.name;
        });
    }
    onExited: {
        root.hoveringOverString = "";
    }
    onClicked: root._click()
    function _click() {
        console.log("askdjhaskjhdka");
        workspace.activate();
        root.workspaceActivated();
    }

    Rectangle {
        id: border
        anchors.fill: parent
        radius: root.radius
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

    ColumnLayout {
        id: column

        anchors.centerIn: parent
        width: parent.width - 2 * Globals.spacing
        height: parent.height - 2 * Globals.spacing

        spacing: Globals.spacing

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

        ScrollView {
            id: windowView
            Layout.fillWidth: true
            Layout.fillHeight: true

            clip: true

            contentWidth: availableWidth

            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ScrollBar.vertical.policy: grid.height > windowView.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
            Item {
                width: windowView.availableWidth
                height: grid.height
                implicitWidth: width
                implicitHeight: height
                MouseArea {
                    anchors.fill: parent
                    z: -1

                    onClicked: root._click()
                }

                GridLayout {
                    id: grid

                    width: windowView.availableWidth

                    columnSpacing: 0// Globals.spacing / 2
                    rowSpacing: 0//Globals.spacing / 2

                    // Maximum columns while respecting the minimum cell width.
                    readonly property int maxColumns: Math.max(1, Math.floor((width + columnSpacing) / (apps.minimumCell + columnSpacing)))

                    // Prefer approximately square cells.
                    columns: apps.count > 0 ? Math.max(1, Math.min(apps.count, maxColumns, Math.ceil(Math.sqrt(apps.count * width / Math.max(1, windowView.height))))) : 1

                    readonly property int rowCount: apps.count > 0 ? Math.ceil(apps.count / columns) : 0

                    readonly property real cellWidth: (width - (columns - 1) * columnSpacing) / columns
                    readonly property real cellHeight: rowCount > 0 ? (height - (rowCount - 1) * rowSpacing) / rowCount : 0

                    // Grow to fill the viewport, but never shrink below
                    // the minimum height required by the rows.
                    height: Math.max(windowView.height - 2 * Globals.spacing, rowCount * apps.minimumCell + Math.max(0, rowCount - 1) * rowSpacing)

                    Private.Windows {
                        id: apps

                        windows: Hyprland.toplevels
                        workspace: workspace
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
                                root.windowActivated();
                            }
                        }
                    }
                }
            }
        }
    }
}
