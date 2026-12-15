pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import QtQuick.Layouts
import QtMultimedia
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Caelestia.Services
import Caelestia.State

Scope {
    id: saver

    readonly property var localSong: showing && IceAudio.player?.playing ? IceAudio.player : null
    readonly property var externalSong: showing && !localSong ? Players.list.find(p=>p.isPlaying) ?? null : null
    readonly property bool hasSong: !!(localSong || externalSong)
    property var bands: []
    property real elapsed: 0
    function stamp(sec) {
        const t=Math.max(0,Math.floor(sec||0))
        return Math.floor(t/60)+":"+String(t%60).padStart(2,"0")
    }
    Timer {
        running: !!saver.externalSong
        interval: 500; repeat:true; triggeredOnStart:true
        onTriggered: saver.elapsed=saver.externalSong?.position ?? 0
    }
    Process {
        running: saver.hasSong
        command: ["@HOME@/.local/bin/ice-spectrum"]
        stdout: SplitParser { onRead: line => saver.bands=line.split(",").map(Number) }
    }
    property bool showing: false
    property bool presented: false
    property real cpu: -1
    property real ram: -1
    property real previousTotal: -1
    property real previousIdle: 0

    property string uptime: ""
    property string hostName: ""
    FileView {
        path: "/etc/hostname"
        onLoaded: saver.hostName = text().trim()
    }
    readonly property var runningApps: {
        const apps = new Map();
        for (const win of ToplevelManager.toplevels.values) {
            if (!win.appId) continue;
            const entry = DesktopEntries.heuristicLookup(win.appId);
            apps.set(entry?.id || win.appId, entry?.icon || "application-x-executable");
        }
        return Array.from(apps.values());
    }

    function present(): void {
        if (SessionManager.locked || showing)
            return;
        closeDelay.stop();
        previousTotal = -1;
        cpu = -1;
        ram = -1;
        presented = true;
        showing = true;
    }

    function dismiss(immediate: bool): void {
        if (!presented)
            return;
        showing = false;
        if (immediate) {
            closeDelay.stop();
            presented = false;
        } else {
            closeDelay.restart();
        }
    }

    IdleMonitor {
        timeout: 60
        respectInhibitors: true
        enabled: !RuntimeState.inhibitIdle && !SessionManager.locked
        onIsIdleChanged: {
            if (isIdle)
                saver.present();
            else if (saver.showing)
                saver.dismiss(false);
        }
    }

    Connections {
        target: SessionManager
        function onLockRequested(): void { saver.dismiss(true); }
    }

    Timer {
        id: closeDelay
        interval: 480
        onTriggered: saver.presented = false
    }

    Timer {
        running: saver.showing
        repeat: true
        triggeredOnStart: true
        interval: 1000
        onTriggered: if (!usage.running) usage.running = true
    }

    Process {
        id: usage
        command: ["cat", "/proc/stat", "/proc/meminfo", "/proc/uptime"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!saver.showing)
                    return;
                const seconds = Number(text.trim().split("\n").pop().split(" ")[0]);
                const minutes = Math.floor(seconds / 60);
                saver.uptime = Math.floor(minutes / 60) + "h " + String(minutes % 60).padStart(2, "0") + "min";
                const sample = /^cpu\s+(.+)$/m.exec(text);
                if (sample) {
                    const fields = sample[1].trim().split(/\s+/).slice(0, 8).map(Number);
                    const total = fields.reduce((sum, time) => sum + time, 0);
                    const idle = fields[3] + (fields[4] ?? 0);
                    if (saver.previousTotal >= 0 && total > saver.previousTotal) {
                        const load = 1 - (idle - saver.previousIdle) / (total - saver.previousTotal);
                        saver.cpu = 100 * Math.max(0, Math.min(1, load));
                    }
                    saver.previousTotal = total;
                    saver.previousIdle = idle;
                }

                const totalMem = /^MemTotal:\s+(\d+)/m.exec(text);
                const freeMem = /^MemAvailable:\s+(\d+)/m.exec(text);
                if (totalMem && freeMem)
                    saver.ram = 100 * (1 - Number(freeMem[1]) / Number(totalMem[1]));
            }
        }
    }

    IpcHandler {
        target: "iceIdle"
        function start(): void { saver.present(); }
        function stop(): void { if (saver.showing) saver.dismiss(false); }
        function state(): string {
            if (saver.showing)
                return "active";
            return saver.presented ? "closing" : "hidden";
        }
    }

    LazyLoader {
        active: saver.presented

        Variants {
            model: Quickshell.screens

            PanelWindow {
                id: window
                required property ShellScreen modelData

                screen: modelData
                anchors { top: true; bottom: true; left: true; right: true }
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.namespace: "arch-ice-idle"
                WlrLayershell.keyboardFocus: saver.showing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
                color: "transparent"
                surfaceFormat.opaque: false

                Item {
                    id: canvas
                    anchors.fill: parent
                    opacity: 0
                    focus: saver.showing
                    Component.onCompleted: {
                        opacity = saver.showing ? 1 : 0;
                        forceActiveFocus();
                    }

                    Connections {
                        target: saver
                        function onShowingChanged(): void {
                            canvas.opacity = saver.showing ? 1 : 0;
                            if (saver.showing)
                                canvas.forceActiveFocus();
                        }
                    }

                    Behavior on opacity {
                        NumberAnimation { duration: saver.showing ? 350 : 440; easing.type: Easing.InOutCubic }
                    }

                    Keys.onPressed: event => {
                        if (!saver.showing)
                            return;
                        event.accepted = true;
                        saver.dismiss(false);
                    }

                    Rectangle { anchors.fill: parent; color: "#081320" }

                    Item {
                        anchors.fill: parent
                        scale: saver.showing ? 1 : 1.045
                        Behavior on scale { NumberAnimation { duration: 460; easing.type: Easing.OutCubic } }

                        Image {
                            anchors.fill: parent
                            source: "assets/arch-ice/aurora-base.png"
                            fillMode: Image.PreserveAspectCrop
                        }

                        Loader {
                            id: video
                            anchors.fill: parent
                            active: window.modelData === Quickshell.screens[0]

                            sourceComponent: VideoOutput {
                                id: output
                                fillMode: VideoOutput.PreserveAspectCrop

                                MediaPlayer {
                                    id: playback
                                    source: "assets/arch-ice/aurora-idle.mp4"
                                    videoOutput: output
                                    loops: MediaPlayer.Infinite
                                    Component.onCompleted: if (saver.showing) play()

                                }

                                Connections {
                                    target: saver
                                    function onShowingChanged(): void {
                                        if (saver.showing)
                                            playback.play();
                                        else
                                            playback.pause();
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        gradient: Gradient {
                            GradientStop { position: 0; color: "#b207111d" }
                            GradientStop { position: 0.45; color: "#0507111d" }
                            GradientStop { position: 1; color: "#e6091422" }
                        }
                    }

                    Loader {
                        active: saver.hasSong
                        anchors.fill: parent
                        sourceComponent: Item {
                            IdleWaves {
                                width: parent.width
                                height: Math.min(140,parent.height*.16)
                                bands: saver.bands
                            }
                            Column {
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: parent.height*.067
                                width: parent.width*.58
                                spacing: 6
                                Text {
                                    width: parent.width; horizontalAlignment: Text.AlignHCenter
                                    text: saver.localSong?.title || saver.externalSong?.trackTitle || "Música"
                                    textFormat: Text.PlainText; elide: Text.ElideRight
                                    font.pixelSize: 18; color: "white"
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    readonly property real total: saver.localSong ? saver.localSong.durationMs/1000 : saver.externalSong?.length ?? 0
                                    text: saver.stamp(saver.localSong ? saver.localSong.positionMs/1000 : saver.elapsed)+(total>0 ? "  /  "+saver.stamp(total) : "")
                                    color: "#c0ddf7"; font.pixelSize: 14
                                }
                            }
                        }
                    }
                    Text {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.margins: 24
                        text: saver.hostName
                        color: "#d2deeb"
                        font.pixelSize: 13
                    }

                    Column {
                        anchors.centerIn: parent
                        spacing: 10
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 82; height: 82; radius: 41
                            color: "#24191f2d"
                            border.color: "#50ffffff"
                            IceAvatar { anchors.fill: parent; anchors.margins: 1 }
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "@NAME@"
                            color: "#ffffff"
                            font.pixelSize: 28
                            font.weight: Font.Medium
                        }
                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 15
                            IceGauge { value: saver.cpu; iconName: "cpu"; tint: "#9ce2ff" }
                            IceGauge { value: saver.ram; iconName: "memory-stick"; tint: "#c7baff" }
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: saver.uptime ? "Uptime  " + saver.uptime : ""
                            color: "#c8d7e8"
                            font.pixelSize: 12
                        }
                    }

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.right: parent.right
                        anchors.rightMargin: 22
                        visible: saver.runningApps.length > 0
                        readonly property int slot: Math.max(1, Math.min(44, Math.floor((parent.height - 84) / Math.max(1, saver.runningApps.length))))
                        width: 54
                        height: icons.height + 14
                        radius: 26
                        color: "#85141923"
                        border.color: "#40ffffff"
                        Column {
                            id: icons
                            anchors.centerIn: parent
                            Repeater {
                                model: saver.runningApps
                                delegate: Item {
                                    required property string modelData
                                    width: 40
                                    height: icons.parent.slot
                                    Image {
                                        anchors.centerIn: parent
                                        width: Math.min(32, parent.height * 0.82)
                                        height: width
                                        source: Quickshell.iconPath(parent.modelData)
                                        smooth: true
                                    }
                                }
                            }
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: saver.showing ? Qt.BlankCursor : Qt.ArrowCursor
                    acceptedButtons: Qt.AllButtons
                    property bool hasPosition: false
                    property point origin

                    onPositionChanged: mouse => {
                        if (!saver.showing)
                            return;
                        if (!hasPosition) {
                            hasPosition = true;
                            origin = Qt.point(mouse.x, mouse.y);
                        } else if (Math.abs(mouse.x - origin.x) + Math.abs(mouse.y - origin.y) > 4) {
                            saver.dismiss(false);
                        }
                    }
                    onPressed: if (saver.showing) saver.dismiss(false)
                    onWheel: event => {
                        event.accepted = true;
                        if (saver.showing)
                            saver.dismiss(false);
                    }
                }
            }
        }
    }
}
