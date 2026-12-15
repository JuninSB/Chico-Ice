import QtQuick

Item {
    id: dial
    required property real value
    required property string iconName
    required property color tint
    implicitWidth: 51
    implicitHeight: 32
    Image {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        source: "assets/arch-ice/lucide/" + dial.iconName + ".svg"
        sourceSize: Qt.size(17, 17)
    }
    property real displayValue: value
    onDisplayValueChanged: arc.requestPaint()
    Behavior on displayValue {
        NumberAnimation {
            duration: 360
            easing.type: Easing.OutCubic
        }
    }

    Canvas {
        id: arc
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 30
        height: 30
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            ctx.lineWidth = 2;
            ctx.lineCap = "round";
            ctx.beginPath();
            ctx.strokeStyle = "#35ffffff";
            ctx.arc(15, 15, 13, 0, Math.PI * 2);
            ctx.stroke();
            if (dial.displayValue > 0) {
                ctx.beginPath();
                ctx.strokeStyle = dial.tint;
                ctx.arc(15, 15, 13, -Math.PI / 2, Math.PI * 2 * Math.min(100, dial.displayValue) / 100 - Math.PI / 2);
                ctx.stroke();
            }
        }
    }

    Text {
        anchors.centerIn: arc
        text: dial.value < 0 ? "–" : Math.round(dial.value)
        color: "#ffffff"
        font.pixelSize: text.length === 3 ? 10 : 11
        font.weight: Font.DemiBold
    }
}

