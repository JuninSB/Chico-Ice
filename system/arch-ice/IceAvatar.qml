import QtQuick
Item {
    id: portrait
    property url photo: "file:///var/lib/AccountsService/icons/unknown"
    property url fallback: "assets/avatar.svg"
    Image {
        id: original
        visible: false
        source: portrait.photo || portrait.fallback
        onStatusChanged: {
            if (status === Image.Error && source != portrait.fallback) source = portrait.fallback
            if (status === Image.Ready) crop.requestPaint()
        }
    }
    Canvas {
        id: crop
        anchors.fill: parent
        onPaint: {
            if (original.status !== Image.Ready) return
            const c=getContext("2d")
            c.reset()
            c.clearRect(0,0,width,height)
            c.save()
            c.beginPath()
            c.arc(width/2,height/2,Math.min(width,height)/2,0,Math.PI*2)
            c.clip()
            const side=Math.min(original.sourceSize.width,original.sourceSize.height)
            c.drawImage(original,(original.sourceSize.width-side)/2,(original.sourceSize.height-side)/2,side,side,0,0,width,height)
            c.restore()
        }
    }
}
