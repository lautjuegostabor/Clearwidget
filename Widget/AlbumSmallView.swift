import SwiftUI
import WidgetKit
import Photos
import UIKit
import CoreText
import AppIntents

// No app-group entitlement, no access to another app's sandbox, no system mutation.
// PhotoKit reads the authorized album in the extension itself.
enum AlbumPhotoSource {
    static func image(album: AlbumEntity?, date: Date, rotation: AlbumRotation, order: AlbumOrder) async -> UIImage? {
        guard AlbumLibrary.authorized, let album,
              let collection = PHAssetCollection.fetchAssetCollections(withLocalIdentifiers: [album.id], options: nil).firstObject else { return nil }
        let options = PHFetchOptions()
        options.predicate = NSPredicate(format: "mediaType == %d", PHAssetMediaType.image.rawValue)
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: true)]
        let assets = PHAsset.fetchAssets(in: collection, options: options)
        guard assets.count > 0 else { return nil }
        let selected = AlbumSchedule.index(slot: AlbumSchedule.slot(date, seconds: rotation.seconds), count: assets.count, shuffled: order == .shuffled, albumID: album.id)
        let request = PHImageRequestOptions()
        request.deliveryMode = .highQualityFormat
        request.resizeMode = .exact
        request.isNetworkAccessAllowed = true
        request.isSynchronous = false
        // Bound the whole request. iCloud-only images must not stall WidgetKit.
        return await withCheckedContinuation { continuation in
            let pending = AlbumImageRequest(continuation: continuation)
            let id = PHImageManager.default().requestImage(for: assets.object(at: selected),
                targetSize: CGSize(width: 512, height: 512), contentMode: .aspectFill, options: request) { image, info in
                if (info?[PHImageResultIsDegradedKey] as? Bool) == true {
                    pending.remember(image)
                    return
                }
                pending.finish(image)
            }
            pending.setID(id)
            DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 3) { pending.finish(nil) }
        }
    }
}

private final class AlbumImageRequest: @unchecked Sendable {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<UIImage?, Never>?
    private var requestID: PHImageRequestID?
    private var degraded: UIImage?
    init(continuation: CheckedContinuation<UIImage?, Never>) { self.continuation = continuation }
    func setID(_ id: PHImageRequestID) {
        lock.lock()
        let alreadyFinished = continuation == nil
        if !alreadyFinished { requestID = id }
        lock.unlock()
        if alreadyFinished { PHImageManager.default().cancelImageRequest(id) }
    }
    func remember(_ image: UIImage?) {
        lock.lock(); defer { lock.unlock() }
        if continuation != nil, let image { degraded = image }
    }
    func finish(_ image: UIImage?) {
        lock.lock()
        guard let c = continuation else { lock.unlock(); return }
        continuation = nil
        let output = image ?? degraded
        degraded = nil
        let id = requestID
        lock.unlock()
        if let id { PHImageManager.default().cancelImageRequest(id) }
        c.resume(returning: output)
    }
}

private enum AlbumTypography {
    static let registered: Void = {
        if let url = Bundle.main.url(forResource: "Dosis-Bold", withExtension: "ttf") {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }()
    static func font(_ size: CGFloat) -> Font {
        _ = registered
        return .custom("Dosis-Bold", fixedSize: size)
    }
}

// Draw the photo into an RGBA surface, preserving alpha before WidgetKit
// serializes the image. No wallpaper, black matte, or opaque intermediate.
enum AlbumPhotoAlpha {
    static func apply(_ image: UIImage?, opacity: Double) -> UIImage? {
        guard let image else { return nil }
        let fraction = min(1, max(0, opacity))
        if fraction == 1 { return image }
        let format = UIGraphicsImageRendererFormat()
        format.opaque = false
        format.scale = 1
        format.preferredRange = .standard
        let size = CGSize(width: 512, height: 512)
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            let factor = max(size.width / max(1,image.size.width), size.height / max(1,image.size.height))
            let w = image.size.width * factor, h = image.size.height * factor
            image.draw(in: CGRect(x:(size.width-w)/2,y:(size.height-h)/2,width:w,height:h),
                       blendMode: .normal, alpha: CGFloat(fraction))
        }
    }
}

