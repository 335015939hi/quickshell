import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.rows as Rows

ColumnLayout {
    id: root

    property var menu
    property bool canGoBack: false

    signal submenuRequested(var entry)
    signal backRequested

    spacing: Globals.spacing

    QsMenuOpener {
        id: menuOpener
        menu: root.menu
    }

    Rows.Row {
        visible: root.canGoBack
        Layout.fillWidth: true

        Icon {
            icon: "go-previous-symbolic"
        }

        Text {
            text: "Back"
            color: Matugen.on_surface
            Layout.fillWidth: true
        }

        onClicked: root.backRequested()
    }

    Rows.Seperator {
        Layout.fillWidth: true
    }

    Repeater {
        model: menuOpener.children

        delegate: Item {
            id: entryDelegate

            required property var modelData

            Layout.fillWidth: true
            implicitHeight: entryLoader.implicitHeight

            Loader {
                id: entryLoader

                anchors.left: parent.left
                anchors.right: parent.right

                sourceComponent: {
                    const entry = entryDelegate.modelData;

                    if (entry.isSeparator)
                        return separatorComponent;

                    if (entry.buttonType !== QsMenuButtonType.None)
                        return checkableComponent;

                    if (entry.hasChildren)
                        return submenuComponent;

                    return normalComponent;
                }
            }

            Component {
                id: separatorComponent

                Rows.Seperator {}
            }

            Component {
                id: normalComponent

                Rows.Row {

                    Icon {
                        source: entryDelegate.modelData.icon
                        visible: source !== ""
                    }

                    Text {
                        text: entryDelegate.modelData.text
                        color: Matugen.on_surface
                        Layout.fillWidth: true
                    }

                    onClicked: entryDelegate.modelData.triggered()
                }
            }

            Component {
                id: submenuComponent

                Rows.Row {
                    implicitHeight: height
                    enabled: entryDelegate.modelData.enabled

                    Icon {
                        source: entryDelegate.modelData.icon
                        visible: source !== ""
                    }

                    Text {
                        text: entryDelegate.modelData.text
                        color: Matugen.on_surface
                        Layout.fillWidth: true
                    }

                    Icon {
                        icon: "go-next-symbolic"
                    }

                    onClicked: {
                        root.submenuRequested(entryDelegate.modelData);
                    }
                }
            }

            Component {
                id: checkableComponent

                Rows.Row {
                    implicitHeight: height
                    enabled: entryDelegate.modelData.enabled

                    Text {
                        text: entryDelegate.modelData.text
                        color: Matugen.on_surface
                        Layout.fillWidth: true
                    }

                    onClicked: entryDelegate.modelData.triggered()
                }
            }
        }
    }
}
