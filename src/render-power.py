from pathlib import Path
import subprocess,base64,math,random,concurrent.futures
d=Path(__file__).resolve().parents[1]/"system/arch-ice/energy"
logo=base64.b64encode(Path('/usr/share/pixmaps/archlinux-logo.png').read_bytes()).decode()
def ease(t):
 t=max(0,min(1,t))
 return t*t*(3-2*t)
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
def render(pair):
 name,i=pair
 t=i/(45 if name=='shutdown' else 49)
 rng=random.Random(31)
 s=f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="960" height="540"><defs><image id="mark" width="128" height="128" xlink:href="data:image/png;base64,{logo}"/></defs><rect width="960" height="540" fill="black"/>'
 if name=='shutdown':
  f=min(68,94-i)
  svg='<g transform="scale(.75)">'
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
   svg+=f'<g opacity="{ease((f+1)/9)}">'+term(mix(box,dest,k),i==n)+'</g>'
  s+=svg+'</g>'
 i=pair[1]
 for j in range(0 if name=='shutdown' else 8):
  a=j*math.pi/4
  r=1
  k=1
  if name=='shutdown':k=1-ease((t-.36-(7-j)*.06)/.20)
  if name=='reboot':a+=t*math.pi*1.75
  if name=='suspend':
   k=1-ease((t-.036*j)/.62)
   r=k
   a+=1.8*(1-k)
  if k>0.01:
   s+=f'<rect transform="translate({480+264*r*math.cos(a)} {270+179*r*math.sin(a)}) scale({k})" x="-52" y="-32" width="104" height="64" rx="7" fill="none" stroke="white" stroke-width="2"/>'
 if name=='shutdown' and i>0 and t<.57:
  for j in range(64):
   x=j%8*16;y=j//8*16
   k=ease((t-rng.random()*.17)/.38)
   dx=(x-56+rng.uniform(-38,38))*k*3
   dy=(y-56+rng.uniform(-38,38))*k*3
   s+=f'<g transform="translate({416+dx} {206+dy})" opacity="{1-k}"><clipPath id="c{j}"><rect x="{x}" y="{y}" width="16" height="16"/></clipPath><use xlink:href="#mark" clip-path="url(#c{j})"/></g>'
 elif name!='shutdown' or i==0:
  s+=f'<use xlink:href="#mark" x="416" y="206" opacity="{1-ease((t-.84)/.16) if name=="suspend" else 1}"/>'
 subprocess.run(['rsvg-convert','-o',str(d/f'{name}-{i}.png')],input=(s+'</svg>').encode(),check=True)
with concurrent.futures.ThreadPoolExecutor(2) as pool:list(pool.map(render,[(n,i) for n in ['shutdown','reboot','suspend'] for i in range(95 if n=='shutdown' else 50)]))
