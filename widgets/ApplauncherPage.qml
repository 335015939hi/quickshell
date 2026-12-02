import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Widgets
import Quickshell.Io
import qs

ColumnLayout {
    id: root
    focus: true
    property int columns: 4

    signal launchApp(string id)

    ScriptModel {
        id: sortedApps

        values: root.filterAndSortApps(DesktopEntries.applications.values, searchBox.text)
    }

    function normalize(text) {
        return String(text ?? "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase().trim();
    }

    function fieldScore(text, token, weight) {
        const index = text.indexOf(token);
        if (index < 0)
            return -1;
        if (text === token)
            return weight + 100;
        if (text.startsWith(token))
            return weight + 60;
        const wordBoundary = index === 0 || /[\s._-]/.test(text[index - 1]);
        if (wordBoundary)
            return weight + 35 - index * 0.1;
        return weight + 10 - index * 0.5;
    }

    function filterAndSortApps(applications, query) {
        const normalizedQuery = normalize(query);
        const tokens = [...new Set(normalizedQuery.split(/\s+/).filter(Boolean))];
        const fields = [["name", 100], ["genericName", 75], ["keywords", 65], ["comment", 40], ["categories", 30], ["id", 25]];
        return [...applications].map(app => {
            const normalizedName = normalize(app.name);
            const searchable = fields.map(([key, weight]) => {
                const value = app[key];
                const text = normalize(Array.isArray(value) ? value.join(" ") : value);
                return {
                    text,
                    weight
                };
            });
            let score = 0;
            for (const token of tokens) {
                let best = -1;
                for (const field of searchable) {
                    best = Math.max(best, fieldScore(field.text, token, field.weight));
                }
                // All query words must match somewhere.
                if (best < 0)
                    return null;
                score += best;
            }
            // Prefer matches against the complete application name.
            if (normalizedQuery) {
                if (normalizedName === normalizedQuery)
                    score += 1000;
                else if (normalizedName.startsWith(normalizedQuery))
                    score += 400;
                else if (normalizedName.includes(normalizedQuery))
                    score += 150;
            }
            return {
                app,
                score
            };
        }).filter(result => result !== null).sort((a, b) => b.score - a.score || a.app.name.localeCompare(b.app.name)).map(result => result.app);
    }

    property var appsList: sortedApps.values

    InputBox {
        id: searchBox
        width: parent.implicitWidth
        Layout.fillWidth: true
        height: 50
        placeholderText: "Search"
    }
    ScrollView {
        id: scrollView
        Layout.fillHeight: true
        Layout.fillWidth: true
        contentWidth: availableWidth
        contentHeight: appFlow.childrenRect.height
        clip: true
        Flow {
            id: appFlow
            width: scrollView.availableWidth

            // Calculate tile width to fit exactly `columns` tiles.
            property real tileWidth: Math.max(0, (width - spacing * (root.columns - 1)) / Math.max(1, root.columns))
            spacing: Globals.spacing

            Repeater {
                id: grid
                Layout.fillHeight: true
                Layout.fillWidth: true
                model: root.appsList
                //cellWidth: root.width / root.columns
                //cellHeight: cellWidth
                delegate: Item {
                    required property var modelData
                    width: appFlow.tileWidth
                    height: width

                    HoverArea {
                        id: iconRoot
                        anchors.fill: parent
                        Column {
                            anchors.fill: parent
                            Icon {
                                height: iconRoot.height - appText.height
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: height
                                icon: modelData.icon
                            }
                            Text {
                                id: appText
                                width: parent.width
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData.name
                                color: Matugen.on_surface
                                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                                horizontalAlignment: Text.AlignHCenter
                            }
                        }
                        //border
                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            color: "transparent"
                            border.width: 1
                            border.color: Matugen.primary
                            opacity: parent.containsMouse ? 1 : 0
                            Behavior on opacity {
                                NumberAnimation {
                                    duration: Globals.animationTime
                                    easing.type: Easing.InOutCubic
                                }
                            }
                        }
                        onClicked: {
                            Quickshell.execDetached(["gtk-launch", modelData.id + ".desktop"]);
                            root.launchApp(modelData.id);
                        }
                    }
                }
            }
        }
    }
}
