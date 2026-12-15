import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtMultimedia

Rectangle {
    id: stage
    color: "#070e19"
    property bool readyForPlay: false
    property int tile: 44
    Image {
        anchors.fill: parent
        visible: stage.tile <= 96
        cache: false
        source: visible ? "tiles/tile-" + stage.tile + ".png" : ""
    }
    Timer {
        interval: 40
        repeat: true
        running: stage.tile <= 96
        onTriggered: {
            stage.tile++
            if (stage.tile > 96) expand.start()
        }
    }
    width: 1366; height: 768
    Rectangle {
    id: page
    anchors.fill: parent
    scale: 0.076
    opacity: stage.tile > 96 ? 1 : 0
    enabled: stage.tile > 96
    SequentialAnimation {
        id: expand
        NumberAnimation { target: page; property: "scale"; from: 0.076; to: 1; duration: 1450; easing.type: Easing.InOutCubic }
        ScriptAction { script: {
            if (!page.otherAccount) password.forceActiveFocus()
            else usernameInput.forceActiveFocus()
            stage.readyForPlay=true
        } }
    }
    Rectangle {
        anchors.fill: parent
        z: 100
        color: "transparent"
        border.color: "#f3faff"
        border.width: page.scale < 0.998 ? 2/page.scale : 0
    }

    color: "#080f1b"

    readonly property bool split: width >= 760 && height >= 510
    readonly property real margin: Math.max(17, Math.min(46, width * 0.033))
    readonly property color ink: "#edf6ff"
    readonly property color muted: "#d2d9e7"
    property bool submitting: false
    property bool otherAccount: userModel.count < 1
    property string notice: ""

    function authenticate(): void {
        if (submitting || password.text.length === 0 || sessions.currentIndex < 0)
            return;
        const username = otherAccount ? usernameInput.text.trim() : account.currentText;
        if (!username)
            return;
        notice = "";
        submitting = true;
        sddm.login(username, password.text, sessions.currentIndex);
        password.clear();
    }

    Connections {
        target: sddm
        function onLoginFailed(): void {
            page.submitting = false;
            page.notice = "Não foi possível entrar. Confira a senha e tente de novo.";
            password.forceActiveFocus();
        }
        function onLoginSucceeded(): void {
            password.clear();
        }
    }

    component Field: TextField {
        id: input
        color: page.ink
        placeholderTextColor: page.muted
        selectionColor: "#487292"
        font.pixelSize: 15
        leftPadding: 15
        rightPadding: 15
        background: Rectangle {
            radius: 12
            color: "#80131a26"
            border.color: input.activeFocus ? "#c0defc" : "#40ffffff"
            border.width: 1
            Behavior on border.color {
                ColorAnimation {
                    duration: 130
                }
            }
        }
    }

    component QuietAction: Button {
        id: action
        hoverEnabled: true
        font.pixelSize: 13
        contentItem: Text {
            text: action.text
            color: action.hovered || action.activeFocus ? page.ink : page.muted
            font: action.font
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
        }
        background: Rectangle {
            radius: 9
            color: action.hovered || action.activeFocus ? "#22354e" : "transparent"
            Behavior on color {
                ColorAnimation {
                    duration: 120
                }
            }
        }
    }

    component IceCombo: ComboBox {
        id: combo
        hoverEnabled: true
        palette.base: "#152134"
        palette.window: "#152134"
        palette.text: page.ink
        palette.buttonText: page.ink
        palette.highlight: "#32577b"
        palette.highlightedText: page.ink
        font.pixelSize: 13

        contentItem: Text {
            leftPadding: 13
            rightPadding: 24
            text: combo.displayText
            color: page.ink
            font: combo.font
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }

        indicator: Text {
            x: combo.width - width - 12
            y: (combo.height - height) / 2
            text: "⌄"
            color: "#a5c7e5"
            font.pixelSize: 16
        }

        background: Rectangle {
            radius: 11
            color: combo.hovered ? "#a5212733" : "#80131a26"
            border.color: combo.activeFocus ? "#c0defc" : "#40ffffff"
            Behavior on color {
                ColorAnimation {
                    duration: 120
                }
            }
        }
    }

    Item {
        anchors.fill: parent
        Image {
            anchors.fill: parent
            source: "assets/aurora-base.png"
            fillMode: Image.PreserveAspectCrop
        }

        VideoOutput {
            id: video
            anchors.fill: parent
            fillMode: VideoOutput.PreserveAspectCrop
        }

        MediaPlayer {
            id: player
            readonly property string choice: config.stringValue("Video")
            source: choice.length > 0 ? Qt.resolvedUrl(choice) : Qt.resolvedUrl("assets/aurora-idle.mp4")
            videoOutput: video
            loops: MediaPlayer.Infinite
            autoPlay: true
            onErrorOccurred: (code, message) => {
                const fallback = Qt.resolvedUrl("assets/aurora-idle.mp4");
                if (String(source) !== String(fallback))
                    source = fallback;
            }
        }

        Rectangle {
            anchors.fill: parent
            color: "#50070c16"
        }
    }

    WaveCanopy {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: Math.min(150, page.height * 0.19)
        track: loginMusic.selected
        positionMs: loginMusic.positionMs
        playing: loginMusic.playing && config.boolValue("Waves")
    }

    component Frost: Rectangle {
        color: "#65131924"
        radius: 21
        border.color: "#38ffffff"
    }

    Column {
        visible: page.split
        width: Math.min(310, page.width * 0.30, page.height * 0.39)
        anchors.right: parent.right
        anchors.rightMargin: page.width * 0.085
        anchors.verticalCenter: parent.verticalCenter
        spacing: 12
        IcePlayer {
            id: loginMusic
            width: parent.width
            playlist: "Login"
            automatic: true
            playAllowed: stage.readyForPlay
        }
        Frost {
            width: parent.width
            height: width
            Text {
                x: 21
                y: 18
                text: "Notificações"
                font.pixelSize: 15
                font.weight: Font.DemiBold
                color: page.ink
            }
            Text {
                anchors.centerIn: parent
                width: parent.width - 44
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                font.pixelSize: 14
                color: page.muted
                text: [page.notice, keyboard.capsLock ? "Caps Lock ativado" : "", player.error !== MediaPlayer.NoError ? "Vídeo indisponível" : "", sessions.currentIndex < 0 ? "Escolha uma sessão" : ""].filter(v => v.length).join("\n\n") || "Nenhuma notificação"
            }
        }
    }

    Item {
        id: loginPane
        width: Math.min(300, page.width - 36)
        height: page.height
        x: (page.split ? page.width * 0.265 : page.width / 2) - width / 2
        ColumnLayout {
            id: form
            width: parent.width
            anchors.centerIn: parent
            spacing: 14
            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 92
                Layout.preferredHeight: 92
                radius: 46
                color: "#32ffffff"
                border.color: "#46ffffff"
                IceAvatar {
                    anchors.fill: parent
                    anchors.margins: 1
                    photo: !page.otherAccount && account.currentText ? "file:///var/lib/AccountsService/icons/"+encodeURIComponent(account.currentText) : ""
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: page.otherAccount ? "Outra conta" : account.currentText
                visible: page.otherAccount || account.count < 2
                color: page.ink
                font.pixelSize: 28
                font.weight: Font.Medium
            }
            IceCombo {
                id: account
                Layout.fillWidth: true
                Layout.preferredHeight: 40
                visible: !page.otherAccount && count > 1
                model: userModel
                textRole: "name"
                Accessible.name: "Conta"
                Component.onCompleted: currentIndex = userModel.lastIndex >= 0 ? userModel.lastIndex : 0
                onActivated: password.forceActiveFocus()
            }

            Field {
                id: usernameInput
                Layout.fillWidth: true
                Layout.preferredHeight: 43
                visible: page.otherAccount
                placeholderText: "Nome de usuário"
                Accessible.name: "Nome de usuário"
                onAccepted: password.forceActiveFocus()
            }

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 46
                Field {
                    id: password
                    anchors.fill: parent
                    rightPadding: 50
                    focus: !page.otherAccount
                    echoMode: TextInput.Password
                    placeholderText: "Senha"
                    Accessible.name: "Senha"
                    enabled: !page.submitting
                    onAccepted: page.authenticate()
                }

                QuietAction {
                    anchors.right: parent.right
                    anchors.rightMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    width: 40
                    height: 38
                    font.pixelSize: 21
                    text: "→"
                    Accessible.name: "Entrar"
                    onClicked: page.authenticate()
                }
            }
            Text {
                Layout.fillWidth: true
                visible: !page.split && page.notice.length > 0
                text: page.notice
                wrapMode: Text.Wrap
                color: "#ffc1c5"
                font.pixelSize: 12
            }

            QuietAction {
                Layout.alignment: Qt.AlignHCenter
                text: page.otherAccount ? "Usar conta da lista" : "Outra conta"
                visible: userModel.count > 0
                onClicked: {
                    page.otherAccount = !page.otherAccount;
                    if (page.otherAccount)
                        usernameInput.forceActiveFocus();
                    else
                        password.forceActiveFocus();
                }
            }
        }
    }

    Row {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 18
        spacing: 10
        IceCombo {
            id: sessions
            width: 155
            height: 34
            model: sessionModel
            textRole: "name"
            Accessible.name: "Sessão"
            Component.onCompleted: {
                currentIndex = sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0;
                const preferred = config.stringValue("PreferredSession");
                for (let i = 0; i < count; i++) {
                    if (textAt(i) === preferred) {
                        currentIndex = i;
                        break;
                    }
                }
            }
        }

    }
    ToolButton {
        id: powerButton
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins:18
        width:44; height:44
        Accessible.name:"Energia"
        background: Rectangle { radius:22; color: powerButton.hovered ? "#66ffffff" : "#76162130" }
        contentItem: Item { Image { anchors.centerIn:parent; source:"energy/power.svg"; sourceSize:Qt.size(22,22) } }
        onClicked: powerScreen.active=true
    }
    Loader {
        id: powerScreen
        anchors.fill: parent
        active:false
        focus:active
        sourceComponent: IcePower {
            allowed:[sddm.canPowerOff,sddm.canReboot,sddm.canSuspend]
            onDismiss: {
                powerScreen.active=false
                password.forceActiveFocus()
            }
            onRequest: mode => {
                if(mode==="shutdown") sddm.powerOff()
                else if(mode==="reboot") sddm.reboot()
                else sddm.suspend()
            }
        }
    }
    Component.onCompleted: {
        if (!otherAccount)
            password.forceActiveFocus();
        else
            usernameInput.forceActiveFocus();
    }
}
}
