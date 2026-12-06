//CPU.qml
import Quickshell
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs
import qs.services

ColumnLayout {
    id: root
    //average, per-core, per-core-vertical, graph, per-core-graph
    property int styleIndex: 2
    readonly property string style: root.availableStyles[root.styleIndex]
    property var availableStyles: ["average", "per-core", "per-core-vertical", "graph", "per-core-graph"]
    spacing: 0

    onStyleChanged: {
        stack.refresh();
    }

    property int _update: 0
    Connections {
        target: CPUService
        function onUpdate() {
            root._update++;
        }
    }

    HoverArea {
        Layout.fillWidth: true
        height: titleRow.height + 2 * Globals.spacing
        Text {
            id: titleRow
            anchors.centerIn: parent
            text: "CPU"
            color: Matugen.on_surface
        }
    }
    HoverArea {
        id: dataRoot
        Layout.fillWidth: true
        Layout.fillHeight: true

        StackView {
            id: stack
            height: dataRoot.height - 2 * Globals.spacing
            width: dataRoot.width - 2 * Globals.spacing
            anchors.centerIn: parent
            clip: true

            function refresh() {
                let s = getStyle();
                if (s) {
                    replaceCurrentItem(s);
                }
            }

            function getStyle() {
                switch (root.style) {
                case "average":
                    return styleAverage;
                case "per-core":
                    return stylePerCore;
                case "per-core-vertical":
                    return stylePerCoreVertical;
                case "graph":
                    return styleGraph;
                case "per-core-graph":
                    return stylePerCoreGraph;
                default:
                    return null;
                }
            }
        }

        Component {
            id: styleAverage
            RowLayout {
                ProgressBar {
                    Layout.fillHeight: true
                    Layout.fillWidth: true
                    progress: 0 * root._update + CPUService.usage[0]
                    start: 0
                    end: 10000
                    borderShowing: dataRoot.containsMouse
                }
            }
        }
        Component {
            id: stylePerCore
            ColumnLayout {
                Layout.fillHeight: true
                Layout.fillWidth: true
                Repeater {
                    model: CPUService.coreCount
                    ProgressBar {
                        required property int index
                        Layout.fillHeight: true
                        Layout.fillWidth: true
                        progress: 0 * root._update + CPUService.usagePerCore[index][0]
                        start: 0
                        end: 10000
                        borderShowing: dataRoot.containsMouse
                    }
                }
            }
        }
        Component {
            id: stylePerCoreVertical
            RowLayout {
                Layout.fillHeight: true
                Layout.fillWidth: true
                Repeater {
                    model: CPUService.coreCount
                    ProgressBar {
                        required property int index
                        Layout.fillHeight: true
                        Layout.fillWidth: true
                        progress: 0 * root._update + CPUService.usagePerCore[index][0]
                        start: 0
                        end: 10000
                        borderShowing: dataRoot.containsMouse
                    }
                }
            }
        }

        Component {
            id: styleGraph
            Graph {
                Layout.fillHeight: true
                Layout.fillWidth: true
                series: {
                    root._update;
                    return [CPUService.usage];
                }
                minValue: 0
                maxValue: 10000
                labelScale: 1 / 100
                unit: "%"
            }
        }
        Component {
            id: stylePerCoreGraph
            Graph {
                id: perCoreGraph
                Layout.fillHeight: true
                Layout.fillWidth: true
                series: CPUService.usagePerCore
                minValue: 0
                maxValue: 10000
                labelScale: 1 / 100
                unit: "%"
                fillColors: Array.from({
                    length: CPUService.coreCount
                }, (_, i) => {
                    console.log(i);
                    return Globals.rotateHue(Matugen.primary_a, (i - (CPUService.coreCount / 2)) * 5);
                })
                lineColors: Array.from({
                    length: CPUService.coreCount
                }, (_, i) => {
                    return Globals.rotateHue(Matugen.primary, (i - (CPUService.coreCount / 2)) * 5);
                })

                Connections {
                    target: CPUService
                    function onUpdate() {
                        perCoreGraph.refresh();
                    }
                }
            }
        }

        onClicked: {
            styleIndex = (styleIndex + 1) % availableStyles.length;
        }
    }
    Component.onCompleted: {
        CPUService.polling++;
    }
    Component.onDestruction: {
        CPUService.polling--;
    }
}
