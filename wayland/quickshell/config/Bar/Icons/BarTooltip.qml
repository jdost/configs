import QtQuick
import Quickshell
import qs

// Tooltip that is horizontally centered on `centerX` (anchorItem coordinates) and
// slides along the screen edge when it can't be centered.
PopupWindow {
    id: root

    required property Item anchorItem
    property real centerX: anchorItem.width / 2
    property real horizontalPadding: Config.em(0.7)
    property real verticalPadding: 4
    property bool show: false
    property string text

    property real fade: 0

    anchor {
        adjustment: PopupAdjustment.SlideX | PopupAdjustment.FlipY
        gravity: Edges.Bottom | Edges.Right
        window: root.anchorItem.QsWindow.window

        onAnchoring: {
            const pos = root.anchorItem.QsWindow.contentItem.mapFromItem(root.anchorItem, root.centerX - root.width / 2, root.anchorItem.height + 4);
            anchor.rect.x = pos.x;
            anchor.rect.y = pos.y;
        }
    }

    color: "transparent"
    implicitHeight: label.implicitHeight + verticalPadding * 2
    implicitWidth: label.implicitWidth + horizontalPadding * 2
    visible: fade > 0

    Behavior on fade {
        enabled: Config.animations

        NumberAnimation {
            duration: 250
        }
    }

    onShowChanged: {
        if (show)
            delay.restart();
        else {
            delay.stop();
            fade = 0;
        }
    }

    Timer {
        id: delay

        interval: 500

        onTriggered: root.fade = 1
    }

    Rectangle {
        anchors.fill: parent
        color: U.rgba(212, 212, 212, 0.65)
        opacity: root.fade
        radius: 15

        Text {
            id: label

            anchors.centerIn: parent
            color: U.rgba(17, 17, 17, 1)
            font.pixelSize: Config.em(0.7)
            text: root.text
        }
    }
}
