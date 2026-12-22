"""NES (2C02) master palette and small pixel-art helpers used by every art generator."""
import numpy as np
from PIL import Image

_HEX = {
 0x00:"7C7C7C",0x01:"0000FC",0x02:"0000BC",0x03:"4428BC",0x04:"940084",0x05:"A80020",0x06:"A81000",0x07:"881400",
 0x08:"503000",0x09:"007800",0x0A:"006800",0x0B:"005800",0x0C:"004058",0x0F:"000000",
 0x10:"BCBCBC",0x11:"0078F8",0x12:"0058F8",0x13:"6844FC",0x14:"D800CC",0x15:"E40058",0x16:"F83800",0x17:"E45C10",
 0x18:"AC7C00",0x19:"00B800",0x1A:"00A800",0x1B:"00A844",0x1C:"008888",
 0x20:"F8F8F8",0x21:"3CBCFC",0x22:"6888FC",0x23:"9878F8",0x24:"F878F8",0x25:"F85898",0x26:"F87858",0x27:"FCA044",
 0x28:"F8B800",0x29:"B8F818",0x2A:"58D854",0x2B:"58F898",0x2C:"00E8D8",0x2D:"404040",
 0x30:"FCFCFC",0x31:"A4E4FC",0x32:"B8B8F8",0x33:"D8B8F8",0x34:"F8B8F8",0x35:"F8A4C0",0x36:"F0D0B0",0x37:"FCE0A8",
 0x38:"F8D878",0x39:"D8F878",0x3A:"B8F8B8",0x3B:"B8F8D8",0x3C:"00FCFC",0x3D:"D8D8D8",
}
def rgb(i):
    h=_HEX[i]; return (int(h[0:2],16),int(h[2:4],16),int(h[4:6],16))
def rgba(i): return rgb(i)+(255,)
CLEAR=(0,0,0,0)
BLACK=(0,0,0,255)

def blank(w,h): return np.zeros((h,w,4),np.uint8)
def save(arr,path): Image.fromarray(arr,"RGBA").save(path)

def blit(dst,src,x,y):
    """Alpha-tested paste (1-bit alpha, like hardware sprites)."""
    h,w=src.shape[:2]
    x0,y0=max(x,0),max(y,0); x1,y1=min(x+w,dst.shape[1]),min(y+h,dst.shape[0])
    if x1<=x0 or y1<=y0: return
    s=src[y0-y:y1-y,x0-x:x1-x]; m=s[...,3]>0
    dst[y0:y1,x0:x1][m]=s[m]

def outline(img,color=BLACK,diag=False):
    a=img[...,3]>0; p=np.pad(a,1); n=p[:-2,1:-1]|p[2:,1:-1]|p[1:-1,:-2]|p[1:-1,2:]
    if diag: n|=p[:-2,:-2]|p[2:,2:]|p[:-2,2:]|p[2:,:-2]
    out=img.copy(); out[n&~a]=color; return out

def from_rows(rows,pal):
    h=len(rows); w=max(len(r) for r in rows); im=blank(w,h)
    for y,r in enumerate(rows):
        for x,c in enumerate(r):
            if c in pal and pal[c] is not None: im[y,x]=rgba(pal[c]) if not isinstance(pal[c],tuple) else pal[c]
    return im
