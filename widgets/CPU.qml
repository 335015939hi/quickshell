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

    property var pageStack: null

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
        id: titleRowHoverArea
        Layout.fillWidth: true
        height: titleRow.height + 2 * Globals.spacing
        enabled: pageStack !== null
        focusPolicy: Qt.StrongFocus
        onClicked: {
            if (root.pageStack) {
                root.pageStack.pushPageView(configPage);
            }
        }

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

        onClicked: mouse => {
            if (mouse)
                focus = false;
            styleIndex = (styleIndex + 1) % availableStyles.length;
        }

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
                    readonly property int _progress: 0 * root._update + (CPUService.usage ? CPUService.usage[0] : 0)
                    progress: _progress
                    text: (_progress / 100) + "%"
                    start: 0
                    end: 10000
                    borderShowing: dataRoot.containsMouse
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
            id: stylePerCore
            ColumnLayout {
                Repeater {
                    model: CPUService.coreCount
                    ProgressBar {
                        required property int index
                        Layout.fillHeight: true
                        Layout.fillWidth: true
                        readonly property int _progress: 0 * root._update + CPUService.usagePerCore[index][0]
                        progress: _progress
                        text: (_progress / 100) + "%"
                        start: 0
                        end: 10000
                        borderShowing: dataRoot.containsMouse
                        Behavior on progress {
                            NumberAnimation {
                                duration: Globals.animationTime
                                easing.type: Easing.InOutCubic
                            }
                        }
                    }
                }
            }
        }
        Component {
            id: stylePerCoreVertical
            RowLayout {
                Repeater {
                    model: CPUService.coreCount
                    ProgressBar {
                        required property int index
                        Layout.fillHeight: true
                        Layout.fillWidth: true
                        readonly property int _progress: 0 * root._update + CPUService.usagePerCore[index][0]
                        progress: _progress
                        text: (_progress / 100) + "%"
                        start: 0
                        end: 10000
                        borderShowing: dataRoot.containsMouse
                        Behavior on progress {
                            NumberAnimation {
                                duration: Globals.animationTime
                                easing.type: Easing.InOutCubic
                            }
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
            Flow {
                id: flow
                spacing: Globals.spacing
                property int columns: {
                    const c = CPUService.coreCount;
                    if (c === 0)
                        return 0;
                    const col = Math.round(Math.sqrt(c * width / height));
                    const row = Math.round(Math.sqrt(c * height / width));

                    //console.log("col=" + col + " row=" + row + " height/row=" + (height / row) + " width/col=" + (width / col));
                    if (height / row > width / col) {
                        return col;
                    } else {
                        return Math.ceil(c / row);
                    }
                }
                Repeater {
                    model: CPUService.coreCount
                    delegate: Graph {
                        required property var index
                        width: flow.width / flow.columns - Globals.spacing
                        height: flow.height / Math.ceil(CPUService.coreCount / flow.columns) - Globals.spacing
                        labelEnabled: index % flow.columns === 0

                        series: {
                            root._update;
                            return [CPUService.usagePerCore[index]];
                        }
                        minValue: 0
                        maxValue: 10000
                        labelScale: 1 / 100
                        unit: "%"
                    }
                }
            }
        }
    }
    Component.onCompleted: {
        stack.refresh();
        CPUService.polling++;
    }
    Component.onDestruction: {
        CPUService.polling--;
    }

    CPUConfigPage {
        id: configPage
    }
}
