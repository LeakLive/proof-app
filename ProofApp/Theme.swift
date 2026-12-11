import SwiftUI
import Observation
import AudioToolbox

enum ThemeFamily: String, CaseIterable, Identifiable {
    case cleanLight = "Clean Light"
    case lightDense = "Light Dense"
    case lightWarm = "Light Warm"
    case pureBlack = "Pure Black"
    case blackTiles = "Black Tiles"
    case blackLines = "Black Lines"
    case frostedGlass = "Frosted Glass"
    case axisLayered = "Axis Layered"
    case axisBento = "Axis Bento"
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
        case .axisLayered: return "Layered glass, mesh depth, subtle color"
        case .axisBento: return "Bento tiles, subtle professional color"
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
    var spacing: CGFloat { self == .compact ? 8 : self == .regular ? 12 : 18 }
    var pad: CGFloat { self == .compact ? 10 : self == .regular ? 14 : 20 }
}

enum CornerStyle: String, CaseIterable, Identifiable {
    case sharp = "Sharp"
    case soft = "Soft"
    case round = "Round"
    var id: String { rawValue }
    var radius: CGFloat { self == .sharp ? 8 : self == .soft ? 18 : 28 }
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
        case .cleanLight, .lightDense, .axisBento: return Color(red: 0.96, green: 0.97, blue: 0.98)
        case .axisLayered: return Color(red: 0.94, green: 0.95, blue: 0.97)
        case .lightWarm: return Color(red: 0.99, green: 0.97, blue: 0.93)
        case .pureBlack, .blackTiles, .blackLines: return .black
        case .frostedGlass: return Color(red: 0.10, green: 0.11, blue: 0.13)
        }
    }
    var card: Color {
        switch family {
        case .cleanLight, .lightDense, .axisBento: return .white.opacity(0.78)
        case .axisLayered: return .white.opacity(0.55)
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

@Observable
final class ThemeStore {
    var familyRaw: String { didSet { save("themeFamily", familyRaw) } }
    var glassRaw: String { didSet { save("glassStyle", glassRaw) } }
    var tintRaw: String { didSet { save("tintChoice", tintRaw) } }
    var densityRaw: String { didSet { save("density", densityRaw) } }
    var cornersRaw: String { didSet { save("corners", cornersRaw) } }
    var accentName: String { didSet { save("accentName", accentName) } }
    var soundsOn: Bool { didSet { UserDefaults.standard.set(soundsOn, forKey: "soundsOn") } }
    var autoTheme: Bool { didSet { UserDefaults.standard.set(autoTheme, forKey: "autoTheme") } }

    init() {
        let d = UserDefaults.standard
        familyRaw = d.string(forKey: "themeFamily") ?? ThemeFamily.pureBlack.rawValue
        glassRaw = d.string(forKey: "glassStyle") ?? GlassStyle.frosted.rawValue
        tintRaw = d.string(forKey: "tintChoice") ?? TintChoice.none.rawValue
        densityRaw = d.string(forKey: "density") ?? Density.regular.rawValue
        cornersRaw = d.string(forKey: "corners") ?? CornerStyle.soft.rawValue
        accentName = d.string(forKey: "accentName") ?? "Blue"
        if !d.bool(forKey: "axisDesignV4") {
            d.set(true, forKey: "axisDesignV4")
            familyRaw = ThemeFamily.axisLayered.rawValue
            d.set(ThemeFamily.axisLayered.rawValue, forKey: "themeFamily")
        }
        soundsOn = d.object(forKey: "soundsOn") as? Bool ?? true
        autoTheme = d.bool(forKey: "autoTheme")
    }

    private func save(_ key: String, _ value: String) {
        UserDefaults.standard.set(value, forKey: key)
    }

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
    func reset() {
        familyRaw = ThemeFamily.pureBlack.rawValue
        glassRaw = GlassStyle.frosted.rawValue
        tintRaw = TintChoice.none.rawValue
        densityRaw = Density.regular.rawValue
        cornersRaw = CornerStyle.soft.rawValue
        accentName = "Blue"
    }
    func tapSound() {
        guard soundsOn else { return }
        AudioServicesPlaySystemSound(1104)
    }
}

struct PanelBackground: View {
    var theme: PanelTheme
    var body: some View {
        ZStack {
            theme.bg
            if theme.family == .frostedGlass || theme.family == .lightWarm || theme.family == .axisLayered || theme.family == .axisBento {
                if #available(iOS 18.0, *) {
                    MeshGradient(
                        width: 3, height: 3,
                        points: [
                            [0, 0], [0.5, 0], [1, 0],
                            [0, 0.5], [0.5, 0.5], [1, 0.5],
                            [0, 1], [0.5, 1], [1, 1],
                        ],
                        colors: [
                            theme.bg, theme.tint.color.opacity(0.35), theme.bg,
                            theme.accent.opacity(0.18), theme.bg, theme.tint.color.opacity(0.25),
                            theme.bg, theme.bg, theme.accent.opacity(0.12),
                        ]
                    )
                    .opacity(0.55)
                }
            }
        }
        .ignoresSafeArea()
    }
}

struct CardBackground: ViewModifier {
    var theme: PanelTheme
    func body(content: Content) -> some View {
        Group {
            if theme.family == .blackLines {
                content.background {
                    RoundedRectangle(cornerRadius: theme.radius)
                        .stroke(theme.line, lineWidth: 1)
                }
            } else if #available(iOS 26.0, *), theme.glass != .solid {
                content
                    .background(theme.card.opacity(0.35), in: RoundedRectangle(cornerRadius: theme.radius))
                    .glassEffect(
                        theme.glass == .tinted ? .regular.tint(theme.tint.color.opacity(0.35)) : .regular,
                        in: RoundedRectangle(cornerRadius: theme.radius)
                    )
            } else if theme.glass == .frosted || theme.glass == .tinted {
                content.background {
                    RoundedRectangle(cornerRadius: theme.radius)
                        .fill(.ultraThinMaterial)
                        .overlay(RoundedRectangle(cornerRadius: theme.radius)
                            .fill(theme.glass == .tinted ? theme.tint.color.opacity(0.22) : theme.card.opacity(0.55)))
                        .overlay(RoundedRectangle(cornerRadius: theme.radius).stroke(theme.line, lineWidth: 1))
                }
            } else {
                content.background {
                    RoundedRectangle(cornerRadius: theme.radius)
                        .fill(theme.card)
                        .overlay(RoundedRectangle(cornerRadius: theme.radius).stroke(theme.line, lineWidth: 1))
                }
            }
        }
        .animation(.spring(duration: 0.35), value: theme.family)
        .animation(.spring(duration: 0.35), value: theme.glass)
    }
}

extension View {
    func panelCard(_ theme: PanelTheme) -> some View { modifier(CardBackground(theme: theme)) }
}

// One header pattern for every screen. Same kind of element, same style, everywhere.
struct ScreenHeader: View {
    let title: String
    let subtitle: String
    let theme: PanelTheme
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("AXIS")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .tracking(3)
                .foregroundStyle(theme.secondary)
            Text(title)
                .font(.system(size: 28, weight: .semibold, design: .rounded))
                .tracking(-0.5)
                .foregroundStyle(theme.text)
            Text(subtitle)
                .font(.system(size: 13, design: .rounded))
                .foregroundStyle(theme.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// The axis: Axis's one deliberate distinctive choice, a hairline timeline with nodes.
struct AxisLine: View {
    let theme: PanelTheme
    var body: some View {
        Rectangle()
            .fill(theme.line)
            .frame(width: 1)
    }
}
