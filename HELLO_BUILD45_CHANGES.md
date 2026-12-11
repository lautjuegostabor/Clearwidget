# Build 45 · Hello refinement
- All pre-existing widget kinds and assets retained; additional independent new palette and experimental unified kind.
- Clock 39→33; header 55→49; asymmetric gaps 7/5/9; optional header, bold muted-green Japanese; original art unchanged.
- New palette sampled from JPEG border RGB 45,44,50 and panel 51,51,63. Old colors unchanged.
- Weather pastel optional, generated locally from the original 22 PNGs using Tools/generate_hello_weather.py; source alpha and shape preserved.
- Direct extension AppIntent "Actualizar batería ClearWidget" receives explicit charger boolean, reuses existing automation events. Native reader retries unknown readings. A fresh event takes precedence for 120s; unknown fallback expires after 900s. Reload only Hello kinds. Timeline requests 5min cadence (OS may defer); no instant rendering guarantee. A known level with unknown charger status shows a neutral battery icon instead of a misleading green icon.
- Unified uses fixed transparent descriptor and view-level native SwiftUI glass/material. Independent Liquid Glass uses its existing native descriptor; equivalence not guaranteed, specifically experimental.
- Final packaging: copy missing exact original resources from Build 44 IPA, never overwrite new compiled binaries or metadata, run pastel generator, verify archive and assets. Device testing still required.
