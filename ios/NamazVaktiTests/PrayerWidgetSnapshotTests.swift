import SwiftUI
import UIKit
import WidgetKit
import XCTest
@testable import NamazVakti

final class PrayerWidgetSnapshotTests: XCTestCase {
    @MainActor
    func testWidgetFamiliesRenderSimulatorScreenshots() throws {
        let now = try XCTUnwrap(PrayerClock.date(isoDate: "2026-11-29", time: "11:00"))
        let district = District(
            provinceID: "506",
            provinceName: "ANKARA",
            id: "9206",
            name: "ANKARA",
            latitude: 39.9199,
            longitude: 32.8543
        )
        let day = PrayerDay(
            date: "2026-11-29",
            imsak: "05:30",
            sunrise: "06:55",
            dhuhr: "12:10",
            asr: "15:00",
            maghrib: "17:35",
            isha: "18:55"
        )
        let snapshot = PrayerSnapshot(
            districtID: district.id,
            days: [day, PrayerDay(
                date: "2026-11-30",
                imsak: "05:31",
                sunrise: "06:56",
                dhuhr: "12:10",
                asr: "15:00",
                maghrib: "17:34",
                isha: "18:54"
            )],
            fetchedAt: now,
            source: .alAdhan,
            isOffline: false
        )
        let entry = try XCTUnwrap(
            PrayerWidgetTimelineBuilder.makeEntries(snapshot: snapshot, district: district, now: now).first
        )
        let configurations: [(String, WidgetFamily, CGSize)] = [
            ("Namaz Vakti · Ana ekran küçük", .systemSmall, CGSize(width: 155, height: 155)),
            ("Namaz Vakti · Ana ekran orta", .systemMedium, CGSize(width: 330, height: 155)),
            ("Namaz Vakti · Kilit ekranı", .accessoryRectangular, CGSize(width: 170, height: 60)),
        ]

        for (name, family, size) in configurations {
            let content = PrayerWidgetView(entry: entry, family: family)
                .environment(\.colorScheme, family == .accessoryRectangular ? .dark : .light)
            let controller = UIHostingController(rootView: content)
            let window = UIWindow(frame: CGRect(origin: .zero, size: size))
            window.rootViewController = controller
            window.makeKeyAndVisible()
            controller.view.frame = window.bounds
            controller.view.backgroundColor = .clear
            controller.view.setNeedsLayout()
            controller.view.layoutIfNeeded()

            let renderer = UIGraphicsImageRenderer(size: size)
            let image = renderer.image { context in
                _ = controller.view.drawHierarchy(in: controller.view.bounds, afterScreenUpdates: true)
            }
            window.isHidden = true
            let attachment = XCTAttachment(image: image)
            attachment.name = name
            attachment.lifetime = .keepAlways
            add(attachment)
            XCTAssertGreaterThan(try XCTUnwrap(image.pngData()).count, 1_000)
        }
    }
}
