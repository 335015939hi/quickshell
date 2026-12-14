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
        const connection = NetworkService.primaryConnection;
        if (connection) {
            const ipv4 = connection["IP4.ADDRESS[1]"];
            const ipv6 = connection["IP6.ADDRESS[1]"];
            if (ipv4)
                result += "IPv4: " + ipv4 + "\n";
            if (ipv6)
                result += "IPv6: " + ipv6 + "\n";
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
