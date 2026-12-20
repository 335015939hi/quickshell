//CaffeineWidget.qml

import QtQuick
import QtQuick.Layouts
import Quickshell.Wayland
import qs
import qs.services

ColumnLayout {
    id: root

    property PageStack pageStack: null

    RowLayout {
        Layout.fillWidth: true
        IconButton {
            id: icon
            icon: IdleService.caffeineEnabled ? "system-suspend-inhibited" : "system-suspend-uninhibited"
            onClicked: {
                if (root.pageStack) {
                    pageStack.pushPageView(caffeinePage);
                }
            }
        }
        ToggleSwitch {
            checked: IdleService.caffeineEnabled
            onCheck: {
                IdleService.caffeineEnabled = !IdleService.caffeineEnabled;
            }
        }
        Item {
            width: Globals.spacing
        }
        Slider {
            Layout.fillWidth: true
            height: icon.height / 2
            start: 0
            end: IdleService.caffeineAvailableTimes.length
            progress: IdleService.lastTimeIndex + 1
            changeValue: function (v) {
                IdleService.lastTimeIndex = v - 1;
            }
        }
    }

    RowLayout {
        Item {
            width: icon.width
        }
        Rectangle {
            Layout.fillWidth: true
            height: IdleService.caffeineEnabled ? text.height + Globals.spacing : 0
            clip: true
            color: "transparent"
            CrossFadeText {
                id: text
                anchors.verticalCenter: parent.verticalCenter
                property int timeLeft: 0
                color: Matugen.on_surface
                function refresh() {
                    text.timeLeft = IdleService.caffeineGetSecondsLeft();
                    let minutes = Math.floor((15 + text.timeLeft) / 60);
                    let hours = Math.floor((900 + text.timeLeft) / 3600);
                    let t = "Caffeine: ";
                    if (hours > 1) {
                        t += hours + " hours left";
                    } else if (minutes > 1) {
                        t += minutes + " minutes left";
                    } else if (text.timeLeft < 0) {
                        t += "infinity";
                    } else {
                        t += text.timeLeft + " seconds left";
                    }
                    text.text = t;
                }
                Timer {
                    running: IdleService.caffeineEnabled && IdleService.caffeineTimeTarget > 0
                    interval: text.timeLeft < 120 ? 1000 : 10000
                    repeat: true
                    onTriggered: {
                        text.refresh();
                    }
                    onRunningChanged: {
                        text.refresh();
                    }
                }
                Component.onCompleted: {
                    text.refresh();
                }
            }
            Behavior on height {
                NumberAnimation {
                    duration: Globals.animationTime
                    easing.type: Easing.InOutCubic
                }
            }
        }
    }

    Connections {
        target: IdleService
        function onCaffeineTimeTargetChanged() {
            text.refresh();
        }
        function onCaffeineEnabledChanged() {
            text.refresh();
        }
    }

    IdleConfigPage {
        id: caffeinePage
    }
}
