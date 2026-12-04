#!/usr/bin/env python3
"""Full-bleed rectangular pearl glass. Static RGBA; no wallpaper sampling."""
import math, struct, sys, zlib
from pathlib import Path
W,H=1480,708

def pixel(x,y):
    # Coordinates of the original Medium's content panel, not a second outer frame.
    qx=abs(x+.5-610)-(582-103)
    qy=abs(y+.5-354)-(326-103)
    d=math.hypot(max(qx,0),max(qy,0))+min(max(qx,qy),0)-103
    panel=max(0.0,min(1.0,(8-d)/16))
    panel=panel*panel*(3-2*panel)
    u,v=x/(W-1),y/(H-1)
    # Neutral midtone limits the contrast of both bright clouds and dark sky.
    a=.30+.075*panel
    rgb=(173,177,182)
    premult=[c*a for c in rgb]
    def over(rgb,strength):
        nonlocal a,premult
        premult=[rgb[i]*strength+premult[i]*(1-strength) for i in range(3)]
        a=strength+a*(1-strength)
    # A single broad reflection and gentle counterlight, no contour or hard rim.
    top=math.exp(-((v-.015)/.125)**2)*(.34+.66*math.exp(-((u-.23)/.50)**2))
    left=math.exp(-(u/.055)**2)*math.exp(-((v-.22)/.55)**2)
    lower=math.exp(-((1-v)/.095)**2)*(.40+.60*u)
    over((242,244,247),.115*top+.035*left)
    over((218,227,237),.047*lower)
    return (*[round(c/a) for c in premult],round(255*a))

def chunk(name,data):
    return struct.pack('>I',len(data))+name+data+struct.pack('>I',zlib.crc32(name+data)&0xffffffff)

def main():
    assert 92 <= pixel(610,354)[3] <= 100
    assert 76 <= pixel(1335,354)[3] <= 80
    assert all(75 <= pixel(x,y)[3] <= 132 for x in (0,610,W-1) for y in (0,H//2,H-1))
    assert pixel(350,60)[3]>pixel(350,130)[3]
    rows=bytearray()
    for y in range(H):
        rows.append(0)
        for x in range(W): rows.extend(pixel(x,y))
    data=b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',W,H,8,6,0,0,0))+chunk(b'IDAT',zlib.compress(rows,9))+chunk(b'IEND',b'')
    Path(sys.argv[1]).write_bytes(data)
    print('Crystal v2: full-bleed RGBA, neutral pearl, broad reflections, no outer rounding.')

if __name__=='__main__': main()
