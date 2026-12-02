import SwiftUI
import WidgetKit
import Photos
import UIKit

// No app-group entitlement, no access to another app's sandbox, no system mutation.
// PhotoKit reads the authorized album in the extension itself.
enum AlbumPhotoSource {
    static func slot(_ date: Date, rotation: AlbumRotation) -> Int {
        Int(floor(date.timeIntervalSince1970 / rotation.seconds))
    }
    static func nextDate(_ date: Date, rotation: AlbumRotation) -> Date {
        Date(timeIntervalSince1970: Double(slot(date, rotation: rotation) + 1) * rotation.seconds)
    }
    static func index(slot: Int, count: Int, order: AlbumOrder, albumID: String) -> Int {
        guard count > 1 else { return 0 }
        let step = ((slot % count) + count) % count
        guard order == .shuffled else { return step }
        var seed: UInt64 = 14695981039346656037
        for byte in albumID.utf8 { seed = (seed ^ UInt64(byte)) &* 1099511628211 }
        let offset = Int(seed % UInt64(count))
        var stride = Int((seed >> 16) % UInt64(count - 1)) + 1
        func gcd(_ a: Int, _ b: Int) -> Int {
            var x = a, y = b
            while y != 0 { let r = x % y; x = y; y = r }
            return x
        }
        while gcd(stride, count) != 1 { stride = stride % (count - 1) + 1 }
        return Int((Int64(step) * Int64(stride) + Int64(offset)) % Int64(count))
    }
    static func image(album: AlbumEntity?, date: Date, rotation: AlbumRotation, order: AlbumOrder) async -> UIImage? {
        guard AlbumLibrary.authorized, let album,
              let collection = PHAssetCollection.fetchAssetCollections(withLocalIdentifiers: [album.id], options: nil).firstObject else { return nil }
        let options = PHFetchOptions()
        options.predicate = NSPredicate(format: "mediaType == %d", PHAssetMediaType.image.rawValue)
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: true)]
        let assets = PHAsset.fetchAssets(in: collection, options: options)
        guard assets.count > 0 else { return nil }
        let selected = index(slot: slot(date, rotation: rotation), count: assets.count, order: order, albumID: album.id)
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

struct AlbumSmallView: View {
    let photo: UIImage?
    let albumSelected: Bool
    let opacity: Double
    let weather: WeatherReading
    let appearance: WidgetAppearance
    var body: some View {
        GeometryReader { g in
            let s = min(g.size.width, g.size.height) / 260
            let frame = RoundedRectangle(cornerRadius: 25 * s, style: .continuous)
            let clock = RoundedRectangle(cornerRadius: 19 * s, style: .continuous)
            let edge = Color(red: 80.0/255, green: 88.0/255, blue: 102.0/255).opacity(0.85)
            ZStack(alignment: .topLeading) {
                ZStack {
                    if let photo {
                        Image(uiImage: photo)
                            .resizable()
                            .widgetAccentedRenderingMode(.fullColor)
                            .scaledToFill()
                            .frame(width: 222 * s, height: 222 * s)
                            .clipped()
                            .opacity(opacity)
                    } else {
                        VStack(spacing: 5*s) {
                            Image(systemName: "photo.on.rectangle").font(.system(size: 30*s))
                            Text(albumSelected ? "Foto no disponible" : "Elegí un álbum")
                                .font(.system(size: 12*s, weight: .medium))
                        }.foregroundStyle(.white.opacity(0.75))
                    }
                }
                .frame(width: 222*s, height: 222*s)
                .clipShape(frame)
                .overlay { frame.strokeBorder(edge, lineWidth: 6*s) }
                .position(x: 135*s, y: 125*s)
                if weather.current != nil {
                    VStack(spacing: 1*s) {
                        weatherIcon
                            .frame(width: 39*s, height: 39*s)
                        Text(WeatherReading.degrees(weather.current))
                            .font(.custom("Dosis-Bold", fixedSize: 23*s))
                            .lineLimit(1)
                    }
                    .frame(width: 64*s, height: 68*s)
                    .position(x: 204*s, y: 193*s)
                    .accessibilityElement(children: .combine)
                }
                ZStack {
                    clock.fill(Color(red: 44.0/255, green: 51.0/255, blue: 62.0/255).opacity(0.86))
                    clock.strokeBorder(edge, lineWidth: 6*s)
                    Text(.currentDate, format: .dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits).locale(Locale(identifier: "es_AR")))
                        .font(.custom("Dosis-Bold", fixedSize: 27*s))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .frame(width: 96*s)
                }
                .frame(width: 112*s, height: 49*s)
                .position(x: 65*s, y: 226.5*s)
            }
            .frame(width: 260*s, height: 260*s)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .foregroundStyle(.white)
        .containerBackground(for: .widget) { Color.clear }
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
