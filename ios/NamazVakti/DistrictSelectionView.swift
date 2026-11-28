import SwiftUI

struct DistrictSelectionView: View {
    @ObservedObject var model: AppModel
    var firstRun = false

    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""
    @State private var selectedProvinceID: String?

    private var catalog: DistrictCatalog? { model.catalog }
    private var selectedProvince: Province? {
        catalog?.provinces.first { $0.id == selectedProvinceID }
    }

    var body: some View {
        List {
            if let catalog {
                if !searchText.isEmpty {
                    Section("Arama sonuçları") {
                        ForEach(catalog.search(searchText)) { district in
                            districtRow(district)
                        }
                    }
                } else if let selectedProvince {
                    Section("\(selectedProvince.name) ilçeleri") {
                        ForEach(catalog.districts(in: selectedProvince.id)) { district in
                            districtRow(district)
                        }
                    }
                } else {
                    Section("İller") {
                        ForEach(catalog.provinces.sorted { $0.name < $1.name }) { province in
                            Button {
                                selectedProvinceID = province.id
                            } label: {
                                HStack {
                                    Text(province.name)
                                        .font(AppTypography.body())
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.tertiary)
                                }
                            }
                            .foregroundStyle(.primary)
                        }
                    }
                }
            } else {
                Text("İlçe listesi açılamadı.")
            }
        }
        .searchable(
            text: $searchText,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: "İl veya ilçe ara"
        )
        .navigationTitle(firstRun ? "İlçe seçin" : "İlçe değiştir")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if selectedProvinceID != nil && searchText.isEmpty {
                ToolbarItem(placement: .topBarLeading) {
                    Button("İllere dön") { selectedProvinceID = nil }
                }
            }
            if !firstRun {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Bitti") { dismiss() }
                }
            }
        }
    }

    @ViewBuilder
    private func districtRow(_ district: District) -> some View {
        Button {
            Task {
                await model.selectDistrict(district)
                dismiss()
            }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(district.name)
                        .font(AppTypography.body())
                    if !searchText.isEmpty {
                        Text(district.provinceName)
                            .font(AppTypography.body(12))
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                if model.settings.selectedDistrictID == district.id {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Color.emerald)
                }
            }
        }
        .foregroundStyle(.primary)
    }
}
