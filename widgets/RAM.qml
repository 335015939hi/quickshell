import Quickshell
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs
import qs.rows as Rows
import qs.services

ColumnLayout {
    id: root

    property int styleIndex: 0
    property var availableStyles: ["bar", "graph"]
    property var pageStack: null

    readonly property string style: root.availableStyles[root.styleIndex]
    property int _update: 0

    onStyleChanged: {
        stack.refresh();
    }
    Connections {
        target: RAMService
        function onUpdate() {
            _update++;
        }
    }
    Component.onCompleted: {
        RAMService.polling++;
        stack.push(root.getStyle());
    }
    Component.onDestruction: {
        RAMService.polling--;
    }

    Rows.Row {
        focusPolicy: Qt.StrongFocus
        Text {
            text: "Memory"
            color: Matugen.on_surface
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
        }

        onClicked: mouse => {
            if (mouse)
                focus = false;
        }
    }
    HoverArea {
        id: droot
        Layout.fillWidth: true
        Layout.fillHeight: true
        focusPolicy: Qt.StrongFocus
        StackView {
            id: stack
            height: droot.height - 2 * Globals.spacing
            width: droot.width - 2 * Globals.spacing
            anchors.centerIn: parent
            clip: true

            function refresh() {
                let s = root.getStyle();
                if (s) {
                    replaceCurrentItem(s);
                }
            }
        }

        onClicked: mouse => {
            if (mouse) {
                focus = false;
            }
            root.styleIndex = (root.styleIndex + 1) % root.availableStyles.length;
        }
    }

    function getStyle() {
        switch (root.style) {
        case "bar":
            return styleBar;
        case "graph":
            return styleGraph;
        default:
            return null;
        }
    }

    Component {
        id: styleBar
        RowLayout {
            ProgressBar {
                Layout.fillHeight: true
                Layout.fillWidth: true
                readonly property int _progress: RAMService.usage ? (0 * _update + RAMService.usage[0]) : 0
                progress: _progress
                start: 0
                end: RAMService.max > 0 ? RAMService.max : 1
                text: RAMService.usage && RAMService.max > 0 ? (0 * _update + Math.round(100 * RAMService.usage[0] / 1024 / 1024) / 100) + "/" + Math.round(100 * RAMService.max / 1024 / 1024) / 100 + "GiB" : "—"
                Behavior on progress {
                    NumberAnimation {
                        duration: Globals.animationTime
                        easing.type: Easing.InOutCubic
                    }
                }
            }
        }
    }

    Component {
        id: styleGraph
        Graph {
            series: {
                root._update;
                return [RAMService.usage];
            }
            minValue: 0
            maxValue: RAMService.max > 0 ? RAMService.max : 1
            labelScale: 1 / 1024 / 1024
            unit: "GiB"
        }
    }
}

/*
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
  }*/
