import sys, numpy as np
from PIL import Image
src, out = sys.argv[1:3]
pals = {"teal": (["#0d1a22","#1f3b47","#456670","#7d9898","#c3cbc4"],["#5a2320","#c5503a","#f58a57","#ffb27d","#ffe3c0"],["#150f12","#3a2826","#6b483a","#a87655","#e0b48c"])}
def hexa(h): return np.array([int(h[i:i+2],16) for i in (1,3,5)],float)
def ramp(st,t):
    st=np.array([hexa(s) for s in st]); x=np.clip(t,0,1)*4; i=np.minimum(x.astype(int),3); k=(x-i)[...,None]
    return st[i]*(1-k)+st[i+1]*k
a=np.asarray(Image.open(src).resize((1920,1080),Image.LANCZOS)).astype(float)/255
amb,acc,wood=pals["teal"]
c=ramp(amb,a[...,0]); c=c*(1-a[...,2:])+ramp(wood,a[...,0])*a[...,2:]; c=c*(1-a[...,1:2])+ramp(acc,a[...,0])*a[...,1:2]
Image.fromarray(c.clip(0,255).astype(np.uint8)).save(out)
