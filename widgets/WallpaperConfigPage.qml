import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import qs
import qs.rows as Rows
import qs.services

PageView {
    id: root
    title: "Wallpapers"
    component: Component {
        ColumnLayout {
            id: lroot
            Layout.fillWidth: true
            Layout.fillHeight: true

            Rows.Switch {
                Layout.fillWidth: true
                text: "Dark mode"
                checked: Globals.darkMode
                onToggle: {
                    Globals.darkMode = !Globals.darkMode;
                }
            }

            Rows.Input {
                Layout.fillWidth: true
                label: "Directory: "
                text: WallpaperService.wallpaperDirPath
                onAccepted: {
                    WallpaperService.wallpaperDirPath = text;
                }
                IconButton {
                    icon: "document-open-folder"
                    onClicked: WallpaperService.folderDialog.open()
                }
            }

            Item {
                Layout.fillHeight: true
            }
        }
    }
}
