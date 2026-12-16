import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import qs
import qs.rows as Rows
import qs.services

Rows.Row {
    id: root
    property PageStack pageStack: null
    Icon {
        icon: {
            if (!BluetoothService.enabled)
                return "bluetooth-disabled-symbolic";
            if (BluetoothService.connectedDevices.length > 0)
                return "bluetooth-paired-symbolic";
            return "bluetooth-symbolic";
        }
    }
    Text {
        text: {
            if (BluetoothService.enabled) {
                const d = BluetoothService.connectedDevices;
                if (d.length === 0) {
                    return "Bluetooth";
                } else if (d.length === 1) {
                    return "Bluetooth: " + d[0].name;
                } else {
                    return "Bluetooth: " + d.length + " devices connected";
                }
            } else {
                return "Bluetooth";
            }
        }
        color: Matugen.on_surface
        Layout.fillWidth: true
    }
    ToggleSwitch {
        checked: BluetoothService.enabled
        onCheck: {
            BluetoothService.togglePower();
        }
    }
    onClicked: {
        if (root.pageStack !== null) {
            root.pageStack.pushPageView(page);
        }
    }
    BluetoothPage {
        id: page
    }
}
