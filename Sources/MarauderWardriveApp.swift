import SwiftUI

@main
struct MarauderWardriveApp: App {
    @State private var selectedTab = 0
    @State private var snapshot = WardriveSnapshot.empty
    private let store = LocalWardriveStore.defaultStore

    var body: some Scene {
        WindowGroup {
            TabView(selection: $selectedTab) {
                DashboardView(snapshot: snapshot)
                    .tabItem { Label("Resumen", systemImage: "square.grid.2x2") }
                    .tag(0)

                CapturesView(captures: snapshot.captures)
                    .tabItem { Label("Capturas", systemImage: "dot.radiowaves.left.and.right") }
                    .tag(1)

                TargetsView(targets: snapshot.targets)
                    .tabItem { Label("Objetivos", systemImage: "scope") }
                    .tag(2)

                MapStatusView()
                    .tabItem { Label("Mapa", systemImage: "map") }
                    .tag(3)
            }
            .tint(Color.cyan)
            .preferredColorScheme(.dark)
            .task {
                snapshot = await store.snapshot()
            }
        }
    }
}

private struct DashboardView: View {
    let snapshot: WardriveSnapshot

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("MARAUDER")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .tracking(3)
                            .foregroundStyle(.cyan)
                        Text("Wardrive")
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                        Text("Panel local de capturas y dispositivos")
                            .foregroundStyle(.secondary)
                    }
                    HStack(spacing: 12) {
                        MetricCard(title: "Capturas", value: snapshot.captures.count, symbol: "dot.radiowaves.left.and.right")
                        MetricCard(title: "Objetivos", value: snapshot.targets.count, symbol: "scope")
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Estado del sistema", systemImage: "checkmark.shield")
                            .font(.headline)
                        StatusLine(title: "Almacenamiento", detail: "Local · persistencia JSON")
                        StatusLine(title: "Conexión Marauder", detail: "Pendiente de integrar USB/Bluetooth")
                        StatusLine(title: "Cartografía offline", detail: "Motor y mapas pendientes de integrar")
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 16))
                }
                .padding()
            }
            .background(Color(red: 0.035, green: 0.045, blue: 0.06))
            .navigationTitle("Panel")
        }
    }
}

private struct MetricCard: View {
    let title: String
    let value: Int
    let symbol: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: symbol).foregroundStyle(.cyan)
            Text(value.formatted()).font(.system(size: 28, weight: .bold, design: .rounded))
            Text(title).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 16))
    }
}

private struct StatusLine: View {
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top) {
            Text(title).font(.subheadline.weight(.medium))
            Spacer(minLength: 8)
            Text(detail).font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.trailing)
        }
    }
}

private struct CapturesView: View {
    let captures: [WardriveCapture]

    var body: some View {
        NavigationStack {
            Group {
                if captures.isEmpty {
                    ContentUnavailableView("Sin capturas", systemImage: "dot.radiowaves.left.and.right",
                                           description: Text("Importa archivos de captura para empezar a construir tu histórico."))
                } else {
                    List(captures) { capture in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(capture.displayName).font(.headline)
                            Text(capture.identifier).font(.caption.monospaced()).foregroundStyle(.secondary)
                            Text(capture.detectedAt.formatted(date: .numeric, time: .shortened))
                                .font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                    .scrollContentBackground(.hidden)
                }
            }
            .background(Color(red: 0.035, green: 0.045, blue: 0.06))
            .navigationTitle("Capturas")
        }
    }
}

private struct TargetsView: View {
    let targets: [SavedTarget]

    var body: some View {
        NavigationStack {
            Group {
                if targets.isEmpty {
                    ContentUnavailableView("Sin objetivos guardados", systemImage: "scope",
                                           description: Text("Los objetivos que marques se conservarán en el almacenamiento local."))
                } else {
                    List(targets) { target in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(target.label).font(.headline)
                            Text(target.identifier).font(.caption.monospaced()).foregroundStyle(.secondary)
                        }
                    }
                    .scrollContentBackground(.hidden)
                }
            }
            .background(Color(red: 0.035, green: 0.045, blue: 0.06))
            .navigationTitle("Objetivos")
        }
    }
}

private struct MapStatusView: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView("Cartografía en integración",
                                   systemImage: "map",
                                   description: Text("La vista definitiva utilizará mapas vectoriales locales de España. Esta pantalla no presenta todavía un mapa ni ubicaciones inventadas."))
                .background(Color(red: 0.035, green: 0.045, blue: 0.06))
                .navigationTitle("Mapa offline")
        }
    }
}
