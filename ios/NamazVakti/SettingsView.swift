import SwiftUI

struct SettingsView: View {
    @ObservedObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var showsDistricts = false

    var body: some View {
        Form {
            Section("Konum") {
                Button {
                    showsDistricts = true
                } label: {
                    HStack {
                        Label("İlçe", systemImage: "mappin.and.ellipse")
                            .foregroundStyle(.primary)
                        Spacer()
                        Text(model.selectedDistrict?.displayName ?? "Seçilmedi")
                            .foregroundStyle(.secondary)
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                }
            }

            Section {
                ForEach(PrayerTimeID.allCases) { prayer in
                    Toggle(isOn: Binding(
                        get: { model.settings.isNotificationEnabled(for: prayer) },
                        set: { enabled in
                            Task { await model.setNotificationEnabled(enabled, for: prayer) }
                        }
                    )) {
                        Text(prayer.displayName)
                            .font(AppTypography.body())
                    }
                }
            } header: {
                Text("Vakit bildirimleri")
            } footer: {
                Text("Bildirim izni, ilk vakti açtığınızda istenir.")
            }

            if let error = model.errorMessage {
                Section {
                    Text(error)
                        .font(AppTypography.body(13))
                        .foregroundStyle(.red)
                }
            }

            Section {
                NavigationLink {
                    AboutView()
                } label: {
                    Label("Hakkında", systemImage: "info.circle")
                        .font(AppTypography.body())
                }
            }
        }
        .navigationTitle("Ayarlar")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Bitti") { dismiss() }
            }
        }
        .sheet(isPresented: $showsDistricts) {
            NavigationStack { DistrictSelectionView(model: model) }
        }
    }
}

private struct AboutView: View {
    private var version: String {
        let info = Bundle.main.infoDictionary
        return "\(info?["CFBundleShortVersionString"] as? String ?? "1.0") (\(info?["CFBundleVersion"] as? String ?? "1"))"
    }

    var body: some View {
        List {
            Section("Namaz Vakti") {
                LabeledContent("Sürüm", value: version)
                Text("İlçenizin namaz vakitlerini gösterir ve seçtiğiniz vakitler için bildirim planlar.")
                    .font(AppTypography.body(14))
                    .foregroundStyle(.secondary)
            }

            Section("Lisans") {
                Text("Uygulama kodu MIT Lisansı ile sunulur. Servis yanıtları ve veri kümeleri kendi kullanım koşullarına tabidir.")
                    .font(AppTypography.body(14))
            }

            Section("Veri kaynakları") {
                attribution("Diyanet İşleri Başkanlığı", detail: "Vakit verileri Diyanet kaynaklıdır; veri yansıması üçüncü tarafça sunulur.")
                attribution("AlAdhan", detail: "Yansıma verisine erişilemediğinde yedek vakit hesabı.")
                attribution("OCHA COD-AB", detail: "İlçe koordinatları, CC BY-IGO.")
            }

            Section("Yazı tipleri") {
                Text("Inter ve Noto Serif; SIL Open Font License 1.1.")
                    .font(AppTypography.body(14))
            }
        }
        .navigationTitle("Hakkında")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func attribution(_ title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(AppTypography.emphasis(15))
            Text(detail).font(AppTypography.body(13)).foregroundStyle(.secondary)
        }
        .padding(.vertical, 3)
    }
}
