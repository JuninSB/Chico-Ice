import QtQuick

Canvas {
    id: waves
    required property string track
    required property int positionMs
    required property bool playing
    property string base: "file:///var/lib/arch-ice-login/media/Waves/"
    property url loaded
    function loadTrack() {
        if (loaded.toString()) unloadImage(loaded)
        loaded = track ? base + encodeURIComponent(track) + ".spectrum.png" : ""
        if (track) loadImage(loaded)
        requestPaint()
    }
    Component.onCompleted: loadTrack()
    onTrackChanged: if (available) loadTrack()
    onImageLoaded: requestPaint()
    onPositionMsChanged: if (playing) requestPaint()
    onPlayingChanged: requestPaint()
    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        ctx.clearRect(0,0,width,height)
        if (!playing || !track || !isImageLoaded(loaded)) return
        const frame = Math.max(0,Math.floor(positionMs/32))
        ctx.drawImage(loaded,0,-frame)
        const data=ctx.getImageData(0,0,16,1).data
        ctx.clearRect(0,0,width,height)
        const count=144
        const step=width/count
        const ink=ctx.createLinearGradient(0,0,0,height)
        ink.addColorStop(0,"#c0ebff")
        ink.addColorStop(0.48,"#80c6ff")
        ink.addColorStop(1,"#988bff")
        ctx.strokeStyle=ink
        ctx.lineCap="round"
        ctx.lineWidth=Math.min(8,step*0.78)
        ctx.globalAlpha=0.84
        ctx.beginPath()
        for(let i=0;i<count;i++){
            const pos=i*47/(count-1)
            const a=Math.floor(pos), b=Math.min(47,a+1)
            const va=data[Math.floor(a/3)*4+a%3], vb=data[Math.floor(b/3)*4+b%3]
            const value=(va+(vb-va)*(pos-a))/255
            const x=(i+0.5)*step
            ctx.moveTo(x,0)
            ctx.lineTo(x,3+value*(height-8))
        }
        ctx.stroke()
    }
}
