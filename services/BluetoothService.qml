//BluetoothService.qml
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth

Singleton {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter

    readonly property bool available: adapter !== null
    readonly property bool enabled: adapter ? adapter.enabled : false
    readonly property bool discovering: adapter ? adapter.discovering : false

    readonly property var devices: adapter ? adapter.devices.values : []

    readonly property var connectedDevices: {
        var result = [];

        for (var i = 0; i < root.devices.length; ++i) {
            var device = root.devices[i];

            if (device.connected)
                result.push(device);
        }

        return result;
    }

    readonly property int connectedCount: connectedDevices.length

    readonly property string icon: {
        if (!enabled)
            return "bluetooth-disabled-symbolic";
        if (connectedCount > 0)
            return "bluetooth-paired-symbolic";
        return "bluetooth-symbolic";
    }

    // Discovery ownership
    property bool ownsDiscovery: false

    Timer {
        id: scanTimeout
        interval: 12000
        repeat: false

        onTriggered: root.stopScan()
    }

    // Power management

    function setEnabled(value) {
        if (root.adapter)
            root.adapter.enabled = value;
    }

    function togglePower() {
        if (root.adapter)
            root.adapter.enabled = !root.adapter.enabled;
    }

    // Device discovery

    function startScan() {
        if (!root.adapter || !root.adapter.enabled)
            return;

        if (!root.adapter.discovering) {
            root.ownsDiscovery = true;
            root.adapter.discovering = true;
        }

        if (root.ownsDiscovery)
            scanTimeout.restart();
    }

    function stopScan() {
        scanTimeout.stop();

        // Don't stop discovery sessions started by other clients.
        if (root.ownsDiscovery && root.adapter)
            root.adapter.discovering = false;

        root.ownsDiscovery = false;
    }

    // Device management

    function connectDevice(device) {
        if (device && !device.connected)
            device.connect();
    }

    function disconnectDevice(device) {
        if (device && device.connected)
            device.disconnect();
    }

    function toggleConnection(device) {
        if (!device)
            return;

        if (device.connected)
            device.disconnect();
        else
            device.connect();
    }

    function pairDevice(device) {
        if (device && !device.paired)
            device.pair();
    }

    function forgetDevice(device) {
        if (device)
            device.forget();
    }
}
