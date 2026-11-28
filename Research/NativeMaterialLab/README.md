# Native Material Lab

Research-only project. Not a fix or replacement IPA for ClearWidget. No dependency on its original application, accounts, IPC, signing bridge, data caches or artwork.

Four distinct widget kinds are registered. System is an unmodified descriptor control. Clear and Blur request historical native descriptor values 1 and 2, respectively, using only the lab's own widget descriptors. Glass is an unmodified descriptor with transparent content, serving as a system-rendering reference. The Xcode 27.2 iPhone SDK explicitly rejects widgetTexture(.glass) as unavailable in iOS; it is not an iPhone API and was removed. The four Widget types have independent zero-argument initializers required by Widget.

Acceptance criteria:
- System and Glass must be compared with iOS Home Screen normal and clear appearance to confirm the baseline.
- Clear and Blur must differ from the controls under the same global appearance, without any wallpaper image.
- Widget logs must establish whether the expected descriptor collection was intercepted and rewritten. A rewrite is not proof that the renderer accepted it.
- Only once a fixed native descriptor works on the target OS can dynamic switching be investigated separately.
- Production still requires the four modes selectable inside the app; these four gallery widgets are a diagnostic isolation, not that user-facing feature.

References:
- https://github.com/pookjw/ClearAndBlurredWidgets/blob/main/MyWidget/FooObject.mm
- https://mucahitk.com/es/blog/transparent-widget-iphone
- https://developer.apple.com/videos/play/wwdc2026/277/
- https://developer.apple.com/documentation/swiftui/widgetconfiguration/widgettexture(_:)
- https://developer.limneos.net/?framework=ChronoServices.framework&ios=27.0 (index lists glass options; individual headers blocked by verification at time of research)

No private glass enum value is asserted. The private adapter is optional, guarded, and does not edit other processes or signing permissions. CI checks only compilation and identifier scope, not iPhone rendering. No account or device changes are initiated.

## 0.1.1 — device evidence and local tint investigation
On iOS 27.2.1 (24B156), the user's screenshot confirms clear and blur under fullColor; the original glass control did not produce Liquid Glass. The runtime report confirms CHSGlassOptions. iOS 26 headers independently show CHSWidgetTintParameters owns glassOptions, isClearGlass, isAccentedGlass and wantsGlassMaterial. SBHWidgetDisplayConfiguration consumes tintParameters on the host. This does not establish an extension-controlled path. The diagnostic tests only bounded temporary tint objects (filterStyle 0...12), checks method signatures, reads boolean predicates, and lists local class methods relating to tint/glass. No host request, no descriptor changes, no guessed glass mode shipped. The four previously tested widget implementations remain identical.

## 0.1.2 — native visual tests
Device report: tint filterStyle 3/4 returns wantsGlassMaterial and isClearGlass; 5/6 returns accented glass. These are local tint object predicates, not proof that a widget can submit them. No tint parameters are sent to SpringBoard. Two new fixed kinds combine the already validated descriptor styles 1 and 2 with SwiftUI native glassEffect(.clear) in the content layer, removing margins only on those kinds. Original controls retained. A separate local-only descriptor probe checks readback, material predicates and description for candidate preferredBackgroundStyle values. Unknown descriptor values are not shipped to the renderer. Visual tests are experiments, not a claimed optical result. No production changes.

## 0.1.3 — host-only material candidate
Source: https://github.com/flekstore/FlekDeck/blob/afa5061119cb858d76178b081c78de816c376562/WidgetExtension/SystemGlassBackground.swift and AppsWidget.swift. FlekDeck documents style 2 as the host's own glass; it sets ONLY preferredBackgroundStyle during encoding, not transparency or vibrancy, and uses a single family per kind. This is materially different from the lab's proven Blur path. Independent implementation: two fixed-size kinds, normal flags, clear content, guarded encoding of a verified immutable copy of the extension's own descriptor. No raw ivar mutation, no code copied, no guessed tint filterStyle passed as backgroundStyle. Existing 0.1.1 controls unchanged; supersedes the untested SwiftUI combinations from 0.1.2. No production changes. Optical result not verified on iPhone.

## 0.1.4 — Apple WidgetKit configuration
The two new fixed-family kinds use the exported WidgetKit preferredBackgroundStyle(.blur) modifier, as found in Apple widget binaries. The previous style-only encoder hook is removed. Existing Clear/Blur controls retain the scoped legacy hook. The build verifies the real iPhone SDK case symbols, native import and package identifiers. Simulator gallery registration was observed, but on-Home-Screen optical output was not verified: the prior UI test failed to match the Add Widget label with leading whitespace. This is a native-material candidate, not a proven independent Liquid Glass implementation. No wallpaper or synthetic glass background is used.

