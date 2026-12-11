import SwiftUI

enum ThemeFamily: String, CaseIterable, Identifiable {
    case cleanLight = "Clean Light"
    case lightDense = "Light Dense"
    case lightWarm = "Light Warm"
    case pureBlack = "Pure Black"
    case blackTiles = "Black Tiles"
    case blackLines = "Black Lines"
    case frostedGlass = "Frosted Glass"
    var id: String { rawValue }
    var isDark: Bool {
        switch self {
        case .pureBlack, .blackTiles, .blackLines, .frostedGlass: return true
        default: return false
        }
    }
    var blurb: String {
        switch self {
        case .cleanLight: return "Soft glass cards, calm and clean"
        case .lightDense: return "Smaller, tighter, more on screen"
        case .lightWarm: return "Cream, pills, cozy and smooth"
        case .pureBlack: return "Pure black, solid cards, no glow"
        case .blackTiles: return "Pure black icon tiles"
        case .blackLines: return "Pure black, thin lines, lots of space"
        case .frostedGlass: return "Frosted tinted glass, warm and soft"
        }
    }
}

enum GlassStyle: String, CaseIterable, Identifiable {
    case solid = "Solid"
    case frosted = "Frosted"
    case tinted = "Tinted"
    var id: String { rawValue }
}

enum TintChoice: String, CaseIterable, Identifiable {
    case none = "None"
    case warm = "Warm"
    case cool = "Cool"
    case pink = "Pink"
    case green = "Green"
    var id: String { rawValue }
    var color: Color {
        switch self {
        case .none: return .clear
        case .warm: return Color(red: 1.0, green: 0.72, blue: 0.45)
        case .cool: return Color(red: 0.45, green: 0.65, blue: 1.0)
        case .pink: return Color(red: 1.0, green: 0.45, blue: 0.62)
        case .green: return Color(red: 0.45, green: 0.9, blue: 0.62)
        }
    }
}

enum Density: String, CaseIterable, Identifiable {
    case compact = "Compact"
    case regular = "Regular"
    case roomy = "Roomy"
    var id: String { rawValue }
    var spacing: CGFloat {
        switch self {
        case .compact: return 8
        case .regular: return 12
        case .roomy: return 18
        }
    }
    var pad: CGFloat {
        switch self {
        case .compact: return 10
        case .regular: return 14
        case .roomy: return 20
        }
    }
}

enum CornerStyle: String, CaseIterable, Identifiable {
    case sharp = "Sharp"
    case soft = "Soft"
    case round = "Round"
    var id: String { rawValue }
    var radius: CGFloat {
        switch self {
        case .sharp: return 8
        case .soft: return 18
        case .round: return 28
        }
    }
}

struct PanelTheme {
    var family: ThemeFamily
    var glass: GlassStyle
    var tint: TintChoice
    var density: Density
    var corners: CornerStyle
    var accent: Color

    var bg: Color {
        switch family {
        case .cleanLight, .lightDense: return Color(red: 0.96, green: 0.97, blue: 0.98)
        case .lightWarm: return Color(red: 0.99, green: 0.97, blue: 0.93)
        case .pureBlack, .blackTiles, .blackLines: return .black
        case .frostedGlass: return Color(red: 0.10, green: 0.11, blue: 0.13)
        }
    }
    var card: Color {
        switch family {
        case .cleanLight, .lightDense: return .white.opacity(0.72)
        case .lightWarm: return .white.opacity(0.82)
        case .pureBlack, .blackTiles: return Color(red: 0.09, green: 0.09, blue: 0.10)
        case .blackLines: return .clear
        case .frostedGlass: return .white.opacity(0.14)
        }
    }
    var text: Color { family.isDark ? .white : Color(red: 0.08, green: 0.09, blue: 0.11) }
    var secondary: Color { family.isDark ? .white.opacity(0.62) : .black.opacity(0.55) }
    var line: Color { family.isDark ? .white.opacity(0.14) : .black.opacity(0.08) }
    var radius: CGFloat { corners.radius }
}

final class ThemeStore: ObservableObject {
    @AppStorage("themeFamily") var familyRaw = ThemeFamily.pureBlack.rawValue
    @AppStorage("glassStyle") var glassRaw = GlassStyle.frosted.rawValue
    @AppStorage("tintChoice") var tintRaw = TintChoice.none.rawValue
    @AppStorage("density") var densityRaw = Density.regular.rawValue
    @AppStorage("corners") var cornersRaw = CornerStyle.soft.rawValue
    @AppStorage("accentName") var accentName = "Blue"
    @AppStorage("soundsOn") var soundsOn = true
    @AppStorage("autoTheme") var autoTheme = false

    var family: ThemeFamily { ThemeFamily(rawValue: familyRaw) ?? .pureBlack }
    var accent: Color {
        switch accentName {
        case "Pink": return Color(red: 1.0, green: 0.22, blue: 0.37)
        case "Green": return Color(red: 0.20, green: 0.78, blue: 0.35)
        case "Orange": return Color(red: 1.0, green: 0.58, blue: 0.0)
        case "Purple": return Color(red: 0.69, green: 0.32, blue: 0.87)
        case "White": return family.isDark ? .white : .black
        default: return Color(red: 0.0, green: 0.48, blue: 1.0)
        }
    }
    var theme: PanelTheme {
        PanelTheme(
            family: family,
            glass: GlassStyle(rawValue: glassRaw) ?? .frosted,
            tint: TintChoice(rawValue: tintRaw) ?? .none,
            density: Density(rawValue: densityRaw) ?? .regular,
            corners: CornerStyle(rawValue: cornersRaw) ?? .soft,
            accent: accent
        )
    }
    func applyAutoIfNeeded() {
        guard autoTheme else { return }
        let hour = Calendar.current.component(.hour, from: Date())
        let wantDark = hour >= 20 || hour < 8
        if wantDark && !family.isDark { familyRaw = ThemeFamily.pureBlack.rawValue }
        if !wantDark && family.isDark { familyRaw = ThemeFamily.cleanLight.rawValue }
    }
}

struct CardBackground: ViewModifier {
    var theme: PanelTheme
    func body(content: Content) -> some View {
        content
            .background {
                if theme.family == .blackLines {
                    RoundedRectangle(cornerRadius: theme.radius)
                        .stroke(theme.line, lineWidth: 1)
                } else if theme.glass == .frosted {
                    RoundedRectangle(cornerRadius: theme.radius)
                        .fill(.ultraThinMaterial)
                        .overlay(RoundedRectangle(cornerRadius: theme.radius).fill(theme.card.opacity(0.55)))
                        .overlay(RoundedRectangle(cornerRadius: theme.radius).stroke(theme.line, lineWidth: 1))
                } else if theme.glass == .tinted {
                    RoundedRectangle(cornerRadius: theme.radius)
                        .fill(.ultraThinMaterial)
                        .overlay(RoundedRectangle(cornerRadius: theme.radius).fill(theme.tint.color.opacity(0.22)))
                        .overlay(RoundedRectangle(cornerRadius: theme.radius).stroke(theme.line, lineWidth: 1))
                } else {
                    RoundedRectangle(cornerRadius: theme.radius)
                        .fill(theme.card)
                        .overlay(RoundedRectangle(cornerRadius: theme.radius).stroke(theme.line, lineWidth: 1))
                }
            }
    }
}

extension View {
    func panelCard(_ theme: PanelTheme) -> some View { modifier(CardBackground(theme: theme)) }
}
