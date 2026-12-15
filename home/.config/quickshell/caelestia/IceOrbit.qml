pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import Caelestia.Services
import Caelestia.State
import qs.services
import qs.components.misc

Scope {
    id: orbit
    property bool opened: false
    CustomShortcut {
        name: "iceOrbit"
        description: "Órbita de janelas"
        onPressed: orbit.opened = !orbit.opened && !SessionManager.locked
    }
    Connections {
        target: SessionManager
        function onLockRequested(): void { orbit.opened = false }
    }
    LazyLoader {
        active: orbit.opened
        PanelWindow {
            id: sky
            screen: Quickshell.screens.find(s => s.name === Hypr.focusedMonitor?.name) ?? Quickshell.screens[0]
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "arch-ice-orbit"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            color: "#050713"
            readonly property real radius: Math.min(width,height)*0.355
            property real phase: 0
            NumberAnimation on phase {
                from: 0; to: Math.PI*2; duration: 26000
                loops: Animation.Infinite
            }
            MouseArea {
                anchors.fill: parent
                focus: true
                Keys.onEscapePressed: orbit.opened = false
                onClicked: orbit.opened = false
            }
            Canvas {
                width: parent.width + 120
                height: parent.height + 90
                x: -60 + 56*Math.sin(sky.phase)
                y: -45 + 42*Math.cos(sky.phase)
                onPaint: {
                    const c = getContext("2d");
                    const glow = c.createRadialGradient(width/2,height/2,0,width/2,height/2,height*0.72);
                    glow.addColorStop(0,"#234667"); glow.addColorStop(0.45,"#141b39"); glow.addColorStop(1,"#040611");
                    c.fillStyle=glow; c.fillRect(0,0,width,height);
                    for(let i=0;i<750;i++){
                        const r=0.5+Math.pow(Math.random(),6)*2;
                        c.fillStyle=i%3 ? "#9bbddc" : "#ffffff";
                        c.fillRect(Math.random()*width,Math.random()*height,r,r);
                    }
                }
            }
            Repeater {
                model: 42
                delegate: Rectangle {
                    required property int index
                    width: 1 + index%3; height: width; radius: 2
                    color: "#d8f2ff"
                    opacity: 0.6+0.36*Math.sin(sky.phase*7+index)
                    x: ((index*193 + sky.phase*sky.width/(2*Math.PI)) % sky.width)
                    y: (index*137)%sky.height
                }
            }
            Rectangle {
                id: meteor
                width: 160; height: 2; radius: 1; rotation: -30
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop {position:0;color:"white"}
                    GradientStop {position:1;color:"transparent"}
                }
                property real flight: 0
                property real origin: 0.78
                x: sky.width*(origin-flight*0.55)
                y: -50+sky.width*flight*0.32
                opacity: Math.sin(flight*Math.PI)
                SequentialAnimation on flight {
                    loops: Animation.Infinite
                    PauseAnimation {duration: 2400}
                    ScriptAction {script: meteor.origin = 0.35 + Math.random()*0.65}
                    NumberAnimation {from:0;to:1;duration:820}
                }
            }
            Rectangle {
                anchors.centerIn: parent
                width: sky.radius*2; height: width; radius: width/2
                color: "transparent"; border.color: "#359adfff"
            }
            Rectangle {
                anchors.centerIn: parent
                width: sky.radius*0.41; height: width; radius: width/2
                color: "#293e5875"; border.color: "#77c9eaff"
                IceAvatar { anchors.fill: parent; anchors.margins: 1 }
            }
            Repeater {
                id: planets
                model: ToplevelManager.toplevels.values
                delegate: Rectangle {
                    id: card
                    required property var modelData
                    required property int index
                    readonly property real angle: sky.phase+2*Math.PI*index/Math.max(1,planets.count)
                    width: Math.max(24, Math.min(sky.radius*0.68,sky.radius*5/Math.max(1,planets.count)))
                    height: width*0.63
                    x: (sky.width-width)/2+sky.radius*Math.cos(angle)
                    y: (sky.height-height)/2+sky.radius*Math.sin(angle)
                    radius: 10; color: "#111b2c"
                    border.color: pointer.containsMouse ? "#ffffff" : "#82bde2ff"
                    ScreencopyView {
                        id: shot
                        anchors.centerIn: parent
                        captureSource: card.modelData
                        live: false
                        paintCursor: false
                        constraintSize: Qt.size(card.width-10,card.height-10)
                    }
                    Image {
                        width: Math.min(30,card.height*0.5); height: width
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: shot.hasContent ? parent.height-height*0.68 : (parent.height-height)/2
                        source: Quickshell.iconPath(DesktopEntries.heuristicLookup(card.modelData.appId)?.icon || "application-x-executable")
                    }
                    MouseArea {
                        id: pointer
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { card.modelData.activate(); orbit.opened = false }
                    }
                }
            }
        }
    }
}
