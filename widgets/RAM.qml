import qs
import Quickshell
import QtQuick
import QtQuick.Layouts

HoverArea {
    id: root
    implicitWidth: width
    implicitHeight: height
    ColumnLayout {
        id: column
        anchors.fill: parent
        spacing: Globals.spacing
        RowLayout {
            Item {
                Layout.fillWidth: true
            }
            Text {
                text: "RAM"
                color: Matugen.on_surface
            }
            Item {
                Layout.fillWidth: true
            }
        }
        ProgressBar {
            Layout.fillHeight: true
            Layout.fillWidth: true
            progress: Globals.memoryUsageGiB
            start: 0
            end: Globals.memoryMaxGiB
            text: Math.round(100 * Globals.memoryUsageGiB) / 100 + "/" + Math.round(100 * Globals.memoryMaxGiB) / 100 + "GiB"
            borderShowing: root.containsMouse
        }
    }
    Component.onCompleted: {
        Globals.memoryPolling++;
    }
    Component.onDestruction: {
        Globals.memoryPolling--;
    }
}
