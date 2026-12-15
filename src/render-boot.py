from pathlib import Path
import math,base64,subprocess
d=Path(__file__).resolve().parents[1]/"system/ice-tiles"
icon=base64.b64encode(Path('/usr/share/pixmaps/archlinux-logo.png').read_bytes()).decode()
def ease(x):
 x=max(0,min(1,x))
 return x*x*(3-2*x)
def mix(a,b,k):return [x+(y-x)*k for x,y in zip(a,b)]
def layouts():
 # Dwindle, clockwise into the centre.
 boxes=[[0,0,1280,720]]
 yield boxes
 for i in range(7):
  x,y,w,h=boxes[-1]
  if i%2==0: pair=[[x,y,w/2,h],[x+w/2,y,w/2,h]]
  else:pair=[[x,y,w,h/2],[x,y+h/2,w,h/2]]
  if i%4 in (1,2):pair.reverse()
  boxes=boxes[:-1]+pair
  yield boxes
states=list(layouts())
def term(box,focus=True):
 x,y,w,h=box
 gap=min(6,w/16,h/16)
 x+=gap;y+=gap;w-=gap*2;h-=gap*2
 if w<5 or h<5:return ""
 return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{min(12,h/6)}" fill="none" stroke="#f3faff" stroke-width="3"/>'
for f in range(120):
 svg='<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="960" height="540" viewBox="0 0 1280 720">'
 if f<70:
  for j in range(0):
   svg+=f'<path d="M-40 {200+j*25} C420 140 680 820 1350 185" fill="none" stroke="#459dda" opacity=".09" stroke-width="{90-30*j}"/>'
  n=min(7,f//6)
  boxes=states[n]
  if n>0 and f<44:
   parent=states[n-1][-1]
   k=ease((f%6+1)/6)
   boxes=boxes[:-2]+[mix(parent,boxes[-2],k),mix([boxes[-1][0]+boxes[-1][2]/2,boxes[-1][1]+boxes[-1][3]/2,0,0],boxes[-1],k)]
  k=ease((f-44)/24)
  for i,box in enumerate(boxes):
   angle=i*math.pi/4+k*2.5
   dest=[640+490*math.cos(angle)-52,360+276*math.sin(angle)-31,104,62]
   svg+=f'<g opacity="{1-ease((f-60)/10)}">'+term(mix(box,dest,k),i==n)+'</g>'
 if 54<=f<=100:
  k=ease((f-64)/18)
  x=567-k*177
  svg+=f'<g opacity="{ease((f-54)/12)*(1-ease((f-90)/10))}"><clipPath id="reveal"><rect x="{x+150}" y="290" width="425" height="150"/></clipPath><g clip-path="url(#reveal)"><text x="{x+165-358*(1-k)}" y="389" font-family="sans-serif" font-size="67" font-weight="600" fill="#edf7ff">Arch Linux</text></g><image x="{x}" y="287" width="146" height="146" xlink:href="data:image/png;base64,{icon}"/></g>'
 if f>=96:
  k=ease((f-96)/20)
  svg+=f'<g opacity="{ease((f-96)/6)*(1-ease((f-110)/8))}">'+term(mix([590,330,100,60],[-16,-9,1312,738],k))+'</g>'
 subprocess.run(['rsvg-convert','-o',str(d/f'tile-{f}.png')],input=(svg+'</svg>').encode(),check=True)