## 0.1.5 — Compare lighter materials
Four fixed variants on the previously working Clear descriptor: white tint 8%/16%, Ultra Thin Material opacity 50%/85%. Original Clear and host Blur remain unchanged. The opacity controls the SwiftUI material layer, not the host blur radius. Whether the material samples the real Home Screen behind the extension is unverified. No wallpaper capture or synthetic image.

## 0.1.8 — real descriptor serialization observation
Retain the exact native material (style 2); remove the four exact white compensations. Instrument the existing local secure archive of the actual descriptor-fetch result: record encoded key names, object classes, optical scalar values, and exact-descriptor ivar metadata. No guessed optical field is changed. A local secure round-trip is not host acceptance. Tap the exact baseline widget to open a bounded, metadata-only trace in the lab app; reload if the trace is not yet present. Copy the combined report with the runtime inventory. No changes to production.

## 0.1.9 — bounded native candidates from physical 27.2.1 trace
Fresh installs in Original and Clear returned identical visible archive fields. GlassOptions and TintParameters are BSXPCSecureCoding classes and not fields of CHSWidgetDescriptor. CHSWidgetDisplayProperties describes size/scale/gamut only. Only preferredBackgroundStyle=2 passed the local material predicate. Preserve it. Four new independent widget kinds flip the real vibrant, accented, both, or backgroundRemovable flag. Each requires mutable/frozen/secure local decode readback; otherwise falls back to native style 2 without candidate mutation. No guessed glass options, no overlays. Each outcome is recorded ahead of the bounded trace; a local pass is not host acceptance. The app explicitly distinguishes timeline reload from descriptor regeneration. Visual comparison in Original is required; the fixed-background control may suppress material and must be rejected if so.

## Physical 0.1.9 evidence and folder counterexample
Vibrant and fixed-background candidates passed local secure readback without any reported optical change. Accented and combined failed mutable readback, so they are inconclusive. User observed folder chrome remains visually unchanged when switching between Original and Transparent. Audit the exact firmware folder and widget material paths separately; do not assume an icon-host material is available to an ordinary widget extension. This workflow is read-only firmware analysis; no new IPA and no production changes.

## 0.1.10 — native color preference path
Firmware 24B156 folder comparison confirms SBFolderIconImageView.shouldHaveGlass returns true. Its material path is different from SBHWidgetIconStyleConfiguration, whose initializer separately receives imageAppearance, customDisplayConfiguration and boostsWhitePoint. CHUISWidgetHostViewController's _evaluateEffectiveColorScheme reads a policy boolean before consulting client preferences and writes separate content/background schemes; _allowsContentPreferredColorSchemeForScene contains a mode-3 exception. Test only the public SwiftUI preferredColorScheme preference in the existing exact style-2 widgets, without changing descriptor flags, tint or opacity. The labels report actual SwiftUI content colorScheme, not the host background. A preference may be ignored by the host and there is no verified extension-side WhitePointBoost setter. No production changes.

## 0.1.11 — passive real-decode experiment
Implements the attached research report's page 5 protocol, retaining only CWLabExactGlass and its original style-2 encoder. Removes previous descriptor-copy/round-trip path (which could manufacture local decoder events), all alternate widget kinds and color overrides. Records actual initWithBSXPCCoder: calls for tint/glass, both coder initializers for render/configured descriptors, only in own extension. Installs on named classes after ABI verification, retries at startup and rendering, calls original init exactly once with ARC init ownership; never modifies decoded objects. Records bounded metadata, timestamps, PID, process name, cumulative counters, hook coverage, render context and baseline encoder coverage. App saves two manually labeled snapshots and copies both together. Cached widget URLs can be stale; request recapture if timestamps match. A zero counter is inconclusive if hook missing, renderer is cached/separate, or decoder not invoked during observation. Even a differing received object does not prove its mutation could affect host optics. No SpringBoard hooks, no production changes. Mock tests validate call forwarding, return value and scalar readback, not device behavior.

## Physical 0.1.11 result
Same process 4034, same timestamp and timeline entry; the labeled snapshots select fullColor vs accented from one batch, both content dark/background true. Tint/Glass BSXPC, Render NS/BSXPC and Configured NS hooks installed, zero calls; Configured BSXPC unavailable. Baseline encoder once. This is negative evidence for the observed decode path, not proof of universal absence. Do not ship a blind tint setter. Next: static provenance audit of host white-point flag and constructor inputs using exact firmware, annotated disassembly and limited cross references; no new app build needed.
