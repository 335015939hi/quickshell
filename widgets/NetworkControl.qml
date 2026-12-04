import Quickshell
import QtQuick
import Quickshell.Networking
import Quickshell.Io
import QtQuick.Layouts
import QtQuick.Controls
import qs

IconButton {
    id: root
    property PageStack pageStack: null
    property CrossFadeText pageTitle: null
    icon: Globals.networkIcon
    text: Globals.networkName
    textColor: Matugen.on_surface
    tooltip: {
        const network = Networking.devices.values;
        if (!network) {
            return "No network connected";
        }
        var result = "";
        var device = network.find(d => d.connected);
        if (device) {
            result += "Interface: " + device.name + "\n";
        }
        if (Globals.ipv4) {
            result += "IPv4: " + Globals.ipv4 + "\n";
        }
        if (Globals.ipv6) {
            result += "IPv6:" + Globals.ipv6 + "\n";
        }
        return result.trim();
    }
    onClicked: {
        if (root.pageStack) {
            pageStack.push(controlsRootPage);
        }
    }
    Component {
        id: controlsRootPage
        ScrollView {
            id: controlsRoot

            contentWidth: availableWidth
            contentHeight: content.implicitHeight

            ScrollBar.vertical.policy: ScrollBar.AsNeeded
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

            readonly property bool hasWifiDevice: Networking.devices.values.some(device => device.type === DeviceType.Wifi)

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
            Component.onCompleted: setWifiScanning(visible)
            Component.onDestruction: setWifiScanning(false)

            Timer {
                id: wifiScanRestartTimer
                interval: 250
                repeat: false
                onTriggered: controlsRoot.setWifiScanning(true)
            }

            Connections {
                target: Networking

                function onWifiEnabledChanged() {
                    controlsRoot.setWifiScanning(root.visible);
                }
            }

            ColumnLayout {
                id: controls
                width: controlsRoot.availableWidth
                spacing: Globals.spacing
                HoverArea {
                    implicitWidth: controls.width
                    implicitHeight: wifiToggleRow.height + 2 * Globals.spacing
                    RowLayout {
                        id: wifiToggleRow
                        width: controls.width - 2 * Globals.spacing
                        anchors.centerIn: parent
                        Icon {
                            icon: wifiToggleSwitch.checked ? "network-wireless-on" : "network-wireless-off"
                        }
                        ToggleSwitch {
                            id: wifiToggleSwitch
                            checked: Networking.wifiEnabled
                            disabled: !Networking.wifiHardwareEnabled
                            onCheck: function () {
                                Networking.wifiEnabled = !Networking.wifiEnabled;
                            }
                            Layout.alignment: Qt.AlignRight
                        }
                    }
                    onClicked: {
                        wifiToggleSwitch.toggle();
                    }
                    BarTooltip {
                        text: "Toggle WiFi"
                    }
                }

                HoverArea {
                    implicitWidth: controls.width
                    implicitHeight: networkDetails.height + 2 * Globals.spacing
                    RowLayout {
                        id: networkDetails
                        width: parent.width - 2 * Globals.spacing
                        anchors.centerIn: parent

                        Icon {
                            icon: Globals.networkIcon
                        }
                        Item {
                            width: Globals.spacing
                        }

                        Column {
                            Layout.fillWidth: true
                            Row {
                                Text {
                                    text: "Network: " + Globals.networkName
                                    color: Matugen.on_surface
                                }
                            }
                            Row {
                                Text {
                                    color: Matugen.on_surface
                                    text: "IPv4: " + (Globals.ipv4 ? Globals.ipv4 : "Not configured")
                                }
                            }
                            Row {
                                Text {
                                    color: Matugen.on_surface
                                    text: "IPv6: " + (Globals.ipv6 ? Globals.ipv6 : "Not configured")
                                }
                            }
                        }
                    }
                }
                Rectangle {
                    width: parent.width
                    implicitHeight: wifiToggleSwitch.checked ? wifiNetworksView.implicitHeight : 0
                    color: "transparent"
                    clip: true

                    ColumnLayout {
                        id: wifiNetworksView
                        width: parent.width
                        spacing: controls.spacing

                        RowLayout {
                            Text {
                                text: "WiFi Networks"
                                Layout.alignment: Qt.AlignVCenter
                                color: Matugen.on_surface
                            }
                            Item {
                                Layout.fillWidth: true
                            }

                            IconButton {
                                icon: "view-refresh"
                                Layout.alignment: Qt.AlignRight
                                tooltip: "Re-scan WiFi networks"
                                enabled: wifiToggleSwitch.checked && controlsRoot.hasWifiDevice
                                onClicked: controlsRoot.scanWifiDevices()
                            }
                        }

                        Rectangle {
                            width: parent.width
                            height: 1
                            color: Matugen.primary
                            Layout.alignment: Qt.AlignHCenter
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

                                delegate: HoverArea {
                                    required property var modelData

                                    implicitWidth: controls.width
                                    implicitHeight: wifiNetworksListRow.implicitHeight + 2 * controls.spacing

                                    RowLayout {
                                        id: wifiNetworksListRow
                                        anchors.centerIn: parent
                                        width: parent.width - 2 * Globals.spacing
                                        spacing: Globals.spacing
                                        Icon {
                                            icon: Globals.getWifiSignalIcon(modelData.signalStrength)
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
                    }

                    Behavior on implicitHeight {
                        NumberAnimation {
                            duration: Globals.animationTime
                            easing.type: Easing.InOutCubic
                        }
                    }
                }

                Text {
                    text: "Connections"
                    color: Matugen.on_surface
                }
                Rectangle {
                    width: parent.width
                    height: 1
                    color: Matugen.primary
                    Layout.alignment: Qt.AlignHCenter
                }
                Repeater {
                    id: nmcliConnectionsView
                    model: controlsRoot.nmcliConnectionsList
                    width: controls.width
                    delegate: HoverArea {
                        required property var modelData
                        implicitWidth: controls.width
                        implicitHeight: nmcliConnectionsViewRow.implicitHeight + 2 * controls.spacing
                        RowLayout {
                            id: nmcliConnectionsViewRow
                            width: parent.width - 2 * Globals.spacing
                            anchors.centerIn: parent
                            spacing: 0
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
                                icon: modelData.activated ? "network-disconnect" : "network-connect"
                                tooltip: modelData.activated ? "Disconnect" : "Connect"
                                hoverColor: Matugen.primary_a
                                onClicked: controlsRoot.toggleNmcliConnection(modelData)
                            }
                            IconButton {
                                id: nmcliConnectionsMenuIcon
                                hoverColor: Matugen.primary_a
                                icon: "overflow-menu"
                                tooltip: "More actions"
                            }
                        }
                        onClicked: controlsRoot.toggleNmcliConnection(modelData)
                    }
                }
            }

            function toggleNmcliConnection(con) {
                console.log(con["connection.id"]);
                Quickshell.execDetached(["nmcli", "connection", con.activated ? "down" : "up", con["connection.id"]]);
            }

            property var nmcliConnectionsList: []
            property var nmcliConnectionsListTemp: []

            function splitColonEscape(s) {
                let r = [];
                let str = '';
                for (let i = 0; i < s.length; i++) {
                    let c = s[i];
                    if (c == '\\') {
                        i++;
                        str += s[i];
                    } else if (c == ':') {
                        r.push(str);
                        str = '';
                    } else {
                        str += c;
                    }
                }
                r.push(str);
                return r;
            }
            function connectionTypeToIcon(s, a) {
                switch (s) {
                case "802-3-ethernet":
                    return a ? "network-wired" : "network-wired-unavailable";
                case "802-11-wireless":
                    return !a ? "network-wireless" : "network-wireless-disconnected";
                default:
                    return a ? "network-connect" : "network-disconnect";
                }
            }
            property bool reloadNmcliConnections: true
            Process {
                id: nmcliGetConnections
                command: ["nmcli", "-t", "connection", "show"]
                running: true
                onStarted: {
                    controlsRoot.reloadNmcliConnections = true;
                }
                stdout: StdioCollector {
                    onStreamFinished: {
                        console.log("connection.id");
                        let connections = text.endsWith('\n') ? text.slice(0, -1) : text;
                        connections = connections.split('\n');
                        for (let i = 0; i < connections.length; i++) {
                            let con = controlsRoot.splitColonEscape(connections[i]);
                            connections[i] = con[0];
                        }
                        controlsRoot.nmcliConnectionsListTemp = connections;
                        controlsRoot.nmcliConnectionsList = [];
                        if (controlsRoot.nmcliConnectionsListTemp.length > 0) {
                            nmcliGetConnectionDetails.index = 0;
                            nmcliGetConnectionDetails.running = true;
                        }
                    }
                }
            }
            Process {
                id: nmcliGetConnectionDetails
                property int index: 0
                command: ["nmcli", "-t", "connection", "show", controlsRoot.nmcliConnectionsListTemp[nmcliGetConnectionDetails.index]]
                running: false
                stdout: StdioCollector {
                    onStreamFinished: {
                        let data = text.endsWith('\n') ? text.slice(0, -1) : text;
                        data = data.split('\n');
                        var details = {};
                        for (let i = 0; i < data.length; i++) {
                            let s = data[i];
                            let colon = s.indexOf(':');
                            let key = [s.slice(0, colon), s.slice(colon + 1, s.length)];
                            details[key[0]] = key[1];
                        }

                        details.activated = details["GENERAL.STATE"] == "activated";
                        details.icon = controlsRoot.connectionTypeToIcon(details["connection.type"], details.activated);

                        controlsRoot.nmcliConnectionsListTemp[nmcliGetConnectionDetails.index] = details;

                        if (nmcliGetConnectionDetails.index < controlsRoot.nmcliConnectionsListTemp.length - 1) {
                            nmcliGetConnectionDetails.index++;
                            nmcliGetConnectionDetails.running = true;
                        } else {
                            controlsRoot.nmcliConnectionsList = controlsRoot.nmcliConnectionsListTemp;
                            controlsRoot.reloadNmcliConnections = false;
                        }
                    }
                }
            }
            Process {
                id: nmcliMonitor
                running: true
                command: ["nmcli", "monitor"]
                stdout: SplitParser {
                    onRead: {
                        if (!controlsRoot.reloadNmcliConnections) {
                            controlsRoot.reloadNmcliConnections = true;
                            nmcliGetConnections.running = true;
                        }
                    }
                }
            }
            StackView.onActivating: {
                if (root.pageTitle) {
                    root.pageTitle.text = "Network";
                }
            }
        }
    }
}
