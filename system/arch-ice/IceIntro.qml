pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: stage
    property real t: 0
    signal done()
    function ramp(a,b) {return Math.max(0,Math.min(1,(t-a)/(b-a)))}
    function ease(a,b) { const v=ramp(a,b); return v*v*(3-2*v) }
    NumberAnimation on t { from: 0; to: 1; duration: 3650; onFinished: stage.done() }
    Rectangle {
        anchors.fill: parent
        color: "#060d19"
        opacity: 1-stage.ease(0.82,0.98)
        gradient: Gradient {
            GradientStop {position:0;color:"#071020"}
            GradientStop {position:0.55;color:"#102a43"}
            GradientStop {position:1;color:"#050b14"}
        }
    }
    component WindowTile: Rectangle {
        radius: 12; color:"#e00d1829"; border.width:2; border.color:"#9bdcff"
        Item {
            anchors.fill: parent; anchors.margins: 14
            Row {
                spacing: 6
                Repeater {
                    model: 3
                    Rectangle {width: 7; height:7; radius:4; color:"#99dfff"}
                }
            }
            Row {
                y:24; spacing: 8
                Repeater {
                    model: 2
                    Rectangle {
                        required property int index
                        width: (parent.parent.width-8)/2
                        height: parent.parent.height-24
                        radius:5; color:"#182f47"
                        Column {
                            x:10; y:12; spacing:7
                            Repeater {
                                model: 6
                                Rectangle {
                                    required property int index
                                    width: (parent.parent.width-20)*(0.4+((index*7)%5)*0.13)
                                    height:3; radius:1.5
                                    color: index%3===0 ? "#89cef8" : "#4b6a85"
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    Repeater {
        model: 8
        WindowTile {
            required property int index
            readonly property real progress: stage.ease(0.04*index,0.49+0.016*index)
            readonly property real angle: index*Math.PI/4+progress*3.75
            width: 290; height: 158
            x: (stage.width-width)/2+Math.cos(angle)*stage.width*(0.14+0.28*progress)
            y: (stage.height-height)/2+Math.sin(angle)*stage.height*(0.16+0.25*progress)
            opacity: stage.ease(index*0.035,index*0.035+0.07)*(1-stage.ease(0.43,0.62))
            scale: (1-progress*0.83)*Math.min(1,stage.width/1100)
            rotation: Math.sin(angle)*8
        }
    }
    Item {
        anchors.centerIn: parent
        width: 350; height: 112
        opacity: stage.ease(0.34,0.46)*(1-stage.ease(0.68,0.79))
        scale: 0.75+stage.ease(0.32,0.48)*0.25
        Item {
            x: mark.x+mark.width
            width: 245; height: parent.height; clip: true
            Text {
                x: -238*(1-stage.ease(0.47,0.63))
                anchors.verticalCenter: parent.verticalCenter
                text: "Arch Linux"; font.pixelSize: 42; font.weight: Font.DemiBold; color:"#ebf7ff"
            }
        }
        Image {
            id: mark
            x: 119*(1-stage.ease(0.47,0.63))
            width: 112; height:112
            source: "file:///usr/share/pixmaps/archlinux-logo.png"
        }
    }
    WindowTile {
        anchors.centerIn: parent
        width: 290; height:158
        scale: 0.16+stage.ease(0.79,0.995)*Math.max(stage.width/260,stage.height/140)
        opacity: stage.ease(0.755,0.81)*(1-stage.ease(0.86,1))
    }
    MouseArea { anchors.fill: parent; onPressed: stage.done() }
}
