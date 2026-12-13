import Quickshell
import QtQuick
import QtQuick.Layouts
import qs
import qs.services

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
            progress: RAMService.usage ? (0 * _update + RAMService.usage[0]) : 0
            start: 0
            end: RAMService.max > 0 ? RAMService.max : 1
            text: RAMService.usage && RAMService.max > 0
                  ? (0 * _update + Math.round(100 * RAMService.usage[0] / 1024 / 1024) / 100) + "/" + Math.round(100 * RAMService.max / 1024 / 1024) / 100 + "GiB"
                  : "—"
            borderShowing: root.containsMouse
        }
    }

    property int _update: 0

    Connections {
        target: RAMService
        function onUpdate() {
            _update++;
        }
    }

    Component.onCompleted: {
        RAMService.polling++;
    }
    Component.onDestruction: {
        RAMService.polling--;
    }
}
