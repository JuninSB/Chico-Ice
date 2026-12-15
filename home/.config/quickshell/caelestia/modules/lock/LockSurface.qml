pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import QtQuick.Effects
import QtQuick.Controls as Controls
import QtMultimedia as AV
import qs.modules.lock.center as Fields
import "../.." as Ice
import Quickshell.Wayland
import Caelestia.Config
import Caelestia.Multimedia
import Caelestia.State
import qs.components
import qs.services

WlSessionLockSurface {
    id: root

    required property WlSessionLock lock
    required property Pam pam

    readonly property alias unlocking: unlockAnim.running

    contentItem.Config.screen: screen.name
    contentItem.Tokens.screen: screen.name

    color: "transparent"

    Connections {
        function onUnlock(): void {
            unlockAnim.start();
        }

        target: root.lock
    }

    SequentialAnimation {
        id: unlockAnim
        NumberAnimation { target: scene; property: "opacity"; to: 0; duration: 200 }
        PropertyAction { target: root.lock; property: "locked"; value: false }
    }
    Item {
        id: scene
        anchors.fill: parent
        readonly property var audio: IceAudio.player
        Image {
            anchors.fill: parent
            source: "../../assets/arch-ice/aurora-base.png"
            fillMode: Image.PreserveAspectCrop
        }
        AV.VideoOutput {
            id: screenVideo
            anchors.fill: parent
            fillMode: AV.VideoOutput.PreserveAspectCrop
        }
        AV.MediaPlayer {
            source: "../../assets/arch-ice/aurora-idle.mp4"
            videoOutput: screenVideo
            autoPlay: true
            loops: AV.MediaPlayer.Infinite
        }
        Rectangle { anchors.fill: parent; color: "#50070c16" }
        Ice.WaveCanopy {
            anchors.top: parent.top
            width: parent.width
            height: Math.min(150,parent.height*0.19)
            track: scene.audio?.selected ?? ""
            positionMs: scene.audio?.positionMs ?? 0
            base: "file://@HOME@/.cache/arch-ice-main/"
            playing: scene.audio?.playing ?? false
        }
        Column {
            width: Math.min(320,parent.width-24)
            anchors.verticalCenter: parent.verticalCenter
            x: (right.visible ? parent.width*0.265 : parent.width/2)-width/2
            spacing: 14
            Ice.IceAvatar { anchors.horizontalCenter: parent.horizontalCenter; width:92; height:92 }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text:"@NAME@"; font.pixelSize:28; color:"white" }
            Fields.PasswordInput {
                anchors.horizontalCenter: parent.horizontalCenter
                centerScale: 1
                centerWidth: Math.round(parent.width*1.2)
                lock: root
            }
            Fields.StateMessage { width: parent.width; pam: root.pam }
        }
        Column {
            id: right
            visible: parent.width >= 760 && parent.height >= 510
            width: Math.min(310,parent.width*0.30,parent.height*0.39)
            anchors.right: parent.right
            anchors.rightMargin: parent.width*0.085
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12
            Rectangle {
                width: parent.width; height: 152
                color: "#98131924"; radius: 19; border.color: "#35ffffff"
                Image {
                    id: cover
                    x: 16; y: 14; width: 42; height: 42
                    source: scene.audio?.coverUrl ?? ""
                }
                Text {
                    x: cover.status === Image.Ready ? 70 : 18; y: 26
                    width: parent.width-x-12
                    text: scene.audio?.title ?? "Main"
                    textFormat: Text.PlainText
                    color: "white"; elide: Text.ElideRight; font.pixelSize: 14
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 62; spacing: 14
                    Repeater {
                        model: ["skip-back",scene.audio?.playing ? "pause" : "play","skip-forward"]
                        delegate: Rectangle {
                            required property string modelData
                            required property int index
                            width: 40; height: 40; radius: 20; color: "#24ffffff"
                            Image { anchors.centerIn: parent; sourceSize: Qt.size(20,20); source: scene.audio?.icons[parent.modelData] ?? "" }
                            TapHandler { onTapped: parent.index === 1 ? scene.audio.toggle() : scene.audio.moveBy(parent.index-1) }
                        }
                    }
                }
                Item {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: 10
                    height: 32
                    Image {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 7
                        sourceSize: Qt.size(19,19)
                        source: scene.audio?.icons[scene.audio?.silenced ? "volume-x" : "volume-2"] ?? ""
                        TapHandler { onTapped: if (scene.audio) scene.audio.silenced = !scene.audio.silenced }
                    }
                    Controls.Slider {
                        id: gain
                        anchors.fill: parent
                        anchors.leftMargin: 34
                        anchors.rightMargin: 48
                        focusPolicy: Qt.NoFocus
                        Accessible.name: "Volume da música"
                        from: 0; to: 100; stepSize: 1; live: true
                        value: scene.audio?.volumePercent ?? 0
                        onMoved: scene.audio?.setMusicVolume(value)
                        background: Rectangle {
                            x: gain.leftPadding; y: gain.height/2-2
                            width: gain.availableWidth; height: 4; radius: 2; color: "#40ffffff"
                            Rectangle { width: parent.width*gain.visualPosition; height: 4; radius: 2; color: "#97d9ff" }
                        }
                        handle: Rectangle {
                            width: 12; height: 12; radius: 6; color: "white"
                            x: gain.leftPadding+gain.visualPosition*(gain.availableWidth-width)
                            y: gain.height/2-6
                        }
                    }
                    Text {
                        anchors.right: parent.right; anchors.rightMargin: 4
                        anchors.verticalCenter: parent.verticalCenter
                        color: "#deeaff"; font.pixelSize: 12
                        text: (scene.audio?.silenced ? 0 : Math.round(gain.value)) + "%"
                    }
                }
            }
            Rectangle {
                width: parent.width; height: width; radius: 21
                color: "#65131924"; border.color: "#38ffffff"
                NotifDock { lock: root }
            }
        }
        Controls.Button {
            id: powerKey
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.margins: 26
            width: 44; height: 44
            Accessible.name: "Energia"
            background: Rectangle { radius:22; color: powerKey.hovered ? "#66ffffff" : "#76162130" }
            contentItem: Item { Image { anchors.centerIn:parent; source:"../../energy/power.svg"; sourceSize:Qt.size(22,22) } }
            onClicked: powerOverlay.active=true
        }
        Loader {
            id: powerOverlay
            anchors.fill: parent
            active: false
            focus: active
            sourceComponent: Ice.IcePower {
                onDismiss: powerOverlay.active=false
                onRequest: mode => Quickshell.execDetached(["systemctl",mode==="shutdown" ? "poweroff" : mode])
            }
        }
    }
}
