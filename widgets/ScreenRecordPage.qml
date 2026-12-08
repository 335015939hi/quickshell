//ScreenRecordPage.qml
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs
import qs.rows as Rows
import qs.services

PageView {
    id: root
    title: "Screen recording"
    component: Component {
        ScrollView {
            id: scrollView
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: availableWidth
            ColumnLayout {
                width: scrollView.availableWidth
                spacing: Globals.spacing

                Rows.Row {
                    Layout.fillWidth: true
                    Icon {
                        icon: ScreenRecordService.active ? "camera-on" : "camera-off"
                    }
                    CrossFadeText {
                        text: ScreenRecordService.active ? "Recording active" : "Start recording"
                        color: Matugen.on_surface
                    }
                    Item {
                        Layout.fillWidth: true
                    }
                    onClicked: {
                        if (ScreenRecordService.active) {
                            ScreenRecordService.stop();
                        } else {
                            ScreenRecordService.start();
                        }
                    }
                }
                Rows.Seperator {}

                Text {
                    text: "Capture outputs"
                    color: Matugen.on_surface
                }
                Rows.Seperator {}

                Rows.Switch {
                    id: usePortalRow
                    Layout.fillWidth: true
                    text: "Select with portal"
                    checked: ScreenRecordService.usePortal
                    onToggle: {
                        ScreenRecordService.usePortal = !ScreenRecordService.usePortal;
                    }
                }

                Repeater {
                    model: ScreenRecordService.outputDevices
                    delegate: Rows.Switch {
                        required property string name
                        required property int index
                        required property bool enabled
                        readonly property bool selected: enabled

                        Layout.fillWidth: true
                        width: parent.width - 2 * Globals.spacing
                        text: name
                        checked: selected
                        disabled: ScreenRecordService.usePortal
                        onToggle: {
                            if (!ScreenRecordService.usePortal)
                                ScreenRecordService.outputDevices.setProperty(index, "enabled", !selected);
                        }
                    }
                }

                Text {
                    text: "Capture audio"
                    color: Matugen.on_surface
                }
                Rectangle {
                    width: parent.width
                    height: 1
                    color: Matugen.primary
                }
                Repeater {
                    model: ScreenRecordService.audioDevices
                    delegate: Rows.Switch {
                        required property string name
                        required property int index
                        required property bool enabled
                        Layout.fillWidth: true
                        text: name
                        checked: enabled
                        onToggle: {
                            ScreenRecordService.audioDevices.setProperty(index, "enabled", !enabled);
                        }
                    }
                }
            }
        }
    }
}
