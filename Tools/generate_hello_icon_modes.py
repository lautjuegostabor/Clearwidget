#!/usr/bin/env python3
"""Generate explicit white and Grimoire variants from exact Plumpy PNG inputs.
Never touch the input assets or change alpha, silhouette, size or shading by alpha."""
import hashlib, json, pathlib, sys
from PIL import Image
folder = pathlib.Path(sys.argv[1])
blue = (115,168,217)
green = (115,186,158)
yellow = (204,176,107)
red = (201,125,133)
sources = [(folder / "SmallInfoCalendar.png", blue),
           (folder / "SmallInfoEventPlus.png", green),
           (folder / "SmallInfoEventOne.png", green)]
weather = sorted(folder.glob("AlbumWeather-*.png"))
assert len(weather) == 22, len(weather)
for src in weather:
    glyph = src.stem.removeprefix("AlbumWeather-")
    color = yellow if glyph in ("sun","sunrise","sunset","rain-cloud") else red if glyph in ("cloud-lightning","duststorm") else green if glyph in ("windy-weather","night-wind") else blue
    sources.append((src,color))
manifest = {}
for src,color in sources:
    original = Image.open(src).convert("RGBA")
    alpha = original.getchannel("A")
    assert alpha.getextrema() == (0,255), src
    for mode,rgb in (("White",(255,255,255)),("Grimoire",color)):
        output = Image.new("RGBA",original.size,(*rgb,0))
        output.putalpha(alpha)
        path = folder / ("Hello"+mode+"-"+src.name)
        output.save(path)
        check = Image.open(path).convert("RGBA")
        assert check.getchannel("A").tobytes() == alpha.tobytes()
        assert check.size == original.size
        assert all(p[:3] == rgb for p in check.getdata() if p[3] > 0)
        manifest[path.name] = hashlib.sha256(path.read_bytes()).hexdigest()
assert len(manifest) == 50
(folder / "HelloIconManifest.json").write_text(json.dumps(manifest,indent=2))
print("50 explicit icons validated; every source alpha byte preserved")
