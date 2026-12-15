import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Widgets
import qs
import qs.Services

Rectangle {
    id: popup

    required property var modelData
    property bool isMarkdown: markdownApps.indexOf(modelData.appName) !== -1
    readonly property list<string> markdownApps: ["WebCord"]
    property real padding: Config.em(0.5)
    // Image-only notifications (an image hint, no body) show the image large
    // instead of as a small icon beside the text.
    readonly property bool largeImage: !!modelData.image && !modelData.body && imageSource.status !== Image.Error
    readonly property real maxImageHeight: Config.em(14)

    radius: Config.em(0.75)
    implicitHeight: container.height + padding * 2

    Row {
        id: container

        height: (largeImage ? content.height : Math.max(content.height, icon.height)) + popup.padding
        y: popup.padding
        x: popup.padding
        spacing: 10

        IconImage {
            id: icon

            visible: !popup.largeImage

            source: {
                if (modelData.image)
                    return modelData.image;
                if (modelData.appIcon)
                    return Quickshell.iconPath(modelData.appIcon);
                return Quickshell.iconPath("dialog-information-symbolic");
            }
            y: 5
            implicitSize: Config.em(2.2)

            layer.enabled: U.isSymbolic(icon.source)
            layer.effect: MultiEffect {
                brightness: 1.0
                colorization: 1.0
                colorizationColor: "#dfdfdf"
            }
        }

        Column {
            id: content

            y: 0
            width: popup.width - 2 * popup.padding - (popup.largeImage ? 0 : icon.implicitSize + container.spacing * 2)
            height: imageBox.height + summary.height + (body.visible ? body.height : 0) + actionsContainer.height

            Item {
                id: imageBox

                // Natural aspect ratio of the image; square until the size is known so the box never collapses.
                readonly property real ratio: imageSource.implicitWidth > 0 && imageSource.implicitHeight > 0 ? imageSource.implicitHeight / imageSource.implicitWidth : 1
                readonly property real imageHeight: Math.min(popup.maxImageHeight, width * ratio)

                visible: popup.largeImage
                width: content.width
                height: visible ? imageHeight + Config.em(0.4) : 0

                ClippingRectangle {
                    id: bigImage

                    anchors.horizontalCenter: parent.horizontalCenter
                    color: "transparent"
                    radius: Config.em(0.5)
                    width: imageSource.paintedWidth > 0 ? imageSource.paintedWidth : imageBox.width
                    height: imageBox.imageHeight

                    Image {
                        id: imageSource

                        anchors.centerIn: parent
                        width: imageBox.width
                        height: imageBox.imageHeight
                        // image-path hints are served by Quickshell's icon provider, which renders at 100x100 unless a
                        // size is requested. Ask for the on-screen size (both dimensions; the aspect ratio is kept).
                        sourceSize: Qt.size(Math.round(imageBox.width * Screen.devicePixelRatio), Math.round(popup.maxImageHeight * Screen.devicePixelRatio))
                        fillMode: Image.PreserveAspectFit
                        source: popup.modelData.image ?? ""
                    }
                }
            }

            Text {
                id: summary

                anchors.leftMargin: Config.em(0.1)
                clip: true
                color: U.rgba(250, 250, 250, 1.0)
                font.bold: true
                font.pixelSize: Config.em(0.9)
                text: modelData.summary
                textFormat: isMarkdown ? Text.MarkdownText : Text.StyledText
                width: content.width
            }

            Text {
                id: body

                visible: text.length > 0
                color: U.rgba(250, 250, 250, 1)
                font.pixelSize: Config.em(0.8)
                linkColor: U.rgba(120, 120, 255, 1)
                maximumLineCount: 8
                text: modelData.body
                textFormat: isMarkdown ? Text.MarkdownText : Text.StyledText
                width: content.width
                wrapMode: Text.Wrap
            }

            Rectangle {
                id: actionsContainer

                visible: {
                    if (modelData.appName === "WebCord")
                        return false;
                    return modelData.actions.count > 0;
                }
                height: visible ? Config.em(1.6) + 10 : 0
                width: content.width
                color: "transparent"

                RowLayout {
                    id: actions

                    y: 10
                    height: Config.em(1.6)
                    width: content.width

                    Repeater {
                        model: modelData.actions

                        Rectangle {
                            id: button

                            required property var modelData
                            required property real index
                            property bool hover: false

                            Layout.fillWidth: true
                            height: actions.height
                            radius: Config.em(0.2)
                            color: hover ? U.rgba(200, 200, 200, 0.7) : U.rgba(200, 200, 200, 0.3)

                            Text {
                                anchors.fill: parent
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                color: "white"
                                font.pixelSize: Config.em(1)
                                text: modelData.text
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    NotificationService.invokeAction(popup.modelData.id, modelData.identifier);
                                }
                                onEntered: button.hover = true
                                onExited: button.hover = false
                            }
                        }
                    }
                }
            }
        }
    }
}
