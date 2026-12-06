import QtQuick
import qs
import qs.Common

Item {
    id: base

    property string icon: "?"
    property color iconColor: U.rgba(0, 255, 0, 1)
    property string module: ""
    property real size: Config.em(1)
    property string tooltip: ""
    property bool tooltipEnabled: base.tooltip.length > 0
    property int topPadding: -2
    property var onClicked

    implicitHeight: Config.em(1)
    implicitWidth: icon.width
    visible: isPrimary && Config.enabled(module)

    Text {
        id: icon

        antialiasing: false
        color: base.iconColor
        font.pixelSize: base.size
        text: base.icon
        topPadding: (Config.em(1) - base.size) + base.topPadding

        MouseArea {
            id: mouse

            anchors.fill: base.tooltip != "" ? icon : null
            hoverEnabled: true

            onClicked: {
                if (base.onClicked) {
                    base.onClicked();
                }
            }
        }

        BarTooltip {
            anchorItem: icon
            centerX: mouse.mouseX
            show: mouse.containsMouse && base.tooltipEnabled
            text: base.tooltip
        }
    }
}
