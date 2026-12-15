pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Caelestia.Services
import Caelestia.State
import qs.services
import qs.components.misc

Scope {
    id: overview
    property bool opened: false
    property var output
    function toggle(): void {
        if (opened || SessionManager.locked) {
            opened = false;
            return;
        }
        output = Quickshell.screens.find(s => s.name === Hypr.focusedMonitor?.name) ?? Quickshell.screens[0];
        Hyprland.refreshToplevels();
        opened = true;
    }
    function choose(n: int): void {
        opened = false;
        Hypr.focusWorkspace(n);
    }
    CustomShortcut {
        name: "iceOverview"
        description: "Áreas de trabalho"
        onPressed: overview.toggle()
    }
    Connections {
        target: SessionManager
        function onLockRequested(): void { overview.opened = false }
    }
    LazyLoader {
        active: overview.opened
        PanelWindow {
            id: overlay
            screen: overview.output
            anchors { top: true; bottom: true; left: true; right: true }
            color: "#ec0c1019"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "arch-ice-overview"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            MouseArea {
                anchors.fill: parent
                focus: true
                onClicked: overview.opened = false
                Keys.onPressed: event => {
                    if (event.isAutoRepeat) return;
                    if (event.key === Qt.Key_Escape) overview.opened = false;
                    else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_9) overview.choose(event.key - Qt.Key_0);
                }
            }
            Grid {
                id: tiles
                anchors.centerIn: parent
                columns: 3
                spacing: 15
                readonly property real ratio: Math.min(0.275, 480 / overlay.width)
                Repeater {
                    model: 9
                    delegate: Rectangle {
                        id: tile
                        required property int index
                        readonly property int number: index + 1
                        readonly property var clients: Hypr.toplevelsForWs(String(number))
                        readonly property var apps: [...new Set(clients.map(c => c.lastIpcObject.class))]
                        width: Math.round(overlay.width * tiles.ratio)
                        height: Math.round(overlay.height * tiles.ratio)
                        radius: 14
                        clip: true
                        readonly property bool selected: hover.hovered || Hypr.activeWsNumber === number
                        color: selected ? "#ffffff" : "#394354"
                        Timer {
                            id: highlight
                            interval: 3500
                            running: tile.selected
                        }
                        onSelectedChanged: if (selected) highlight.restart()
                        Rectangle {
                            anchors.centerIn: parent
                            visible: tile.selected && highlight.running
                            width: Math.hypot(tile.width,tile.height)
                            height: width
                            gradient: Gradient {
                                GradientStop { position: 0; color: "white" }
                                GradientStop { position: 0.34; color: "#68cbff" }
                                GradientStop { position: 0.62; color: "white" }
                                GradientStop { position: 1; color: "#9de3ff" }
                            }
                            RotationAnimation on rotation {
                                running: tile.selected && highlight.running
                                from: 0; to: 360; duration: 980; loops: Animation.Infinite
                            }
                        }
                        Item {
                            id: preview
                            anchors.fill: parent
                            anchors.margins: 3
                            clip: true
                            // Downsample the composite, then interpolate it back to thumbnail size.
                            layer.enabled: true
                            layer.smooth: true
                            layer.textureSize: Qt.size(Math.round(width / 5), Math.round(height / 5))
                            Image {
                                anchors.fill: parent
                                source: Wallpapers.current
                                sourceSize: Qt.size(160, 90)
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                            }
                            Repeater {
                                model: tile.clients
                                delegate: Rectangle {
                                    id: frame
                                    required property var modelData
                                    readonly property var info: modelData.lastIpcObject
                                    x: (info.at[0] - overlay.screen.x) * preview.width / overlay.width
                                    y: (info.at[1] - overlay.screen.y) * preview.height / overlay.height
                                    width: Math.max(1, info.size[0] * preview.width / overlay.width)
                                    height: Math.max(1, info.size[1] * preview.height / overlay.height)
                                    color: "#38465c"
                                    z: info.floating ? 1 : 0
                                    ScreencopyView {
                                        anchors.centerIn: parent
                                        captureSource: frame.modelData.wayland ?? null
                                        live: false
                                        paintCursor: false
                                        constraintSize: Qt.size(frame.width, frame.height)
                                    }
                                }
                            }
                        }
                        Rectangle {
                            anchors.fill: preview
                            color: hover.hovered ? "#1708101e" : "#5008101e"
                        }
                        Rectangle {
                            x: 12; y: 12; width: 28; height: 28; radius: 14
                            color: "#ce101520"
                            Text { anchors.centerIn: parent; text: tile.number; color: "white"; font.bold: true }
                        }
                        Row {
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 12
                            spacing: 3
                            Repeater {
                                model: tile.apps
                                delegate: Image {
                                    required property string modelData
                                    width: Math.max(1, Math.min(27, (tile.width - 65) / tile.apps.length - 3))
                                    height: width
                                    source: Quickshell.iconPath(DesktopEntries.heuristicLookup(modelData)?.icon || "application-x-executable")
                                }
                            }
                        }
                        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: overview.choose(tile.number) }
                    }
                }
            }
        }
    }
}