struct AlbumSmallView: View {
    let photo: UIImage?
    let albumSelected: Bool
    let weather: WeatherReading
    let appearance: WidgetAppearance
    let shortcut: SystemShortcut?
    private let outerEdge = Color(red: 26.0/255, green: 27.0/255, blue: 32.0/255)
    private let innerEdge = Color(red: 31.0/255, green: 34.0/255, blue: 41.0/255)
    var body: some View {
        GeometryReader { g in
            let s = min(g.size.width, g.size.height) / 260
            Group {
                if let shortcut {
                    Button(intent: RunSystemShortcutIntent(shortcut: shortcut)) {
                        artwork(s).contentShape(.interaction, Rectangle())
                    }
                } else {
                    Button(intent: StayOnGlassSmall()) {
                        artwork(s).contentShape(.interaction, Rectangle())
                    }
                }
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            .accessibilityHint(shortcut == nil ? "Sin acción configurada" : "Abrir acción configurada")
        }
        .foregroundStyle(.white)
        .containerBackground(for: .widget) { Color.clear }
    }

    private func artwork(_ s: CGFloat) -> some View {
        let photoInset: CGFloat = 15*s
        let side: CGFloat = 230*s
        let frame = ContainerRelativeShape().inset(by: photoInset)
        let clock = RoundedRectangle(cornerRadius: 17*s, style: .continuous)
        // A single concentric frame; identical edge treatments on the clock.
        return ZStack {
            ZStack {
                if let photo {
                    Image(uiImage: photo)
                        .resizable()
                        .widgetAccentedRenderingMode(.fullColor)
                        .scaledToFill()
                        .frame(width: side, height: side)
                        .clipped()
                } else {
                    VStack(spacing: 5*s) {
                        Image(systemName: "photo.on.rectangle").font(.system(size: 30*s))
                        Text(albumSelected ? "Foto no disponible" : "Elegí un álbum")
                            .font(.system(size: 12*s, weight: .medium))
                    }.foregroundStyle(.white.opacity(0.75))
                }
            }
            .frame(width: side, height: side)
            .frame(width: 260*s, height: 260*s)
            .clipShape(frame)
            .overlay { frame.strokeBorder(outerEdge, lineWidth: 4*s) }
            .overlay { frame.inset(by: 1.5*s).strokeBorder(innerEdge, lineWidth: 1.5*s) }

            if weather.current != nil {
                VStack(spacing: 1*s) {
                    weatherIcon.frame(width: 35*s, height: 35*s)
                        .shadow(color: .black.opacity(0.80), radius: 1.5*s, x: 0, y: 1*s)
                        .shadow(color: .black.opacity(0.40), radius: 4*s, x: 0, y: 1*s)
                    Text(WeatherReading.degrees(weather.current))
                        .font(AlbumTypography.font(23*s))
                        .lineLimit(1)
                        .shadow(color: .black.opacity(0.85), radius: 1.5*s, x: 0, y: 1*s)
                        .shadow(color: .black.opacity(0.45), radius: 4*s, x: 0, y: 1*s)
                }
                .frame(width: 64*s, height: 66*s, alignment: .center)
                .position(x: 195*s, y: 200*s)
                .accessibilityElement(children: .combine)
            }

            ZStack {
                clock.fill(outerEdge.opacity(0.88))
                clock.strokeBorder(outerEdge, lineWidth: 4*s)
                clock.inset(by: 1.5*s).strokeBorder(innerEdge, lineWidth: 1.5*s)
                Text(.currentDate, format: .dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits).locale(Locale(identifier: "es_AR")))
                    .font(AlbumTypography.font(26*s))
                    .monospacedDigit()
                    .multilineTextAlignment(.center)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: true)
                    .frame(width: 98*s, height: 40*s, alignment: .center)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            }
            .frame(width: 112*s, height: 48*s)
            .position(x: 65*s, y: 227*s)
        }
        .frame(width: 260*s, height: 260*s)
    }
    @ViewBuilder private var weatherIcon: some View {
        if let name = AlbumWeatherGlyph.asset(condition: weather.appleCondition, code: weather.code, day: weather.isDay),
           let url = Bundle.main.url(forResource: "AlbumWeather-" + name, withExtension: "png"),
           let image = UIImage(contentsOfFile: url.path) {
            Image(uiImage: image).resizable().widgetAccentedRenderingMode(.fullColor).scaledToFit()
        } else {
            Image(systemName: weather.symbol).resizable().scaledToFit()
        }
    }
}
