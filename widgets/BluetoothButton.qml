import QtQuick
import qs
import qs.services

Column {
    id: root
    property PageStack pageStack: null
    IconButton {
        icon: {
            if (!BluetoothService.enabled)
                return "bluetooth-disabled-symbolic";
            if (BluetoothService.connectedDevices.length > 0)
                return "bluetooth-paired-symbolic";
            return "bluetooth-symbolic";
        }

        onClicked: {
            if (root.pageStack !== null) {
                root.pageStack.pushPageView(page);
            }
        }
    }
    ToggleSwitch {
        checked: BluetoothService.enabled
        onCheck: function () {
            BluetoothService.togglePower();
        }
    }
    BluetoothPage {
        id: page
    }
}
