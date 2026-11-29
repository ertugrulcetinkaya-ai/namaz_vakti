import SwiftUI
import WidgetKit

private enum PrayerWidgetStyle {
    static let emerald = Color(red: 15.0 / 255, green: 59.0 / 255, blue: 51.0 / 255)
    static let gold = Color(red: 226.0 / 255, green: 194.0 / 255, blue: 122.0 / 255)

    static func title(_ size: CGFloat) -> Font {
        .custom("NotoSerif-SemiBold", size: size, relativeTo: .headline)
    }

    static func body(_ size: CGFloat) -> Font {
        .custom("Inter-Medium", size: size, relativeTo: .body)
    }

    static func emphasis(_ size: CGFloat) -> Font {
        .custom("Inter-SemiBold", size: size, relativeTo: .body)
    }
}

public struct PrayerWidgetView: View {
    @Environment(\.widgetFamily) private var environmentFamily
    private let entry: PrayerWidgetScheduleEntry
    private let familyOverride: WidgetFamily?

    public init(entry: PrayerWidgetScheduleEntry, family: WidgetFamily? = nil) {
        self.entry = entry
        familyOverride = family
    }

    public var body: some View {
        ZStack {
            if displayedFamily != .accessoryRectangular {
                PrayerWidgetStyle.emerald.ignoresSafeArea()
            }
            Group {
                switch displayedFamily {
                case .systemSmall:
                    small
                case .systemMedium:
                    medium
                case .accessoryRectangular:
                    accessoryRectangular
                default:
                    small
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(for: .widget) {
            if displayedFamily == .accessoryRectangular {
                AccessoryWidgetBackground()
            } else {
                PrayerWidgetStyle.emerald
            }
        }
    }

    private var displayedFamily: WidgetFamily {
        familyOverride ?? environmentFamily
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(entry.districtName)
                .font(PrayerWidgetStyle.body(11))
                .foregroundStyle(.white.opacity(0.78))
                .lineLimit(1)
            Spacer(minLength: 2)
            if let prayer = entry.nextPrayer,
               let prayerDate = entry.nextPrayerDate {
                Text(prayer.displayName)
                    .font(PrayerWidgetStyle.title(22))
                    .foregroundStyle(PrayerWidgetStyle.gold)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(prayerDate, style: .timer)
                    .font(PrayerWidgetStyle.emphasis(20).monospacedDigit())
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                Text("\(prayer.displayName) vaktine kalan")
                    .font(PrayerWidgetStyle.body(11))
                    .foregroundStyle(.white.opacity(0.72))
            } else {
                Text("Vakit bulunamadı")
                    .font(PrayerWidgetStyle.title(17))
                    .foregroundStyle(PrayerWidgetStyle.gold)
                    .lineLimit(2)
                Text("Vakitleri görmek için uygulamayı açın.")
                    .font(PrayerWidgetStyle.body(11))
                    .foregroundStyle(.white.opacity(0.75))
                    .lineLimit(3)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
    }

    private var medium: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 6) {
                Image(systemName: "moon.stars.fill")
                    .foregroundStyle(PrayerWidgetStyle.gold)
                Text(entry.districtName)
                    .font(PrayerWidgetStyle.title(14))
                    .foregroundStyle(.white)
                    .lineLimit(1)
            }
            if let day = entry.day {
                HStack(alignment: .top, spacing: 7) {
                    ForEach(0..<3, id: \.self) { column in
                        VStack(spacing: 7) {
                            ForEach([column, column + 3], id: \.self) { index in
                                let prayer = PrayerTimeID.allCases[index]
                                prayerCell(prayer, time: day.time(for: prayer))
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            } else {
                Spacer(minLength: 0)
                Text("Vakitleri görmek için uygulamayı açın.")
                    .font(PrayerWidgetStyle.body(13))
                    .foregroundStyle(.white.opacity(0.78))
                Spacer(minLength: 0)
            }
        }
        .padding(12)
    }

    private func prayerCell(_ prayer: PrayerTimeID, time: String) -> some View {
        let isNext = entry.nextPrayer == prayer
        return VStack(alignment: .leading, spacing: 3) {
            Text(prayer.displayName)
                .font(PrayerWidgetStyle.body(10))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(time)
                .font(PrayerWidgetStyle.emphasis(14).monospacedDigit())
                .lineLimit(1)
        }
        .foregroundStyle(isNext ? PrayerWidgetStyle.emerald : .white)
        .frame(maxWidth: .infinity, minHeight: 34, alignment: .leading)
        .padding(.horizontal, 7)
        .background(
            isNext ? PrayerWidgetStyle.gold : Color.white.opacity(0.10),
            in: RoundedRectangle(cornerRadius: 9, style: .continuous)
        )
    }

    private var accessoryRectangular: some View {
        HStack(spacing: 8) {
            Image(systemName: "moon.stars.fill")
                .foregroundStyle(PrayerWidgetStyle.gold)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.nextPrayer.map { "\($0.displayName) · \(entry.districtName)" } ?? entry.districtName)
                    .font(PrayerWidgetStyle.emphasis(12))
                    .lineLimit(1)
                if let date = entry.nextPrayerDate {
                    Text(date, style: .timer)
                        .font(PrayerWidgetStyle.body(12).monospacedDigit())
                } else {
                    Text("Vakitleri görmek için uygulamayı açın")
                        .font(PrayerWidgetStyle.body(10))
                        .lineLimit(1)
                }
            }
        }
        .foregroundStyle(.primary)
    }
}
