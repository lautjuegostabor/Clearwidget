import SwiftUI
import WidgetKit
import UIKit

@main
struct MaterialLabApp: App {
    var body: some Scene { WindowGroup { LabView() } }
}
private struct LabView: View {
    @AppStorage("CWLabPassiveReceived.v2") private var report = ""
    @AppStorage("CWLabPassiveOriginal.v2") private var original = ""
    @AppStorage("CWLabPassiveTransparent.v2") private var transparent = ""
    var body: some View {
        NavigationStack {
            List {
                Section("Prueba · 0.1.11") {
                    Text("Retira los widgets del laboratorio anteriores. En Original, añade Lab · Cristal original y tócalo. Guarda Original. Cambia a Transparente, toca el widget y guarda Transparente.")
                    Text("Si la captura no cambia, solicita recarga, regresa a inicio y toca nuevamente. No guardes dos capturas con la misma hora de captura.").font(.caption)
                    Button("Solicitar recarga") { WidgetCenter.shared.reloadAllTimelines() }
                }
                Section("Captura recibida") {
                    Text(report.isEmpty ? "Todavía no recibida. Toca el widget." : report).font(.caption2.monospaced()).textSelection(.enabled)
                    Button("Guardar Original") { original = report }.disabled(report.isEmpty)
                    Button("Guardar Transparente") { transparent = report }.disabled(report.isEmpty || report == original)
                    Button("Copiar ambas capturas") {
                        UIPasteboard.general.string = "ORIGINAL (etiqueta manual)\n" + original + "\n\nTRANSPARENTE (etiqueta manual)\n" + transparent
                    }.disabled(original.isEmpty || transparent.isEmpty || original == transparent)
                    Button("Borrar capturas guardadas", role: .destructive) {
                        original = ""; transparent = ""; report = ""
                    }
                    Text("Original: \(original.isEmpty ? "pendiente" : "guardado") · Transparente: \(transparent.isEmpty ? "pendiente" : "guardado")").font(.caption)
                }
                Section("Alcance") {
                    Text("Los contadores son llamadas de decodificación dentro de la extensión, acumuladas entre procesos; no son prueba de origen SpringBoard. hook=NO indica falta de cobertura. Una recarga no garantiza que iOS vuelva a decodificar.")
                    Text("No cambia parámetros de cristal, no simula el fondo y no modifica ClearWidget.")
                }
            }.navigationTitle("Material Lab")
        }
        .onOpenURL { url in
            guard url.scheme == "cwmateralab", url.host == "trace",
                  let encoded = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first(where: { $0.name == "data" })?.value,
                  encoded.utf8.count <= 8800, let bytes = Data(base64Encoded: encoded), bytes.count <= 6500,
                  let value = String(data: bytes, encoding: .utf8), value.hasPrefix("NativeMaterialLab 0.1.11\n") else { return }
            report = value
        }
    }
}
