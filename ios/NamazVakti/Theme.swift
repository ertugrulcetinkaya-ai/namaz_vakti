import SwiftUI

extension Color {
    static let emerald = Color(red: 15 / 255, green: 59 / 255, blue: 51 / 255)
    static let gold = Color(red: 226 / 255, green: 194 / 255, blue: 122 / 255)
}

enum AppTypography {
    static func title(_ size: CGFloat) -> Font {
        .custom("NotoSerif-SemiBold", size: size, relativeTo: .title)
    }

    static func body(_ size: CGFloat = 16) -> Font {
        .custom("Inter-Medium", size: size, relativeTo: .body)
    }

    static func emphasis(_ size: CGFloat = 16) -> Font {
        .custom("Inter-SemiBold", size: size, relativeTo: .body)
    }
}

struct EmeraldCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.emerald, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .foregroundStyle(Color.gold)
    }
}
