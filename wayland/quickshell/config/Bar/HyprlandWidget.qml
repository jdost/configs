import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs

Row {
    property int monitor: 0
    readonly property var icons: {
        "DEFAULT": "",
        "term": "",
        "web": "爵",
        "code": "",
        "games": "",
        "chat": "ﭮ",
        "music": "ﱘ",
        "scratch": "ﴬ",
        "video": "",
        "notes": "ﴬ"
    }

    // HyprlandWorkspace.activate() dispatches by display name. Workspaces here
    // use a rule `default_name` ("term", "web", ...), and a bare name now
    // resolves to a *named* workspace, which would create a stray one. Always
    // focus by numeric id instead.
    function focusWorkspace(id: int): void {
        Hyprland.dispatch(`hl.dsp.focus({ workspace = ${id} })`);
    }

    Timer {
        id: refreshTimer

        interval: 100
        onTriggered: Hyprland.refreshWorkspaces()
    }

    Connections {
        function onRawEvent(event) {
            switch (event.name) {
            case "focusedmon":
                Hyprland.refreshMonitors();
                break;
            case "openwindow":
            case "closewindow":
            case "movewindowv2":
            case "createworkspacev2":
            case "moveworkspacev2":
                refreshTimer.restart();
                break;
            }
        }

        target: Hyprland
    }

    function iconLookup(name: string): string {
        return icons[name] || icons["DEFAULT"];
    }

    x: 7
    y: 3
    bottomPadding: 2
    leftPadding: 2
    topPadding: 2
    rightPadding: 2
    spacing: 4

    Repeater {
        model: Hyprland.workspaces

        Rectangle {
            id: root

            required property HyprlandWorkspace modelData
            property bool hover: false
            property bool isActive: modelData.active
            property bool isFocused: modelData.focused
            property bool isOccupied: (modelData.lastIpcObject.windows || 0) > 0
            property bool isUrgent: modelData.urgent

            visible: (modelData !== null && modelData.id > 0 && modelData.monitor !== null && modelData.monitor.name === screen.name)
            color: {
                if (isUrgent)
                    return U.rgba(221, 136, 33, 1);

                if (isFocused)
                    return U.rgba(34, 204, 221, 1);

                if (isActive)
                    return hover ? U.rgba(34, 204, 221, 1) : U.rgba(200, 200, 200, 1);

                if (isOccupied)
                    return hover ? U.rgba(150, 150, 150, 1) : U.rgba(100, 100, 100, 1);

                return hover ? U.rgba(150, 150, 150, 1) : U.rgba(122, 122, 122, 0.3);
            }
            implicitHeight: Config.em(1.3)
            implicitWidth: Config.em(1.35)
            radius: 25

            Text {
                anchors.fill: parent
                x: 2
                y: 2
                text: iconLookup(root.modelData.name)
                color: {
                    if (isFocused || isUrgent || isActive)
                        return U.rgba(0, 0, 0, 1);

                    if (isOccupied)
                        return U.rgba(255, 255, 255, 1);

                    return "#999999";
                }
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: Text.AlignHCenter

                font {
                    family: "Hack Nerd Font Mono"
                    pixelSize: Config.em(1.1)
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: isFocused ? Qt.ArrowCursor : Qt.PointingHandCursor
                    onClicked: {
                        if (isFocused)
                            return;

                        focusWorkspace(root.modelData.id);
                    }
                    onEntered: {
                        root.hover = true;
                    }
                    onExited: {
                        root.hover = false;
                    }
                }
            }

            Behavior on color {
                enabled: Config.animations
                ColorAnimation {
                    target: root
                    duration: 200
                }
            }
        }
    }
}
