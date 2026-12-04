import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell.Io
import Quickshell.Services.UPower
import qs
import qs.services

PageView {
    id: root
    title: "Battery & Power"
    component: Component {
        id: batteryPage
        ColumnLayout {
            id: pageRoot
            spacing: Globals.spacing
            ProgressBar {
                Layout.fillWidth: true
                height: Math.max(50, width / 3)
                progress: BatteryService.percentage * 100
            }
            RowLayout {
                spacing: Globals.spacing
                IconButton {
                    Layout.fillWidth: true
                    Layout.preferredHeight: width / 2
                    implicitWidth: width
                    implicitHeight: height
                    iconSize: Math.min(height, width)
                    icon: "battery-profile-powersave"
                    Rectangle {
                        anchors.fill: parent
                        color: "transparent"
                        radius: parent.radius
                        border.width: 1
                        border.color: Matugen.primary
                        opacity: PowerProfiles.profile == PowerProfiles.PowerSaver ? 1 : 0
                        Behavior on opacity {
                            NumberAnimation {
                                duration: Globals.animationTime
                                easing.type: Easing.InOutCubic
                            }
                        }
                    }
                    onClicked: {
                        PowerProfiles.profile = PowerProfiles.PowerSaver;
                    }
                }
                IconButton {
                    Layout.fillWidth: true
                    Layout.preferredHeight: width / 2
                    implicitWidth: width
                    implicitHeight: height
                    iconSize: Math.min(height, width)
                    icon: "battery-profile-balanced"
                    Rectangle {
                        anchors.fill: parent
                        color: "transparent"
                        radius: parent.radius
                        border.width: 1
                        border.color: Matugen.primary
                        opacity: PowerProfiles.profile == PowerProfiles.Balanced ? 1 : 0
                        Behavior on opacity {
                            NumberAnimation {
                                duration: Globals.animationTime
                                easing.type: Easing.InOutCubic
                            }
                        }
                    }
                    onClicked: {
                        PowerProfiles.profile = PowerProfiles.Balanced;
                    }
                }
                IconButton {
                    Layout.fillWidth: true
                    Layout.preferredHeight: width / 2
                    implicitWidth: width
                    implicitHeight: height
                    iconSize: Math.min(height, width)
                    icon: "battery-profile-performance"
                    Rectangle {
                        anchors.fill: parent
                        color: "transparent"
                        radius: parent.radius
                        border.width: 1
                        border.color: Matugen.primary
                        opacity: PowerProfiles.profile == PowerProfiles.Performance ? 1 : 0
                        Behavior on opacity {
                            NumberAnimation {
                                duration: Globals.animationTime
                                easing.type: Easing.InOutCubic
                            }
                        }
                    }
                    onClicked: {
                        PowerProfiles.profile = PowerProfiles.Performance;
                    }
                }
            }
            Brightness {
                Layout.fillWidth: true
            }
            HoverArea {
                implicitWidth: pageRoot.width
                implicitHeight: resetBrightnessRow.height + 2 * Globals.spacing
                RowLayout {
                    id: resetBrightnessRow
                    width: pageRoot.width - 2 * Globals.spacing
                    anchors.centerIn: parent
                    Text {
                        Layout.fillWidth: true
                        text: "Stop brightness change when switching profiles"
                        color: Matugen.on_surface
                    }

                    ToggleSwitch {
                        checked: Globals.brightnessResetOnProfileChange
                        onCheck: function () {
                            Globals.brightnessResetOnProfileChange = !Globals.brightnessResetOnProfileChange;
                        }
                    }
                }
                onClicked: {
                    Globals.brightnessResetOnProfileChange = !Globals.brightnessResetOnProfileChange;
                }
            }

            //machine specific code
            //system76 charging thresholds
            Text {
                text: "Charging thresholds (" + BatteryService.chargeThresholdStart + "-" + BatteryService.chargeThresholdEnd + "%)"
                color: Matugen.on_surface
            }
            Rectangle {
                height: 1
                color: Matugen.primary
                Layout.fillWidth: true
            }
            RowLayout {
                Layout.fillWidth: true
                height: 20
                Text {
                    text: "Start"
                    color: Matugen.on_surface
                }
                Slider {
                    progress: BatteryService.chargeThresholdStart
                    Layout.fillWidth: true
                    height: 20
                    changeValue: function (v) {
                        system76ChargeThresholds.start = v;
                        system76ChargeThresholds.end = BatteryService.chargeThresholdEnd;
                        system76ChargeThresholds.running = true;
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "End"
                    color: Matugen.on_surface
                }
                Slider {
                    progress: BatteryService.chargeThresholdEnd
                    Layout.fillWidth: true
                    height: 20
                    changeValue: function (v) {
                        system76ChargeThresholds.end = v;
                        system76ChargeThresholds.start = BatteryService.chargeThresholdStart;
                        system76ChargeThresholds.running = true;
                    }
                }
            }

            Item {
                Layout.fillHeight: true
            }
            Connections {
                target: PowerProfiles

                function onProfileChanged() {
                    getNewBrightness.running = true;
                }
            }
            Timer {
                id: getNewBrightness
                interval: 10
                running: false
                repeat: false
                onTriggered: {
                    if (Globals.brightnessResetOnProfileChange) {
                        console.log(Globals.brightnessValue);
                        brightnessResetProc.running = true;
                    } else {
                        Globals.brightnessChanged = true;
                    }
                }
            }
            Process {
                id: brightnessResetProc
                command: ["qs", "ipc", "call", "brightness", "set", Globals.brightnessValue + "%"]
                running: false
            }

            //machine specific code: system76 charge thresholds
            Process {
                id: system76ChargeThresholds
                property int start
                property int end
                command: ["qs", "ipc", "call", "charge-thresholds", "set", start + "", end + ""]
                running: false
            }

            StackView.onActivating: {
                if (root.pageTitle) {
                    root.pageTitle.text = "Battery";
                }
            }
        }
    }
}
