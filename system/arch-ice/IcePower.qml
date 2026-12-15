pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls

Rectangle {
    id: panel
    property string action: ""
    property var allowed: [true,true,true]
    signal request(string mode)
    signal dismiss()
    color: action ? "black" : "#aa050911"
    focus: true
    function cancel() {
        if (!sent) { clock.stop(); action=""; dismiss() }
    }
    property bool sent: false
    property int frame: 0
    Shortcut { sequence: "Escape"; enabled: panel.visible; onActivated: panel.cancel() }
    MouseArea { anchors.fill: parent; onClicked: if(!panel.action) panel.cancel() }
    Rectangle {
        visible: !panel.action
        anchors.centerIn: parent
        width: Math.min(420,parent.width-24); height: 150
        radius: 26; color:"#f416202e"; border.color:"#45ffffff"
        Row {
            anchors.centerIn: parent
            spacing: 6
            Repeater {
                model: ["shutdown","reboot","suspend"]
                delegate: Button {
                    id: choice
                    required property int index
                    required property string modelData
                    enabled: panel.allowed[index]
                    width: (parent.parent.width-44)/3
                    height: 114
                    hoverEnabled: true
                    Accessible.name: label.text
                    background: Rectangle {radius:20;color:choice.hovered || choice.visualFocus ? "#29b5dfff" : "transparent"}
                    contentItem: Column {
                        spacing:12; topPadding:19
                        opacity: choice.enabled ? 1 : 0.35
                        Image {
                            anchors.horizontalCenter: parent.horizontalCenter
                            source: "energy/"+["power","rotate-cw","moon"][choice.index]+".svg"
                            sourceSize: Qt.size(32,32)
                        }
                        Text {
                            id: label
                            anchors.horizontalCenter: parent.horizontalCenter
                            text:["Desligar","Reiniciar","Suspender"][choice.index]
                            color:"white"; font.pixelSize:14
                        }
                    }
                    onClicked: {
                        panel.frame=0
                        panel.action=modelData
                        clock.start()
                    }
                }
            }
        }
    }
    Image {
        anchors.fill: parent
        fillMode: Image.PreserveAspectFit
        cache: false
        source: panel.action ? "energy/"+panel.action+"-"+panel.frame+".png" : ""
    }
    Timer {
        id: clock
        interval:40; repeat:true
        onTriggered: {
            if(panel.frame<(panel.action==="shutdown" ? 94 : 49)){panel.frame++;return}
            stop()
            panel.sent=true
            reset.start()
            panel.request(panel.action)
        }
    }
    Timer {
        id:reset; interval: panel.action==="suspend" ? 650 : 3500
        onTriggered: {panel.sent=false; panel.cancel()}
    }
}
