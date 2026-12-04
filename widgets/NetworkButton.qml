import Quickshell
import QtQuick
import Quickshell.Networking
import Quickshell.Io
import QtQuick.Layouts
import QtQuick.Controls
import qs
import qs.services

IconButton {
    id: root
    property PageStack pageStack: null
    icon: NetworkService.icon
    text: NetworkService.connectionDisplayName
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
        if (NetworkService.ipv4) {
            result += "IPv4: " + NetworkService.ipv4 + "\n";
        }
        if (NetworkService.ipv6) {
            result += "IPv6:" + NetworkService.ipv6 + "\n";
        }
        return result.trim();
    }
    onClicked: {
        if (root.pageStack) {
            pageStack.pushPageView(networkPage);
        }
    }

    NetworkPage {
        id: networkPage
    }
}
