pragma Singleton

import Quickshell
import QtQuick
import Quickshell.Networking
import Quickshell.Io
import qs

Singleton {
    id: root

    property int nmcliMonitorOn: 0//increment when your network thing becomes active, decrement when exit
    readonly property string connectionDisplayName: primaryConnectionName == "" ? "Not connected" : primaryConnectionName
    property string primaryConnectionName: ""
    property string icon: primaryConnection ? connectionTypeToIcon(primaryConnection["connection.type"], primaryConnection.activated) : "network-disconnect"
    property var primaryConnection: null

    Process {
        id: nmcliMonitor
        running: root.nmcliMonitorOn > 0
        command: ["nmcli", "monitor"]
        stdout: SplitParser {
            onRead: {
                refreshRateLimit.restart();
            }
        }
    }

    function connectionTypeToIcon(s, a) {
        switch (s) {
        case "802-3-ethernet":
            return a ? "network-wired" : "network-wired-unavailable";
        case "802-11-wireless":
            return a ? "network-wireless" : "network-wireless-disconnected";
        default:
            return a ? "network-connect" : "network-disconnect";
        }
    }
    function getWifiSignalIcon(strength) {
        if (strength >= 0.80)
            return "network-wireless-connected-100-symbolic";
        if (strength >= 0.60)
            return "network-wireless-connected-75-symbolic";
        if (strength >= 0.40)
            return "network-wireless-connected-50-symbolic";
        if (strength >= 0.20)
            return "network-wireless-connected-25-symbolic";
        return "network-wireless-connected-00-symbolic";
    }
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

    property int refreshStage: 0
    property bool refreshPending: false

    function clearState() {
        root.primaryConnectionPath = "";
        root.primaryConnectionName = "";
        root.primaryConnection = null;
        root.nmcliConnectionsListTemp = [];
        root.nmcliConnectionsList = [];
    }

    // External refresh requests may arrive while the staged nmcli/busctl
    // sequence is running. Remember them and run one more refresh when the
    // current sequence finishes instead of silently dropping the update.
    function refresh(internalStep) {
        if (!internalStep && root.refreshStage !== 0) {
            root.refreshPending = true;
            return;
        }

        if (root.refreshStage == 0) {
            root.refreshPending = false;
            root.refreshStage = 1;
            nmcliGetPrimaryPart1.running = true;
        } else if (root.refreshStage == 2) {
            nmcliGetConnections.running = true;
            root.refreshStage = 3;
        } else if (root.refreshStage >= 4) {
            root.refreshStage = 0;
            root.refreshFinished();

            if (root.refreshPending) {
                root.refreshPending = false;
                refreshRateLimit.restart();
            }
        }
    }
    signal refreshFinished
    Timer {
        id: refreshRateLimit
        interval: Globals.animationTime
        running: false
        onTriggered: {
            root.refresh();
        }
    }

    property string primaryConnectionPath: ""

    property var nmcliConnectionsList: []
    property var nmcliConnectionsListTemp: []
    Process {
        id: nmcliGetConnections
        command: ["nmcli", "-t", "connection", "show"]
        stdout: StdioCollector {
            onStreamFinished: {
                let connections = text.split(/\r?\n/).filter(Boolean);
                for (let i = 0; i < connections.length; i++) {
                    let con = root.splitColonEscape(connections[i]);
                    connections[i] = con[0];
                }
                root.nmcliConnectionsListTemp = connections;
                //root.nmcliConnectionsList = [];
                if (root.nmcliConnectionsListTemp.length > 0) {
                    nmcliGetConnectionDetails.index = 0;
                    nmcliGetConnectionDetails.running = true;
                } else {
                    root.nmcliConnectionsList = [];
                    root.refreshStage = 4;
                    root.refresh(true);
                }
            }
        }
    }
    Process {
        id: nmcliGetConnectionDetails
        property int index: 0
        command: ["nmcli", "-t", "connection", "show", root.nmcliConnectionsListTemp[nmcliGetConnectionDetails.index]]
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
                details.icon = root.connectionTypeToIcon(details["connection.type"], details.activated);

                root.nmcliConnectionsListTemp[nmcliGetConnectionDetails.index] = details;
                if (details["GENERAL.DBUS-PATH"] == root.primaryConnectionPath) {
                    root.primaryConnection = details;
                }

                if (nmcliGetConnectionDetails.index < root.nmcliConnectionsListTemp.length - 1) {
                    nmcliGetConnectionDetails.index++;
                    nmcliGetConnectionDetails.running = true;
                } else {
                    root.nmcliConnectionsList = root.nmcliConnectionsListTemp;
                    root.refreshStage = 4;
                    root.refresh(true);
                }
            }
        }
    }

    // Get the PrimaryConnection object path
    Process {
        id: nmcliGetPrimaryPart1
        running: false
        command: ["busctl", "--system", "get-property", "org.freedesktop.NetworkManager", "/org/freedesktop/NetworkManager", "org.freedesktop.NetworkManager", "PrimaryConnection"]

        stdout: StdioCollector {
            onStreamFinished: {
                const output = this.text.trim();
                const match = output.match(/^o "([^"]+)"$/);
                if (!match || match[1] === "/") {
                    root.primaryConnectionPath = "";
                    root.primaryConnectionName = "";
                    root.primaryConnection = null;
                    root.refreshStage = 2;
                    root.refresh(true);

                    return;
                }
                const path = match[1];
                // Avoid querying the same connection repeatedly
                if (path === root.primaryConnectionPath && root.primaryConnectionName !== "") {
                    nmcliGetPrimaryPart2.exec(["busctl", "--system", "get-property", "org.freedesktop.NetworkManager", path, "org.freedesktop.NetworkManager.Connection.Active", "Id"]);
                    return;
                }
                // Do not keep showing the previous connection while the new
                // primary connection is being resolved.
                root.primaryConnection = null;
                root.primaryConnectionName = "";
                root.primaryConnectionPath = path;
                nmcliGetPrimaryPart2.exec(["busctl", "--system", "get-property", "org.freedesktop.NetworkManager", path, "org.freedesktop.NetworkManager.Connection.Active", "Id"]);
            }
        }
    }

    // Resolve the connection's human-readable ID
    Process {
        id: nmcliGetPrimaryPart2
        stdout: StdioCollector {
            onStreamFinished: {
                const output = this.text.trim();
                if (!output.startsWith("s ")) {
                    root.primaryConnectionName = "";
                    root.refreshStage = 2;
                    root.refresh(true);
                    return;
                }
                try {
                    root.primaryConnectionName = JSON.parse(output.slice(2));
                } catch (e) {
                    root.primaryConnectionName = "";
                    console.warn("Failed to parse connection ID:", output);
                }
                root.refreshStage = 2;
                root.refresh(true);
            }
        }
    }

    Component.onCompleted: {
        root.refresh();
    }
}
