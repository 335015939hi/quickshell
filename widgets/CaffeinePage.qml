import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs
import qs.services

PageView {
    id: root
    title: "Caffeine"
    component: Component {
        ColumnLayout {
            id: lroot
            // Layout.fillHeight: true
            Layout.fillWidth: true
            HoverArea {
                width: lidSwitchRow.width + 2 * Globals.spacing
                height: lidSwitchRow.height + 2 * Globals.spacing
                RowLayout {
                    id: lidSwitchRow
                    width: lroot.width - 2 * Globals.spacing
                    anchors.centerIn: parent
                    Text {
                        text: "Block laptop lid behavior"
                        color: Matugen.on_surface
                        Layout.fillWidth: true
                    }
                    ToggleSwitch {
                        checked: CaffeineService.blockLidSwitch
                        onCheck: function () {
                            CaffeineService.blockLidSwitch = !CaffeineService.blockLidSwitch;
                        }
                    }
                }
                onClicked: function () {
                    CaffeineService.blockLidSwitch = !CaffeineService.blockLidSwitch;
                }
            }
            HoverArea {
                width: sleepRow.width + 2 * Globals.spacing
                height: sleepRow.height + 2 * Globals.spacing
                RowLayout {
                    id: sleepRow
                    width: lroot.width - 2 * Globals.spacing
                    anchors.centerIn: parent
                    Text {
                        text: "Block sleep"
                        color: Matugen.on_surface
                        Layout.fillWidth: true
                    }
                    ToggleSwitch {
                        checked: CaffeineService.blockSleep
                        onCheck: function () {
                            CaffeineService.blockSleep = !CaffeineService.blockSleep;
                        }
                    }
                }
                onClicked: function () {
                    CaffeineService.blockSleep = !CaffeineService.blockSleep;
                }
            }
            HoverArea {
                width: idleRow.width + 2 * Globals.spacing
                height: idleRow.height + 2 * Globals.spacing
                RowLayout {
                    id: idleRow
                    width: lroot.width - 2 * Globals.spacing
                    anchors.centerIn: parent
                    Text {
                        text: "Block idle"
                        color: Matugen.on_surface
                        Layout.fillWidth: true
                    }
                    ToggleSwitch {
                        checked: CaffeineService.blockIdle
                        onCheck: function () {
                            CaffeineService.blockIdle = !CaffeineService.blockIdle;
                        }
                    }
                }
                onClicked: function () {
                    CaffeineService.blockIdle = !CaffeineService.blockIdle;
                }
            }
            Item {
                Layout.fillHeight: true
            }
        }
    }
}
