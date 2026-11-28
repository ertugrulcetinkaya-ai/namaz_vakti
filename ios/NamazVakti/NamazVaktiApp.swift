import SwiftUI

@main
struct NamazVaktiApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var model: AppModel

    init() {
        let model = AppModel()
        _model = StateObject(wrappedValue: model)
        BackgroundPrayerRefresh.register(model: model)
    }

    var body: some Scene {
        WindowGroup {
            RootView(model: model)
                .environmentObject(model.settings)
                .task { await model.bootstrap() }
                .onChange(of: scenePhase) { _, phase in
                    guard phase == .active else { return }
                    Task { await model.appBecameActive() }
                }
        }
    }
}

private struct RootView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        Group {
            if model.catalog == nil {
                ContentUnavailableView(
                    "İlçe listesi açılamadı",
                    systemImage: "exclamationmark.triangle",
                    description: Text("Uygulamayı yeniden başlatmayı deneyin.")
                )
            } else if model.selectedDistrict == nil {
                NavigationStack { DistrictSelectionView(model: model, firstRun: true) }
            } else {
                HomeView(model: model)
            }
        }
        .tint(Color.emerald)
    }
}
