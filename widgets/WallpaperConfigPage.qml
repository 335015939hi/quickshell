import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import qs
import qs.services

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
            HoverArea {
                width: lroot.width
                height: pathRow.height + 2 * Globals.spacing
                RowLayout {
                    id: pathRow
                    width: parent.width - 2 * Globals.spacing
                    anchors.centerIn: parent
                    Text {
                        id: imgDirText
                        text: "Directory"
                        color: Matugen.on_surface
                    }
                    InputBox {
                        Layout.fillWidth: true
                        height: imgDirText.height + 2 * Globals.spacing
                        text: WallpaperService.wallpaperDirPath
                        onAccepted: {
                            WallpaperService.wallpaperDirPath = text;
                        }
                    }
                    IconButton {
                        icon: "document-open-folder"
                        onClicked: WallpaperService.folderDialog.open()
                    }
                }
            }

            Item {
                Layout.fillHeight: true
            }
        }
    }
}
