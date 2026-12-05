import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs

PageView {
    id: root
    title: "Wallpapers"
    component: Component {
        ColumnLayout {
            id: lroot
            Layout.fillWidth: true
            Layout.fillHeight: true
            HoverArea {
                width: lroot.width
                height: darkModeRow.height + 2 * Globals.spacing
                RowLayout {
                    id: darkModeRow
                    width: parent.width - 2 * Globals.spacing
                    anchors.centerIn: parent
                    Text {
                        text: "Dark mode"
                        Layout.fillWidth: true
                        color: Matugen.on_surface
                    }
                    ToggleSwitch {
                        checked: Globals.darkMode
                        onCheck: function () {
                            Globals.darkMode = !Globals.darkMode;
                        }
                    }
                }
                onClicked: {
                    Globals.darkMode = !Globals.darkMode;
                }
            }
            Item {
                Layout.fillHeight: true
            }
        }
    }
}
