import SwiftUI
import WidgetKit
import UIKit

@main
struct MaterialLabApp: App {
    var body: some Scene {
        WindowGroup { LabView() }
    }
}

private struct LabView: View {
    @State private var result = "Sin consultar"
    @State private var inventory = ""
    @AppStorage("CWLabReceivedTrace.v1") private var archiveTrace = ""
    var body: some View {
        NavigationStack {
            List {
                Section("Comparación aislada") {
                    Text("Cristal original: agrega Lab · Cristal original (tamaño pequeño) con apariencia global normal. El sistema recibe el descriptor original sin capas de color.")
                    Text("Con los iconos en Original, compara Cristal original, Cristal claro y Cristal oscuro. Se conserva el descriptor de estilo 2. Las variantes sólo solicitan al sistema una preferencia cromática de contenido; iOS puede ignorarla para el fondo.")
                    Text("Clear: descriptor transparente, estilo 1.")
                    Text("Blur: descriptor translúcido, estilo 2.")
                    Text("Material Apple S/M: referencias previas.")
                }
                Section("Estado de WidgetKit") {
                    Button("Consultar widgets añadidos") {
                        WidgetCenter.shared.getCurrentConfigurations { response in
                            DispatchQueue.main.async {
                                switch response {
                                case .success(let widgets):
                                    result = widgets.map { $0.kind }.sorted().joined(separator:"\n")
                                    if result.isEmpty { result = "Ninguno añadido." }
                                case .failure(let error): result = error.localizedDescription
                                }
                            }
                        }
                    }
                    Text(result).font(.footnote)
                }
                Section("Archivo real · 0.1.10") {
                    Text("Añade Cristal original. Si no aparece el informe, pulsa Actualizar y toca el widget en inicio.")
                    Button("Solicitar recarga de vistas") {
                        WidgetCenter.shared.reloadAllTimelines()
                    }
                    Text("La recarga de vistas no garantiza regenerar el descriptor. Comprueba Captured en el informe.").font(.caption)
                    if !archiveTrace.isEmpty {
                        Text(archiveTrace).font(.caption2.monospaced()).textSelection(.enabled)
                        Button("Copiar informe del archivo") { UIPasteboard.general.string = archiveTrace }
                    }
                    Button("Copiar diagnóstico completo") {
                        UIPasteboard.general.string = archiveTrace + "\n\n" + CWLabRuntimeInventory()
                    }.disabled(archiveTrace.isEmpty)
                }
                Section("Diagnóstico de cristal · 0.1.10") {
                    Button("Inspeccionar ChronoServices") { inventory = CWLabRuntimeInventory() }
                    Text("Consulta firmas y objetos temporales de color. No cambia la apariencia ni envía parámetros a SpringBoard.").font(.caption)
                    if !inventory.isEmpty {
                        Button("Copiar informe") { UIPasteboard.general.string = inventory }
                        Text(inventory).font(.caption2.monospaced()).textSelection(.enabled)
                    }
                }
                Section("Alcance") {
                    Text("Proyecto de investigación independiente. No cambia el aspecto de ClearWidget. No usa capturas del fondo, IPC ni cuentas Apple.")
                    Text("La presencia de un widget no demuestra que SpringBoard acepte su descriptor.")
                }
            }.navigationTitle("Laboratorio de material")
        }
        .onOpenURL { url in
            guard url.scheme == "cwmateralab", url.host == "trace",
                  let encoded = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first(where: { $0.name == "data" })?.value,
                  encoded.utf8.count <= 5700, let bytes = Data(base64Encoded: encoded), bytes.count <= 4200,
                  let report = String(data: bytes, encoding: .utf8) else { return }
            archiveTrace = report
        }
    }
}
