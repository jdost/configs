import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs
import qs.Services

Variants {
    model: Quickshell.screens

    delegate: Component {
        PanelWindow {
            id: bar

            readonly property bool isPrimary: (Config.primaryMonitor === undefined || modelData.name === Config.primaryMonitor)
            required property ShellScreen modelData

            color: "transparent"
            exclusiveZone: height
            implicitHeight: Config.em(2.5)
            screen: modelData
            WlrLayershell.namespace: "quickshell::bar"

            anchors {
                top: true
                left: true
                right: true
            }

            IdleInhibitor {
                enabled: IdleService.inhibited
                window: bar
            }

            RowLayout {
                id: layout

                uniformCellSizes: false

                anchors {
                    left: parent.left
                    right: parent.right
                }

                LeftBar {}

                RightBar {
                    screen: modelData
                }
            }
        }
    }
}
