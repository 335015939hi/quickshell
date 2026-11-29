import QtQuick
import Quickshell
import QtQuick.Controls
import QtQuick.Layouts
import qs.widgets
import qs

Slide {
    id: root
    background: Matugen.surface_a
    edge: "bottom"
    slideHeight: 250
    focusable: true
    Loader {
        anchors.fill: parent

        active: !root.fullyHidden || root.expanded || root.preparing
        sourceComponent: Component {
            Item {
                anchors.fill: parent
                ColumnLayout {
                    anchors.fill: parent
                    //border
                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: Matugen.primary
                    }
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                    }
                }
            }
        }
    }
}
