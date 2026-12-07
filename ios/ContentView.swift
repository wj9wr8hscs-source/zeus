import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject private var store: CaptureStore
    @EnvironmentObject private var transport: TransportDiscovery
    @State private var query = ""
    @State private var target = ""
    @State private var showingImporter = false
    @State private var message = "Base local preparada"

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("MARAUDER WARDRIVE").font(.title2.bold()).foregroundStyle(.cyan)
                    Text("Gestión local de capturas · modo offline").font(.caption).foregroundStyle(.secondary)
                }.frame(maxWidth: .infinity, alignment: .leading)

                HStack {
                    Button("Importar JSON") { showingImporter = true }
                    Button("Actualizar USB") { transport.refreshUSB() }
                    Button("Buscar BLE") { transport.startBluetoothDiscovery() }
                }.buttonStyle(.borderedProminent).tint(.cyan)

                TextField("Buscar MAC / BSSID / SSID / tipo", text: $query)
                    .textFieldStyle(.roundedBorder)

                HStack {
                    TextField("Objetivo manual", text: $target).textFieldStyle(.roundedBorder)
                    Button("Guardar") { store.addTarget(target); target = "" }
                        .buttonStyle(.bordered)
                }

                List {
                    Section("Observaciones · \(store.observations.count)") {
                        ForEach(store.filtered(query)) { item in
                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.ssid.isEmpty ? "SSID desconocido" : item.ssid).font(.headline)
                                Text("\(item.mac) · \(item.deviceType)").font(.caption).foregroundStyle(.secondary)
                                if let lat = item.latitude, let lon = item.longitude {
                                    Text("Observación: \(lat), \(lon)").font(.caption2).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    Section("Objetivos manuales · \(store.targets.count)") {
                        ForEach(store.targets) { Text($0.value) }
                    }
                    Section("Conexión · USB prioritario") {
                        Text(transport.connectedUSBAccessories.isEmpty ? "No se detectan accesorios iOS compatibles" : transport.connectedUSBAccessories.joined(separator: "\n"))
                        Text(transport.bluetoothState)
                        ForEach(transport.discoveredBLE, id: \.self) { Text("BLE: \($0)") }
                    }
                }
                Text(message).font(.caption).foregroundStyle(.secondary)
            }
            .padding()
            .background(Color(red: 0.035, green: 0.045, blue: 0.06))
            .navigationTitle("Marauder Wardrive")
            .navigationBarTitleDisplayMode(.inline)
            .fileImporter(isPresented: $showingImporter, allowedContentTypes: [.json], allowsMultipleSelection: false) { result in
                do {
                    let url = try result.get().first!
                    let scoped = url.startAccessingSecurityScopedResource()
                    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                    try store.importJSON(Data(contentsOf: url), source: url.lastPathComponent)
                    message = "Importación completada"
                } catch { message = "Error al importar: \(error.localizedDescription)" }
            }
        }
        .tint(.cyan)
    }
}
