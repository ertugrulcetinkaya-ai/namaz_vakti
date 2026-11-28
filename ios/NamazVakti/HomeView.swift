import SwiftUI

struct HomeView: View {
    @ObservedObject var model: AppModel
    @State private var showsSettings = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    if let snapshot = model.snapshot {
                        prayerContent(snapshot)
                    } else if model.isLoading {
                        ProgressView("Vakitler yükleniyor…")
                            .frame(maxWidth: .infinity, minHeight: 300)
                    } else {
                        unavailableContent
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 16)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .refreshable { await model.refresh() }
            .navigationTitle("Namaz Vakti")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showsSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("Ayarlar")
                }
            }
            .sheet(isPresented: $showsSettings) {
                NavigationStack { SettingsView(model: model) }
            }
        }
    }

    @ViewBuilder
    private func prayerContent(_ snapshot: PrayerSnapshot) -> some View {
        TimelineView(.periodic(from: .now, by: 60)) { timeline in
            let now = timeline.date
            let today = PrayerClock.localDateString(now)
            let todayData = snapshot.days.first { $0.date == today }
            let next = PrayerClock.nextPrayer(in: snapshot.days, after: now)

            VStack(spacing: 18) {
                VStack(spacing: 4) {
                    Text(model.selectedDistrict?.displayName ?? "İlçe seçilmedi")
                        .font(AppTypography.title(24))
                        .multilineTextAlignment(.center)
                    Text(PrayerClock.displayGregorianDate(now))
                        .font(AppTypography.body(14))
                        .foregroundStyle(.secondary)
                    if let hijri = todayData?.hijriText {
                        Text(hijri)
                            .font(AppTypography.body(14))
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.top, 4)

                if let next {
                    EmeraldCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("SIRADAKİ VAKİT")
                                .font(AppTypography.emphasis(12))
                                .tracking(1.2)
                            HStack(alignment: .firstTextBaseline) {
                                Text(next.prayer.displayName)
                                    .font(AppTypography.title(28))
                                Spacer()
                                Text(PrayerClock.countdown(to: next.date, from: now))
                                    .font(AppTypography.emphasis(21).monospacedDigit())
                            }
                            Text(PrayerClock.displayTime(next.date))
                                .font(AppTypography.body(14))
                        }
                    }
                }

                if snapshot.isOffline {
                    Label("Çevrimdışı · kayıtlı veriler gösteriliyor", systemImage: "wifi.slash")
                        .font(AppTypography.body(13))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .foregroundStyle(.secondary)
                }

                if let todayData {
                    VStack(spacing: 0) {
                        ForEach(PrayerTimeID.allCases) { prayer in
                            let isNext = next?.prayer == prayer
                            HStack(spacing: 12) {
                                Text(prayer.displayName)
                                    .font(isNext ? AppTypography.emphasis() : AppTypography.body())
                                Spacer()
                                Text(todayData.time(for: prayer))
                                    .font(AppTypography.emphasis().monospacedDigit())
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 15)
                            .foregroundStyle(isNext ? Color.emerald : Color.primary)
                            .background(isNext ? Color.gold.opacity(0.35) : Color.clear)
                            if prayer != PrayerTimeID.allCases.last {
                                Divider().padding(.leading, 16)
                            }
                        }
                    }
                    .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
                } else {
                    ContentUnavailableView(
                        "Bugünün vakitleri bulunamadı",
                        systemImage: "calendar.badge.exclamationmark",
                        description: Text("Aşağı çekerek yeniden deneyin.")
                    )
                }

                Text("Son güncelleme: \(PrayerClock.displayLastUpdated(snapshot.fetchedAt))")
                    .font(AppTypography.body(12))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if model.isRefreshing {
                    ProgressView("Yenileniyor…")
                        .font(AppTypography.body(13))
                }

                if let message = model.errorMessage {
                    Text(message)
                        .font(AppTypography.body(13))
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private var unavailableContent: some View {
        VStack(spacing: 14) {
            if let error = model.errorMessage {
                ContentUnavailableView(
                    "Vakitler yüklenemedi",
                    systemImage: "wifi.exclamationmark",
                    description: Text(error)
                )
            } else {
                ContentUnavailableView(
                    "İlçe seçin",
                    systemImage: "mappin.and.ellipse",
                    description: Text("Vakitleri görmek için önce il ve ilçe seçin.")
                )
            }
            Button("Tekrar dene") {
                Task { await model.refresh() }
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, minHeight: 300)
    }
}
