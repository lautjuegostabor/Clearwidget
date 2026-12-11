import SwiftUI
import AppIntents
import WidgetKit

// Instance-level presentation only. The descriptor hook still operates per kind;
// exact native material equivalence must be verified on device before migration.
enum CatalogFinish: String, AppEnum {
    case original, clear, liquidGlass, blur, crystal
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Acabado"
    static var caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .original: "Original", .clear: "Transparente", .liquidGlass: "Liquid Glass (prueba)",
        .blur: "Blur (prueba)", .crystal: "Crystal"
    ]
    var surface: WidgetSurface {
        switch self {
        case .crystal: return .crystal
        case .blur: return .blur
        default: return .original
        }
    }
    var appearance: WidgetAppearance {
        switch self {
        case .original: return .system
        case .liquidGlass: return .liquidGlass
        default: return .clear
        }
    }
}

struct CatalogNativeGlass: View {
    var opacity: Double = 1
    var body: some View {
        Color.clear
            .glassEffect(.clear, in: ContainerRelativeShape())
            .opacity(opacity)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
