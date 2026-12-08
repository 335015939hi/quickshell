import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Bluetooth
import qs
import qs.rows as Rows
import qs.widgets
import qs.services

PageView {
    id: root
    title: "Bluetooth"

    component BtDevice: Rows.Row {
        required property var modelData
        Icon {
            id: btIcon
            icon: modelData.icon || "bluetooth"
        }
        Text {
            text: modelData.name || modelData.deviceName
            color: Matugen.on_surface
            Layout.fillWidth: true
        }
        BusyIndicator {
            width: btIcon.height
            height: btIcon.width
            running: modelData.state === BluetoothDeviceState.Disconnecting || modelData.state === BluetoothDeviceState.Connecting
            visible: true
        }
        IconButton {
            icon: "delete-symbolic"
            visible: !modelData.pairing && (modelData.paired || modelData.bonded)
            hoverColor: Matugen.primary_a
            tooltip: "Forget"
            onClicked: {
                modelData.forget();
            }
        }
        onClicked: {
            if (modelData.pairing) {
                //modelData.cancelPair();
                return;
            }

            switch (modelData.state) {
            case BluetoothDeviceState.Connected:
                modelData.disconnect();
                break;
            case BluetoothDeviceState.Disconnected:
                if (modelData.paired || modelData.bonded)
                    modelData.connect();
                else
                    modelData.pair();
                break;
            default:
                break;
            }
        }
        tooltip: {
            if (modelData.pairing)
                return "Pairing...";

            switch (modelData.state) {
            case BluetoothDeviceState.Connected:
                return "Disconnect";
            case BluetoothDeviceState.Connecting:
                return "Connecting...";
            case BluetoothDeviceState.Disconnecting:
                return "Disconnecting...";
            case BluetoothDeviceState.Disconnected:
                return modelData.paired || modelData.bonded ? "Connect" : "Pair";
            default:
                return "Unknown";
            }
        }
    }

    component: Component {
        ScrollView {
            id: proot
            clip: true
            contentWidth: availableWidth

            readonly property var connectedDevices: ScriptModel {
                values: BluetoothService.devices.filter(device => device.connected)
            }
            readonly property var pairedDevices: ScriptModel {
                values: BluetoothService.devices.filter(device => !device.connected && (device.paired || device.bonded))
            }
            readonly property var availableDevices: ScriptModel {
                values: BluetoothService.devices.filter(device => !device.connected && !device.bonded && !device.paired)
            }

            ScrollBar.vertical.policy: ScrollBar.AsNeeded
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ColumnLayout {
                width: proot.availableWidth
                spacing: Globals.spacing
                Rows.Switch {
                    Layout.fillWidth: true
                    icon: BluetoothService.icon
                    text: {
                        if (BluetoothService.connectedCount > 0)
                            return BluetoothService.connectedCount + (BluetoothService.connectedCount == 1 ? " device" : " devices") + " connected";
                        return "Bluetooth " + (BluetoothService.enabled ? "enabled" : "disabled");
                    }

                    checked: BluetoothService.enabled
                    onToggle: {
                        BluetoothService.togglePower();
                    }
                }

                Rows.ConditionalContainer {
                    showing: BluetoothService.enabled

                    Rows.ConditionalContainer {
                        showing: proot.connectedDevices.values.length > 0
                        Rows.Header {
                            text: "Connected devices"
                        }
                        Repeater {
                            model: proot.connectedDevices
                            delegate: BtDevice {}
                        }
                    }

                    Rows.ConditionalContainer {
                        showing: proot.pairedDevices.values.length > 0
                        Rows.Header {
                            text: "Paired devices"
                        }
                        Repeater {
                            model: proot.pairedDevices
                            delegate: BtDevice {}
                        }
                    }

                    Rows.Header {
                        text: "Discovered devices"
                        IconButton {
                            icon: BluetoothService.discovering ? "dialog-cancel" : "view-refresh"
                            Layout.alignment: Qt.AlignRight
                            tooltip: BluetoothService.discovering ? "Stop scanning" : "Re-scan Bluetooth devices"
                            onClicked: {
                                if (BluetoothService.discovering) {
                                    BluetoothService.stopScan();
                                } else {
                                    BluetoothService.startScan();
                                }
                            }
                        }
                    }

                    Repeater {
                        model: proot.availableDevices
                        delegate: BtDevice {}
                    }
                }
            }
        }
    }
}
