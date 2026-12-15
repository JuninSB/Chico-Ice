pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Services.SystemTray
import Quickshell.Wayland
import qs.services
import qs.components.misc
import qs.utils
import Quickshell.Hyprland
import qs.modules.bar.popouts as Pop

Scope {
    id: shell
    Component.onCompleted: IceAudio.player = musicPanel
    CustomShortcut {
        name: "iceWaves"
        description: "Barras da música"
        onPressed: IceAudio.bars = !IceAudio.bars
    }
    LazyLoader {
        active: IceAudio.bars && musicPanel.playing
        PanelWindow {
            anchors { top: true; left: true; right: true }
            implicitHeight: 78
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "arch-ice-bars"
            WlrLayershell.layer: WlrLayer.Top
            color: "transparent"
            mask: Region {}
            WaveCanopy {
                anchors.fill: parent
                base: musicPanel.imageBase
                track: musicPanel.selected
                playing: musicPanel.playing
                positionMs: musicPanel.positionMs
            }
        }
    }
    IceOverview { id: overview }
    CustomShortcut { name: "iceMediaMenu"; description: "Mídia"; onPressed: mediaPanel.opened = !mediaPanel.opened }
    CustomShortcut { name: "iceMediaPrev"; description: "Anterior"; onPressed: musicPanel.moveBy(-1) }
    CustomShortcut { name: "iceMediaPlay"; description: "Pausa"; onPressed: musicPanel.toggle() }
    CustomShortcut { name: "iceMediaNext"; description: "Próxima"; onPressed: musicPanel.moveBy(1) }
    PanelWindow {
        id: mediaPanel
        property bool opened: false
        visible: opened || slide.running
        anchors.left: true
        anchors.bottom: true
        margins.left: 12
        margins.bottom: 12
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "arch-ice-music"
        WlrLayershell.layer: WlrLayer.Overlay
        implicitWidth: 350
        implicitHeight: musicPanel.implicitHeight
        HyprlandFocusGrab {
            active: mediaPanel.opened
            windows: [mediaPanel]
            onCleared: mediaPanel.opened=false
        }
        IcePlayer {
            id: musicPanel
            playlist: "Main"
            y: mediaPanel.opened ? 0 : height
            Behavior on y { NumberAnimation { id: slide; duration: 215; easing.type: Easing.OutCubic } }
        }
    }

    signal openStart
    IpcHandler {
        target: "iceMenu"
        function toggle(): void {
            shell.openStart();
        }
    }
    property var pinned: []
    FileView {
        id: storage
        path: Paths.state + "/ice-dock.json"
        onLoaded: {
            const data = JSON.parse(text());
            if (Array.isArray(data))
                shell.pinned = data;
        }
    }
    function isPinned(id: string): bool {
        return pinned.some(a => appKey(a.id) === appKey(id));
    }
    function togglePin(id: string): void {
        const entry = DesktopEntries.heuristicLookup(id);
        if (!id || (!entry && !isPinned(id)))
            return;
        pinned = isPinned(id) ? pinned.filter(a => appKey(a.id) !== appKey(id)) : pinned.concat([
            {
                id: id,
                command: ""
            }
        ]);
        storage.setText(JSON.stringify(pinned));
    }

    function appKey(id: string): string {
        const name = id.toLowerCase().replace(/\.desktop$/, "");
        return ({
                "dolphin": "org.kde.dolphin",
                "konsole": "org.kde.konsole",
                "helium-browser": "helium",
                "org.kde.systemsettings": "systemsettings"
            })[name] ?? name;
    }

    readonly property var apps: {
        const result = pinned.map(app => ({
                    id: app.id,
                    command: app.command,
                    windows: []
                }));
        for (const win of ToplevelManager.toplevels.values) {
            if (!win.appId)
                continue;
            const id = appKey(win.appId);
            let item = result.find(app => appKey(app.id) === id);
            if (!item) {
                item = {
                    id: win.appId,
                    command: "",
                    windows: []
                };
                result.push(item);
            }
            item.windows.push(win);
        }
        return result;
    }

    function drawer(name: string): void {
        Quickshell.execDetached(["caelestia", "shell", "drawers", "toggle", name]);
    }

    function nexus(): void {
        Quickshell.execDetached(["caelestia", "shell", "nexus", "open"]);
    }

    component EdgePanel: PanelWindow {
        id: panel
        required property bool atTop
        property int openHeight: 40
        property bool revealed: false
        property bool held: false
        onHeldChanged: {
            if (held)
                pointerChanged(true);
            else
                dismiss.restart();
        }
        default property alias contents: body.data

        visible: revealed || hideAnimation.running
        color: "transparent"
        surfaceFormat.opaque: false
        WlrLayershell.namespace: atTop ? "arch-ice-top" : "arch-ice-dock"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        anchors.top: atTop
        anchors.bottom: !atTop
        anchors.left: atTop
        anchors.right: atTop
        implicitHeight: openHeight

        function pointerChanged(inside: bool): void {
            if (inside) {
                dismiss.stop();
                panel.revealed = true;
            } else {
                dismiss.restart();
            }
        }

        HoverHandler {
            id: panelHover
            blocking: false
            onHoveredChanged: panel.pointerChanged(hovered)
        }

        PanelWindow {
            screen: panel.screen
            implicitWidth: panel.implicitWidth
            implicitHeight: 5
            color: "transparent"
            surfaceFormat.opaque: false
            anchors.top: panel.atTop
            anchors.bottom: !panel.atTop
            anchors.left: panel.atTop
            anchors.right: panel.atTop
            WlrLayershell.namespace: panel.atTop ? "arch-ice-top-trigger" : "arch-ice-dock-trigger"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Ignore

            HoverHandler {
                id: triggerHover
                blocking: false
                onHoveredChanged: panel.pointerChanged(hovered)
            }
        }

        Timer {
            id: dismiss
            interval: 230
            onTriggered: {
                if (!panel.held && !triggerHover.hovered && !panelHover.hovered)
                    panel.revealed = false;
            }
        }

        Item {
            id: body
            anchors.fill: parent
            opacity: panel.revealed ? 1 : 0
            transform: Translate {
                y: panel.revealed ? 0 : (panel.atTop ? -13 : 26)
                Behavior on y {
                    NumberAnimation {
                        duration: panel.revealed ? 240 : 145
                        easing.type: panel.atTop ? Easing.OutCubic : Easing.OutBack
                    }
                }
            }
            Behavior on opacity {
                NumberAnimation {
                    id: hideAnimation
                    duration: panel.revealed ? 170 : 145
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    component Glass: Rectangle {
        radius: height / 2
        color: "#85141923"
        border.color: "#40ffffff"
        border.width: 1
    }

    component StatusButton: ToolButton {
        id: button
        property string glyph
        property string hint
        height: 32
        width: 31
        hoverEnabled: true
        ToolTip.visible: hovered
        ToolTip.text: hint
        ToolTip.delay: 600
        contentItem: Item {
            Image {
                anchors.centerIn: parent
                source: "assets/arch-ice/lucide/" + button.glyph + ".svg"
                sourceSize: Qt.size(17, 17)
            }
        }
        background: Rectangle {
            radius: 9
            color: button.hovered ? "#22ffffff" : "transparent"
            Behavior on color {
                ColorAnimation {
                    duration: 135
                }
            }
        }
    }

    Variants {
        model: Quickshell.screens

        Scope {
            id: monitor
            required property ShellScreen modelData

            Connections {
                target: shell
                function onOpenStart() {
                    if (!Hypr.focusedMonitor || Hypr.focusedMonitor.name === monitor.modelData.name)
                        menu.toggle("apps");
                }
            }

            PanelWindow {
                id: menu
                screen: monitor.modelData
                property string mode: ""
                property string selectedId: ""
                property int offset: 0
                readonly property bool fromDock: mode === "pin"
                readonly property bool start: mode === "apps"
                function closeMenu() {
                    mode = "";
                }
                function toggle(name: string) {
                    mode = mode === name ? "" : name;
                }
                onModeChanged: {
                    stateInfo.currentName = mode;
                    if (mode === "network" && Nmcli.wifiEnabled)
                        Nmcli.rescanWifi();
                    if (start) {
                        search.clear();
                        list.currentIndex = 0;
                        Qt.callLater(() => search.forceActiveFocus());
                    }
                }
                visible: mode !== ""
                color: "transparent"
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.namespace: "arch-ice-menu"
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
                anchors.top: !fromDock
                anchors.bottom: fromDock
                anchors.left: start || fromDock
                anchors.right: !start && !fromDock
                margins.top: 50
                margins.bottom: 89
                margins.left: fromDock ? Math.max(8, Math.min(screen.width - implicitWidth - 8, offset - implicitWidth / 2)) : 10
                margins.right: 10
                implicitWidth: fromDock ? 212 : start ? 348 : Math.max(332, pane.implicitWidth)
                implicitHeight: fromDock ? 58 : start ? Math.min(458, screen.height - 80) : Math.min(screen.height - 80, Math.max(80, pane.implicitHeight))
                HyprlandFocusGrab {
                    active: menu.visible
                    windows: menu.fromDock ? [menu, dock] : [menu, top]
                    onCleared: menu.closeMenu()
                }
                Pop.PopoutState {
                    id: stateInfo
                    hasCurrent: menu.visible
                    onDetachRequested: mode => {
                        menu.closeMenu();
                        shell.nexus();
                    }
                }
                Rectangle {
                    anchors.fill: parent
                    color: "#f5171b23"
                    border.color: "#30ffffff"
                    radius: 18
                    focus: true
                    Keys.onEscapePressed: menu.closeMenu()
                    Flickable {
                        anchors.fill: parent
                        clip: true
                        visible: !menu.start && !menu.fromDock
                        contentHeight: pane.implicitHeight
                        boundsBehavior: Flickable.StopAtBounds
                        ScrollBar.vertical: ScrollBar {}
                        Pop.Content {
                            id: pane
                            popouts: stateInfo
                            width: parent.width
                            height: implicitHeight
                        }
                    }
                    Button {
                        id: pinButton
                        enabled: shell.isPinned(menu.selectedId) || !!DesktopEntries.heuristicLookup(menu.selectedId)
                        visible: menu.fromDock
                        anchors.fill: parent
                        anchors.margins: 6
                        hoverEnabled: true
                        background: Rectangle {
                            radius: 13
                            color: pinButton.hovered ? "#22ffffff" : "transparent"
                        }
                        contentItem: Text {
                            text: !pinButton.enabled ? "Sem atalho de aplicativo" : shell.isPinned(menu.selectedId) ? "Desafixar do dock" : "Fixar no dock"
                            verticalAlignment: Text.AlignVCenter
                            horizontalAlignment: Text.AlignHCenter
                            color: "#f5f8ff"
                            font.pixelSize: 14
                        }
                        onClicked: {
                            shell.togglePin(menu.selectedId);
                            menu.closeMenu();
                        }
                    }
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        visible: menu.start
                        spacing: 8
                        TextField {
                            id: search
                            Layout.fillWidth: true
                            Layout.preferredHeight: 40
                            leftPadding: 14
                            color: "white"
                            placeholderText: "Pesquisar aplicativos"
                            placeholderTextColor: "#aab4c5"
                            font.pixelSize: 14
                            background: Rectangle {
                                color: "#14ffffff"
                                radius: 12
                                border.color: "#20ffffff"
                            }
                            onTextChanged: list.currentIndex = 0
                            Keys.onDownPressed: list.incrementCurrentIndex()
                            Keys.onUpPressed: list.decrementCurrentIndex()
                            onAccepted: if (list.currentItem)
                                list.currentItem.launch()
                        }
                        ListView {
                            id: list
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds
                            model: menu.start ? DesktopEntries.applications.values.filter(a => a.name.toLowerCase().includes(search.text.trim().toLowerCase())).sort((a, b) => a.name.localeCompare(b.name)) : []
                            ScrollBar.vertical: ScrollBar {}
                            Text {
                                anchors.centerIn: parent
                                visible: list.count === 0
                                text: "Nenhum aplicativo encontrado"
                                color: "#c7ced9"
                            }
                            delegate: Rectangle {
                                id: result
                                required property var modelData
                                required property int index
                                width: list.width
                                height: 44
                                radius: 11
                                color: ListView.isCurrentItem ? "#20ffffff" : "transparent"
                                function launch() {
                                    modelData.execute();
                                    menu.closeMenu();
                                }
                                Image {
                                    x: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 26
                                    height: 26
                                    source: Quickshell.iconPath(result.modelData.icon || "application-x-executable")
                                }
                                Text {
                                    x: 48
                                    width: parent.width - 94
                                    anchors.verticalCenter: parent.verticalCenter
                                    elide: Text.ElideRight
                                    color: "white"
                                    font.pixelSize: 14
                                    text: result.modelData.name
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onPositionChanged: list.currentIndex = result.index
                                    onClicked: result.launch()
                                }
                                ToolButton {
                                    id: star
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 40
                                    height: 38
                                    readonly property bool pinned: shell.isPinned(result.modelData.id)
                                    Accessible.name: pinned ? "Desafixar do dock" : "Fixar no dock"
                                    background: Rectangle {
                                        radius: 10
                                        color: star.hovered ? "#20ffffff" : "transparent"
                                    }
                                    contentItem: Text {
                                        text: star.pinned ? "★" : "☆"
                                        color: star.pinned ? "#aadfff" : "#98a6ba"
                                        font.pixelSize: 17
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                    onClicked: shell.togglePin(result.modelData.id)
                                }
                            }
                        }
                    }
                }
            }

            EdgePanel {
                id: top
                held: menu.visible && !menu.fromDock
                atTop: true
                openHeight: 50
                screen: monitor.modelData
                property real cpu: 0
                property real ram: 0
                property real lastTotal: -1
                property real lastIdle: 0

                Timer {
                    interval: 1000
                    running: top.revealed
                    repeat: true
                    triggeredOnStart: true
                    onTriggered: if (!usage.running)
                        usage.running = true
                }

                Process {
                    id: usage
                    command: ["cat", "/proc/stat", "/proc/meminfo"]
                    stdout: StdioCollector {
                        onStreamFinished: {
                            const row = /^cpu\s+(.+)$/m.exec(text);
                            const mem = /^MemTotal:\s+(\d+)/m.exec(text);
                            const available = /^MemAvailable:\s+(\d+)/m.exec(text);
                            if (row) {
                                const fields = row[1].trim().split(/\s+/).slice(0, 8).map(Number);
                                const sum = fields.reduce((a, b) => a + b, 0);
                                const idle = fields[3] + (fields[4] ?? 0);
                                if (top.lastTotal >= 0 && sum > top.lastTotal)
                                    top.cpu = Math.max(0, 100 * (1 - (idle - top.lastIdle) / (sum - top.lastTotal)));
                                top.lastTotal = sum;
                                top.lastIdle = idle;
                            }
                            if (mem && available)
                                top.ram = 100 * (1 - Number(available[1]) / Number(mem[1]));
                        }
                    }
                }

                Glass {
                    anchors.fill: parent
                    anchors.margins: 6
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    Row {
                        id: quickActions
                        anchors.left: parent.left
                        anchors.leftMargin: 9
                        anchors.verticalCenter: parent.verticalCenter
                        StatusButton {
                            glyph: "layout-grid"
                            hint: "Aplicativos"
                            onClicked: menu.toggle("apps")
                        }
                        StatusButton {
                            glyph: "panels-top-left"
                            hint: "Visão geral • Super + G"
                            onClicked: overview.toggle()
                        }
                        ToolButton {
                            id: nowPlaying
                            visible: musicPanel.playing
                            width: top.screen.width >= 1100 ? 126 : 30
                            height: 32
                            background: Rectangle {radius: 12; color: nowPlaying.hovered ? "#24ffffff" : "transparent"}
                            contentItem: Text {
                                text: "♫  " + (nowPlaying.width > 32 ? musicPanel.title : "")
                                textFormat: Text.PlainText
                                verticalAlignment: Text.AlignVCenter
                                color: "#b9e3ff"
                                font.pixelSize: 12
                                elide: Text.ElideRight
                            }
                            onClicked: mediaPanel.opened = !mediaPanel.opened
                        }
                    }

                    Row {
                        id: workspaceRail
                        anchors.left: quickActions.right
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        Repeater {
                            model: top.screen.width >= 850 ? 5 : 3
                            delegate: Item {
                                id: workspacePill
                                required property int index
                                readonly property int countShown: top.screen.width >= 850 ? 5 : 3
                                readonly property int workspaceNumber: index + 1 + Math.max(0, Hypr.activeWsNumber - countShown)
                                readonly property bool current: Hypr.activeWsNumber === workspaceNumber
                                width: current ? 29 : 17
                                height: 32
                                Behavior on width {
                                    NumberAnimation {
                                        duration: 180
                                        easing.type: Easing.OutCubic
                                    }
                                }
                                Rectangle {
                                    anchors.centerIn: parent
                                    width: workspacePill.current ? 21 : 6
                                    height: 6
                                    radius: 3
                                    color: workspacePill.current || workspaceHover.hovered ? "#f4f8ff" : "#72ffffff"
                                    Behavior on width {
                                        NumberAnimation {
                                            duration: 180
                                            easing.type: Easing.OutCubic
                                        }
                                    }
                                }
                                HoverHandler {
                                    id: workspaceHover
                                }
                                TapHandler {
                                    onTapped: Hypr.dispatch("hl.dsp.focus({ workspace = '" + workspacePill.workspaceNumber + "' })")
                                }
                            }
                        }
                    }

                    Text {
                        anchors.left: workspaceRail.right
                        anchors.leftMargin: 15
                        anchors.right: dateText.left
                        anchors.rightMargin: 20
                        anchors.verticalCenter: parent.verticalCenter
                        visible: top.screen.width > 950
                        readonly property string appId: ToplevelManager.activeToplevel?.appId ?? ""
                        text: appId ? (DesktopEntries.heuristicLookup(appId)?.name || appId.split(".").pop()) : ""
                        color: "#ecf1fa"
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                    }
                    Text {
                        id: dateText
                        TapHandler {
                            onTapped: shell.drawer("sidebar")
                        }
                        anchors.centerIn: parent
                        color: "#ffffff"
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        text: Qt.locale("pt_BR").toString(clock.date, top.screen.width >= 950 ? "ddd  d MMM    HH:mm" : "HH:mm")
                        SystemClock {
                            id: clock
                            precision: SystemClock.Minutes
                        }
                    }
                    Item {
                        id: traySpace
                        anchors.left: dateText.right
                        anchors.leftMargin: 12
                        anchors.right: statusGroup.left
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        height: 32
                        clip: true
                        visible: width > 0
                        Row {
                            anchors.centerIn: parent
                            Repeater {
                                id: trayItems
                                model: SystemTray.items.values
                                delegate: ToolButton {
                                    id: trayButton
                                    required property var modelData
                                    width: Math.max(1, Math.min(28, Math.floor(traySpace.width / Math.max(1,trayItems.count))))
                                    height: 32
                                    padding: 0
                                    background: Rectangle { radius: 8; color: trayButton.hovered ? "#20ffffff" : "transparent" }
                                    contentItem: Item {
                                        Image {
                                            anchors.centerIn: parent
                                            width: Math.max(1, Math.min(19, trayButton.width * 0.84))
                                            height: width
                                            source: trayButton.modelData.icon
                                            fillMode: Image.PreserveAspectFit
                                        }
                                    }
                                    onClicked: modelData.activate()
                                    ToolTip.visible: hovered
                                    ToolTip.text: modelData.title
                                }
                            }
                        }
                    }
                    Row {
                        id: statusGroup
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 16
                        Row {
                            visible: top.screen.width >= 680
                            spacing: 12
                            IceGauge {
                                value: top.cpu
                                iconName: "cpu"
                                tint: "#9ce2ff"
                            }
                            IceGauge {
                                value: top.ram
                                iconName: "memory-stick"
                                tint: "#c7baff"
                            }
                        }
                        Row {
                            spacing: 1
                            StatusButton {
                                glyph: "wifi"
                                hint: "Conexões de rede"
                                onClicked: menu.toggle("network")
                            }
                            StatusButton {
                                glyph: Bluetooth.defaultAdapter?.enabled ? "bluetooth" : "bluetooth-off"
                                hint: "Bluetooth"
                                onClicked: menu.toggle("bluetooth")
                            }
                            StatusButton {
                                glyph: Audio.muted ? "volume-x" : "volume-2"
                                hint: "Volume " + Math.round(Audio.volume * 100) + "% • role para ajustar"
                                onClicked: Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"])
                                WheelHandler {
                                    onWheel: event => Audio.setVolume(Math.max(0, Math.min(1, Audio.volume + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
                                }
                            }
                        }
                        StatusButton {
                            glyph: "power"
                            hint: "Energia"
                            onClicked: { menu.closeMenu(); powerScreen.active=true }
                        }
                    }
                }
            }

            LazyLoader {
                id: powerScreen
                active: false
                PanelWindow {
                    screen: monitor.modelData
                    anchors { top:true; left:true; bottom:true; right:true }
                    exclusionMode: ExclusionMode.Ignore
                    WlrLayershell.namespace: "arch-ice-energy"
                    WlrLayershell.layer: WlrLayer.Overlay
                    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
                    color: "transparent"
                    IcePower {
                        anchors.fill: parent
                        onDismiss: powerScreen.active=false
                        onRequest: mode => Quickshell.execDetached(["systemctl",mode === "shutdown" ? "poweroff" : mode])
                    }
                }
            }
            EdgePanel {
                id: dock
                held: menu.fromDock
                atTop: false
                screen: monitor.modelData
                openHeight: 94
                implicitWidth: Math.min((monitor.modelData.width || 1280) - 16, Math.max(190, shell.apps.length * slot + 38))
                readonly property int slot: Math.min(54, Math.max(28, Math.floor(((monitor.modelData.width || 1280) - 56) / Math.max(1, shell.apps.length))))
                property int focusedIcon: -1

                onRevealedChanged: if (!revealed)
                    focusedIcon = -1

                Glass {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 9
                    height: 62
                    radius: 25
                    Row {
                        anchors.centerIn: parent
                        Repeater {
                            model: shell.apps
                            delegate: Item {
                                id: app
                                required property var modelData
                                required property int index
                                readonly property var entry: DesktopEntries.heuristicLookup(modelData.id)
                                readonly property real zoom: dock.focusedIcon < 0 ? 0 : Math.max(0, 1 - Math.abs(dock.focusedIcon - index) / 2)
                                width: dock.slot
                                height: 45
                                z: zoom

                                Image {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: 4 + 8 * app.zoom
                                    width: Math.min(38, dock.slot - 8) * (1 + 0.30 * app.zoom)
                                    height: width
                                    smooth: true
                                    source: Quickshell.iconPath(app.entry?.icon || "application-x-executable")
                                    Behavior on width {
                                        NumberAnimation {
                                            duration: 200
                                            easing.type: Easing.OutCubic
                                        }
                                    }
                                    Behavior on anchors.bottomMargin {
                                        NumberAnimation {
                                            duration: 135
                                            easing.type: Easing.OutCubic
                                        }
                                    }
                                }

                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.bottom: parent.bottom
                                    width: 4
                                    height: 4
                                    radius: 2
                                    visible: app.modelData.windows.length > 0
                                    color: "#f4f8ff"
                                }

                                ToolTip.visible: target.containsMouse
                                ToolTip.text: entry?.name ?? modelData.id
                                ToolTip.delay: 700

                                MouseArea {
                                    id: target
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: dock.focusedIcon = app.index
                                    onExited: if (dock.focusedIcon === app.index)
                                        dock.focusedIcon = -1
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                                    onClicked: mouse => {
                                        if (mouse.button === Qt.RightButton) {
                                            menu.selectedId = app.modelData.id;
                                            menu.offset = Math.round(monitor.modelData.width / 2 + (app.index + 0.5 - shell.apps.length / 2) * dock.slot);
                                            menu.mode = "pin";
                                            return;
                                        }
                                        const windows = app.modelData.windows;
                                        if (windows.length) {
                                            const active = windows.findIndex(win => win.activated);
                                            windows[(active + 1) % windows.length].activate();
                                        } else if (app.entry) {
                                            app.entry.execute();
                                        } else if (app.modelData.command) {
                                            Quickshell.execDetached([app.modelData.command]);
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
