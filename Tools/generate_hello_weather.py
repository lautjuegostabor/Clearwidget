#!/usr/bin/env python3
"""Recolor the user's original 96px two-layer white/alpha Plumpy weather PNGs.
Run on the final extension after restoring the original AlbumWeather assets.
Never overwrite originals. Preserve every source alpha value."""
from pathlib import Path
from PIL import Image
import sys
folder = Path(sys.argv[1])
WHITE = (255,255,255)
SUN = (244,204,112)
SUN_HI = (255,232,162)
MOON = (155,145,237)
RAIN = (140,174,219)
SNOW = (196,221,237)
WIND = (165,213,203)
LIGHTNING = (240,189,101)
DUST = (225,192,153)
mapping = {
    "sun":(SUN,SUN_HI), "sunrise":(SUN,SUN_HI), "sunset":(SUN,SUN_HI),
    "moon-and-stars":(MOON,SUN_HI), "moon-and-sun":(SUN,MOON),
    "night":(WHITE,MOON), "night-wind":(WHITE,WIND),
    "cloud-lightning":(WHITE,LIGHTNING), "heavy-rain":(WHITE,RAIN),
    "moderate-rain":(WHITE,RAIN), "rainfall":(WHITE,RAIN), "torrential-rain":(WHITE,RAIN),
    "rain-cloud":(WHITE,RAIN), "wet":(RAIN,SNOW), "snow-storm":(SNOW,WHITE),
    "blowing-snow":(WIND,SNOW), "hail-night":(WHITE,SNOW),
    "windy-weather":(WHITE,WIND), "duststorm":(DUST,WHITE),
    "cloud":(WHITE,WHITE), "clouds":(WHITE,WHITE), "fog":(WHITE,WHITE),
}
for name,(base,detail) in mapping.items():
    src = folder / f"AlbumWeather-{name}.png"
    image = Image.open(src).convert("RGBA")
    assert image.size == (96,96), src
    pixels = image.load()
    for y in range(96):
        for x in range(96):
            r,g,b,a = pixels[x,y]
            lo,hi=base,detail
            # Sunshine in the rain-cloud icon is located in its upper-left.
            if name == "rain-cloud" and x < 48 and y < 49:
                lo,hi=WHITE,SUN
            if name == "night-wind" and x < 43 and y < 42:
                hi=MOON
            if name == "hail-night" and x < 45 and y < 42:
                hi=MOON
            # The original has alpha 178 for the base and 255 for the detail.
            t=max(0,min(1,(a-178)/77))
            pixels[x,y]=(*(round(l+(h-l)*t) for l,h in zip(lo,hi)),a)
    out=folder / f"SmallInfoWeatherPastel-{name}.png"
    image.save(out)
    assert Image.open(out).getchannel("A").tobytes() == Image.open(src).convert("RGBA").getchannel("A").tobytes()
print(f"Generated {len(mapping)} pastel weather icons with original alpha preserved.")
