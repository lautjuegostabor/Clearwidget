#!/usr/bin/env python3
"""Static catalog audit plus a fail-closed resource gate. Not an iOS runtime test."""
import argparse
import hashlib
from pathlib import Path
import re
import struct

ROOT = Path(__file__).resolve().parent.parent
widget = (ROOT / "Widget/ClearWidget.swift").read_text()
medium = (ROOT / "Widget/Medium04Widget.swift").read_text()
small = (ROOT / "Widget/SmallInfoWidget.swift").read_text()
finish = (ROOT / "Widget/CatalogFinish.swift").read_text()
hook = (ROOT / "Widget/GlassDescriptorHook.m").read_text()
bundle = widget.split("@main\nstruct ClearWidgetBundle:", 1)[1]
expected = [
    'kind: "ClearWidgetCatalogGlassSmall7"',
    'kind: "ClearWidgetCatalogSmall"',
    'AnimatedCatalogWidget()',
    'AlbumCatalogWidget(oval: false)',
    'AlbumCatalogWidget(oval: true)',
    'MediumCatalogWidget()',
    'Medium04CatalogWidget()',
    'SmallInfoWidget()',
]
for item in expected:
    assert bundle.count(item) == 1, item
for legacy in ("DedicatedAlbumWidget()", "NativeClearWidget()", "CrystalMediumWidget()",
               "SurfaceVariantsBundle().body", "AlbumGlassWidget()", "AlbumGlassOvalWidget()"):
    assert legacy not in bundle, legacy
assert 'case original, clear, liquidGlass, blur, crystal' in finish
assert 'hasPrefix:@"ClearWidgetCatalog"' in hook
assert 'CrystalSurface(alpha:' in widget and 'crystal: true' in widget
assert 'case .crystal:' in medium and 'case .blur:' in medium
for parameter in ("finish", "japanese", "outer", "inner", "home", "clock", "calendar", "battery", "weather"):
    assert f"var {parameter}:" in small and "\\.$" + parameter in small, parameter
positions = [small.index("tap(config." + item + ", label:") for item in
             ("home", "clock", "calendar", "battery", "weather")]
assert positions == sorted(positions)
assert 'Medium04-Info' in small and 'AlbumWeatherGlyph.asset' in small
assert 'VolteRounded-Bold' in small and 'こんにちは' in small
assert 'ContainerRelativeShape()' in small
assert 'isLowPowerModeEnabled' in small and 'd.batteryState == .charging' in small
assert 'Batería no disponible' in small and 'Clima no disponible' in small
parser = argparse.ArgumentParser()
parser.add_argument("--assets", type=Path)
args = parser.parse_args()
if args.assets:
    folder = args.assets
    font = folder / "VolteRounded-Bold.ttf"
    assert hashlib.sha256(font.read_bytes()).hexdigest() == "b3d000f9cf04b72278c3194876de2abb62e302bd6d9acabacd936549c0a3e822"
    for name in ("Calendar", "Battery", "Recharge", "BatterySaving", "BatteryCritical"):
        path = folder / ("SmallInfo" + name + ".png")
        raw = path.read_bytes()
        assert len(raw) > 128 and raw[:8] == b"\x89PNG\r\n\x1a\n" and raw[12:16] == b"IHDR", path
        w, h = struct.unpack(">II", raw[16:24])
        assert w == h and w >= 72, path
    print("Required font identity and icon file format verified; visual origin and license still require review.")
print("Catalog structure, configuration, ordering, state logic markers verified.")
