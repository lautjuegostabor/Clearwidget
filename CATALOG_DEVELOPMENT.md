# Catalog consolidation — development only

Base: ClearWidget 0.5.37 / build 43 (7a580a21e9bd10dd944cc0cc03cab7a9b8f31f5a).
Eight registered designs, with instance configuration. Legacy implementations remain in source for comparison.

**Release blocker:** GlassDescriptorHook assigns preferredBackgroundStyle by widget kind, not by configured instance. The experimental catalog kinds request Clear and select their SwiftUI surface independently. Existing native Liquid Glass/Blur descriptors are not proven equivalent to these new instance-local layers. Do not merge, delete the old branch, or distribute an IPA until two simultaneous instances of each finish have been compared on iOS. Original/System composition also needs verification. Preserve all previous approved crystal resources (including earlier versions) before promotion.

Small Info: existing Medium04-Info raster and AlbumWeather assets are reused. VolteRounded-Bold.ttf must be supplied privately from the user's ZIP; do not commit the font or Android scripts to the public repository. Calendar, Battery, Recharge Battery and Remove Battery must be obtained as licensed original SVGs, then rasterized as loose PNGs before signing (the legacy build overwrites Assets.car). Expected filenames: SmallInfoCalendar.png, SmallInfoBattery.png, SmallInfoRecharge.png, SmallInfoBatterySaving.png, SmallInfoBatteryCritical.png. Preserve their two tonal layers; charging green must be the exact existing Grimoire palette, saving yellow. No substituted glyphs. Verify missing assets, greeting artwork and palette before packaging.

Existing Build 43 workflow source assertions refer to legacy registrations; update them and add catalog/battery/layout tests before compiling. No automatic workflow is enabled for this development branch. On-device battery state/refresh and all independent SystemShortcut actions still require verification.
