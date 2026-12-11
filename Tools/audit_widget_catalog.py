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
hook = (ROOT / "Widget/GlassDescriptorHook.m").read_text()
bundle = widget.split("@main\nstruct ClearWidgetBundle:", 1)[1]
for item in ("ClearWidget()", "DedicatedAlbumWidget()", "AlbumGlassWidget()",
             "AlbumGlassOvalWidget()", "Medium04ClearWidget()", "Medium04GlassWidget()",
             "Medium04BlurWidget()", "NativeClearWidget()", "CrystalMediumWidget()",
             "SurfaceVariantsBundle().body"):
    assert bundle.splitlines().count('        ' + item) == 1, item
assert "SmallInfoBundle().body" in widget
for kind in ("ClearWidgetSmallInfoColor", "ClearWidgetSmallInfoGlass", "ClearWidgetSmallInfoCrystal", "ClearWidgetSmallInfoPastel", "ClearWidgetSmallInfoUnified"):
    assert small.count('"' + kind + '"') == 1, kind
for kind in ("ClearWidgetSmallInfoGlass", "ClearWidgetSmallInfoCrystal", "ClearWidgetSmallInfoUnified"):
    assert '@"' + kind + '"' in hook
assert "ClearWidgetCatalog" not in hook
for name, finish, kind in (("Color", "color", "ClearWidgetSmallInfoColor"),
                           ("Glass", "liquid", "ClearWidgetSmallInfoGlass"),
                           ("Crystal", "crystal", "ClearWidgetSmallInfoCrystal"),
                           ("Pastel", "pastel", "ClearWidgetSmallInfoPastel")):
    declaration = f"private struct SmallInfo{name}Widget: Widget {{"
    block = small.split(declaration, 1)[1].split("\n}\n", 1)[0]
    assert f'AppIntentConfiguration(kind: "{kind}"' in block, name
    assert f"SmallInfoView(entry: entry, finish: .{finish})" in block, name
    assert "var body: some WidgetConfiguration" in block and "let finish:" not in block
    assert small.splitlines().count(f"        SmallInfo{name}Widget()") == 1
assert "Text(.currentDate" in small
assert 'SmallInfoView(entry: entry, finish: entry.configuration.style, unified: true)' in small
assert small.splitlines().count("        SmallInfoUnifiedWidget()") == 1
for parameter in ("showHello", "japanese", "pastelWeather", "style", "outer", "inner", "home", "clock", "calendar", "battery", "weather"):
    assert f"var {parameter}:" in small and "\\.$" + parameter in small, parameter
positions = [small.index("tap(config." + item + ", label:") for item in
             ("home", "clock", "calendar", "battery", "weather")]
assert positions == sorted(positions)
assert 'Medium04-Info' in small and 'AlbumWeatherGlyph.asset' in small
assert 'VolteRounded-Bold' in small and 'こんにちは' in small
assert 'ContainerRelativeShape()' in small
assert 'isLowPowerModeEnabled' in small and 'SmallInfoBatteryPolicy.state' in small
provider = small.split("private struct SmallInfoProvider:", 1)[1].split("private enum InfoTypography", 1)[0]
assert "InfoBattery.read()" not in provider and "let battery:" not in provider
assert "let battery = entry.isPreview ? InfoBattery.unavailable : InfoBattery.read()" in small
assert "Timeline(entries: [entry]" in provider
assert "entry.battery" not in small
assert ".opacity(config.showHello ? 1 : 0)" in small
assert ".allowsHitTesting(config.showHello)" in small
assert "if config.showHello {" not in small
assert "InfoTypography.font(26*s)" in small
assert "VStack(alignment: .leading, spacing: 9*s)" in small
assert ".padding(.bottom," not in small
assert "device.isBatteryMonitoringEnabled = previous" in small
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
    originals = sorted(folder.glob("AlbumWeather-*.png"))
    assert len(originals) == 22, ("Original weather count", len(originals))
    for src in originals:
        suffix = src.name.removeprefix("AlbumWeather-")
        out = folder / ("SmallInfoWeatherPastel-" + suffix)
        raw = out.read_bytes()
        assert raw[:8] == b"\x89PNG\r\n\x1a\n" and struct.unpack(">II", raw[16:24]) == (96, 96), out
    print("Original font identity, required battery/calendar icons and all 22 pastel weather icons verified.")
print("Legacy registry and separate Hello finishes, configuration, ordering, state logic markers verified.")
