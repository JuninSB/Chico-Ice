import QtQuick

Canvas {
    id: waves
    property var bands: []
    onBandsChanged: requestPaint()
    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        ctx.clearRect(0,0,width,height)
        if (bands.length!==48) return
        const data=bands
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
            const va=data[a], vb=data[b]
            const value=(va+(vb-va)*(pos-a))/255
            const x=(i+0.5)*step
            ctx.moveTo(x,0)
            ctx.lineTo(x,3+value*(height-8))
        }
        ctx.stroke()
    }
}
