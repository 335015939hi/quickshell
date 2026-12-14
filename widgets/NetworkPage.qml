import Quickshell
import QtQuick
import Quickshell.Networking
import Quickshell.Io
import QtQuick.Layouts
import QtQuick.Controls
import qs
import qs.rows as Rows
import qs.services

PageView {
    id: root
    title: "Network"
    component: Component {
        id: controlsRootPage
        ScrollView {
            id: controlsRoot

            contentWidth: availableWidth
            contentHeight: content.implicitHeight

            ScrollBar.vertical.policy: ScrollBar.AsNeeded
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

            readonly property bool hasWifiDevice: Networking.devices.values.some(device => device.type === DeviceType.Wifi)

            Component.onCompleted: {
                setWifiScanning(visible);

                NetworkService.nmcliMonitorOn++;
                NetworkService.refresh();
            }
            Component.onDestruction: {
                setWifiScanning(false);

                NetworkService.nmcliMonitorOn--;
            }

            function setWifiScanning(enabled) {
                const shouldScan = enabled && Networking.wifiEnabled && controlsRoot.visible;
                for (const device of Networking.devices.values) {
                    if (device.type === DeviceType.Wifi)
                        device.scannerEnabled = shouldScan;
                }
            }

            function scanWifiDevices() {
                if (!Networking.wifiEnabled)
                    return;

                // Restart the scanner so the refresh button requests a fresh scan.
                for (const device of Networking.devices.values) {
                    if (device.type === DeviceType.Wifi)
                        device.scannerEnabled = false;
                }
                wifiScanRestartTimer.restart();
            }

            onVisibleChanged: setWifiScanning(visible)

            Timer {
                id: wifiScanRestartTimer
                interval: 250
                repeat: false
                onTriggered: controlsRoot.setWifiScanning(true)
            }

            Connections {
                target: Networking

                function onWifiEnabledChanged() {
                    controlsRoot.setWifiScanning(controlsRoot.visible);
                }
            }

            ColumnLayout {
                id: controls
                width: controlsRoot.availableWidth
                spacing: Globals.spacing
                Rows.Switch {
                    id: wifiToggleSwitch
                    Layout.fillWidth: true
                    icon: checked ? "network-wireless-on" : "network-wireless-off"
                    text: checked ? "Wifi enabled" : "Wifi disabled"
                    checked: Networking.wifiEnabled
                    disabled: !Networking.wifiHardwareEnabled
                    onToggle: {
                        Networking.wifiEnabled = !Networking.wifiEnabled;
                    }
                    Layout.alignment: Qt.AlignRight
                    tooltip: "Toggle WiFi"
                }

                Rows.Row {
                    Layout.fillWidth: true

                    Icon {
                        icon: NetworkService.primaryConnection ? NetworkService.primaryConnection.icon : ""
                    }
                    Item {
                        width: Globals.spacing
                    }

                    Column {
                        Layout.fillWidth: true
                        Row {
                            Text {
                                text: "Network: " + (NetworkService.primaryConnection ? NetworkService.primaryConnection["connection.id"] : "")
                                color: Matugen.on_surface
                            }
                        }
                        Row {
                            Text {
                                color: Matugen.on_surface
                                text: "IPv4: " + (NetworkService.primaryConnection ? NetworkService.primaryConnection["IP4.ADDRESS[1]"] : "")
                            }
                        }
                        Row {
                            Text {
                                color: Matugen.on_surface
                                text: "IPv6: " + (NetworkService.primaryConnection ? NetworkService.primaryConnection["IP6.ADDRESS[1]"] : "")
                            }
                        }
                    }
                }
                Rectangle {
                    width: controls.width
                    height: wifiToggleSwitch.checked ? wifiNetworksView.implicitHeight : 0
                    Layout.preferredHeight: height
                    color: "transparent"
                    clip: true

                    ColumnLayout {
                        id: wifiNetworksView
                        width: parent.width
                        spacing: controls.spacing

                        Rows.Header {
                            text: "WiFi Networks"
                            IconButton {
                                icon: "view-refresh"
                                Layout.alignment: Qt.AlignRight
                                tooltip: "Re-scan WiFi networks"
                                enabled: wifiToggleSwitch.checked && controlsRoot.hasWifiDevice
                                onClicked: controlsRoot.scanWifiDevices()
                            }
                        }

                        Repeater {
                            model: Networking.devices

                            delegate: ListView {
                                id: wifiNetworksList

                                width: parent.width
                                Layout.preferredHeight: contentHeight
                                clip: true
                                spacing: 2
                                model: modelData.type === DeviceType.Wifi ? modelData.networks : null

                                delegate: Rows.Row {
                                    required property var modelData
                                    width: controls.width
                                    Icon {
                                        icon: NetworkService.getWifiSignalIcon(modelData.signalStrength)
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 1

                                        Text {
                                            Layout.fillWidth: true
                                            text: modelData.name.length > 0 ? modelData.name : "Hidden network"
                                            color: Matugen.on_surface
                                            font.pixelSize: 12
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: WifiSecurityType.toString(modelData.security) + " · " + Math.round(modelData.signalStrength * 100) + "%" + (modelData.known ? " · Saved" : "") + (modelData.connected ? " · Connected" : "")
                                            color: Matugen.on_surface_variant
                                            font.pixelSize: 10
                                            elide: Text.ElideRight
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Behavior on height {
                        NumberAnimation {
                            duration: Globals.animationTime
                            easing.type: Easing.InOutCubic
                        }
                    }
                }

                Rows.Header {
                    text: "Connections"
                }
                Rectangle {
                    width: controls.width
                    height: nmcliConnectionsColumn.implicitHeight
                    Behavior on height {
                        NumberAnimation {
                            duration: Globals.animationTime
                            easing.type: Easing.InOutCubic
                        }
                    }
                    color: "transparent"
                    clip: true
                    ColumnLayout {
                        id: nmcliConnectionsColumn
                        width: parent.width

                        Repeater {
                            id: nmcliConnectionsView
                            model: NetworkService.nmcliConnectionsList
                            width: controls.width
                            delegate: Rows.Row {
                                Layout.fillWidth: true
                                required property var modelData
                                Icon {
                                    id: nmcliConnectionsItemIcon
                                    icon: modelData.icon
                                }
                                Text {
                                    text: modelData["connection.id"]
                                    color: Matugen.on_surface
                                }
                                Item {
                                    Layout.fillWidth: true
                                }
                                IconButton {
                                    id: nmcliConnectionsMenuIcon
                                    hoverColor: Matugen.primary_a
                                    icon: "document-edit"
                                    tooltip: "Edit this connection"
                                }
                                tooltip: modelData.activated ? "Connected" : "Not connected"
                                onClicked: controlsRoot.toggleNmcliConnection(modelData)
                            }
                        }
                    }
                }
            }

            function toggleNmcliConnection(con) {
                Quickshell.execDetached(["nmcli", "connection", con.activated ? "down" : "up", con["connection.id"]]);
            }
        }
    }
}
