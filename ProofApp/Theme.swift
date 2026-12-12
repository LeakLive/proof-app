import SwiftUI
import Observation
import AudioToolbox
import LiquidGlassKit

// Axis design tokens: the single source of truth for color, radius, spacing,
// type, and motion. Warm parchment and charcoal surfaces, one terracotta accent,
// editorial serif for assistant/editorial text, sans for UI, mono for code/status.
enum AxisTokens {
    // Color
    static let parchment = Color(red: 249/255, green: 248/255, blue: 246/255) // #F9F8F6
    static let surface = Color(red: 1, green: 1, blue: 1) // #FFFFFF
    static let subtle = Color(red: 241/255, green: 239/255, blue: 234/255) // #F1EFEA
    static let charcoal = Color(red: 18/255, green: 18/255, blue: 19/255) // #121213
    static let code = Color(red: 20/255, green: 20/255, blue: 19/255) // #141413
    static let elevated = Color(red: 28/255, green: 28/255, blue: 30/255) // #1C1C1E
    static let terracotta = Color(red: 217/255, green: 119/255, blue: 87/255) // #D97757
    static let deepRed = Color(red: 160/255, green: 2/255, blue: 0) // LED strip red
    static let hairlineLight = charcoal.opacity(0.08)
    static let hairlineDark = parchment.opacity(0.12)

    // Radius
    static let composerRadius: CGFloat = 26
    static let bubbleRadius: CGFloat = 20
    static let cardRadius: CGFloat = 16
    static let controlRadius: CGFloat = 12

    // Spacing, 4pt grid
    static let space4: CGFloat = 4
    static let space8: CGFloat = 8
    static let space12: CGFloat = 12
    static let space16: CGFloat = 16
    static let space20: CGFloat = 20
    static let space24: CGFloat = 24
    static let space32: CGFloat = 32

    // Type
    static let assistantFont = Font.system(size: 17, design: .serif)
    static let codeFont = Font.system(size: 13, design: .monospaced)
    static func uiFont(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight)
    }
    static func serifFont(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }
    static func monoFont(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    // Motion
    static var spring: Animation { .spring(response: 0.35, dampingFraction: 0.86) }
}

// Press feedback used by primary controls: a small settle, never a jump.
struct AxisPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(AxisTokens.spring, value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == AxisPressStyle {
    static var axisPress: AxisPressStyle { AxisPressStyle() }
}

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
    var spacing: CGFloat { self == .compact ? AxisTokens.space8 : self == .regular ? AxisTokens.space12 : AxisTokens.space20 }
    var pad: CGFloat { self == .compact ? AxisTokens.space12 : self == .regular ? AxisTokens.space16 : AxisTokens.space20 }
}

enum CornerStyle: String, CaseIterable, Identifiable {
    case sharp = "Sharp"
    case soft = "Soft"
    case round = "Round"
    var id: String { rawValue }
    var radius: CGFloat { self == .sharp ? 8 : self == .soft ? AxisTokens.cardRadius : 28 }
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
        case .cleanLight, .lightDense, .axisLayered, .axisBento: return AxisTokens.parchment
        case .lightWarm: return AxisTokens.subtle
        case .pureBlack, .blackTiles, .blackLines: return AxisTokens.charcoal
        case .frostedGlass: return AxisTokens.code
        }
    }
    var card: Color {
        switch family {
        case .cleanLight, .lightDense, .lightWarm, .axisLayered: return AxisTokens.surface
        case .axisBento: return AxisTokens.subtle
        case .pureBlack, .blackTiles: return AxisTokens.elevated
        case .blackLines: return .clear
        case .frostedGlass: return AxisTokens.elevated.opacity(0.72)
        }
    }
    var subtle: Color { family.isDark ? AxisTokens.elevated : AxisTokens.subtle }
    var codeBg: Color { AxisTokens.code }
    var text: Color { family.isDark ? AxisTokens.parchment : AxisTokens.charcoal }
    var secondary: Color {
        family.isDark ? AxisTokens.parchment.opacity(0.62) : AxisTokens.charcoal.opacity(0.55)
    }
    var line: Color { family.isDark ? AxisTokens.hairlineDark : AxisTokens.hairlineLight }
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
        glassRaw = d.string(forKey: "glassStyle") ?? GlassStyle.solid.rawValue
        tintRaw = d.string(forKey: "tintChoice") ?? TintChoice.none.rawValue
        densityRaw = d.string(forKey: "density") ?? Density.regular.rawValue
        cornersRaw = d.string(forKey: "corners") ?? CornerStyle.soft.rawValue
        accentName = d.string(forKey: "accentName") ?? "Terracotta"
        if !d.bool(forKey: "axisDesignV4") {
            d.set(true, forKey: "axisDesignV4")
            familyRaw = ThemeFamily.axisLayered.rawValue
            d.set(ThemeFamily.axisLayered.rawValue, forKey: "themeFamily")
        }
        if !d.bool(forKey: "axisPremiumV2") {
            // Premium day/night: parchment editorial by day, black glass at
            // night, frosted chrome, deep red primary/live, terracotta editorial.
            d.set(true, forKey: "axisPremiumV2")
            d.set(true, forKey: "autoTheme")
            glassRaw = GlassStyle.frosted.rawValue
            d.set(GlassStyle.frosted.rawValue, forKey: "glassStyle")
            accentName = "Deep Red"
            d.set("Deep Red", forKey: "accentName")
        }
        if !d.bool(forKey: "axisClaudeV1") {
            // One-time design migration: terracotta accent, solid surface cards.
            // Family and every other choice the user made stay untouched.
            d.set(true, forKey: "axisClaudeV1")
            accentName = "Terracotta"
            d.set("Terracotta", forKey: "accentName")
            glassRaw = GlassStyle.solid.rawValue
            d.set(GlassStyle.solid.rawValue, forKey: "glassStyle")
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
        case "Terracotta": return AxisTokens.terracotta
        case "Deep Red": return AxisTokens.deepRed
        case "Pink": return Color(red: 1.0, green: 0.22, blue: 0.37)
        case "Green": return Color(red: 0.20, green: 0.78, blue: 0.35)
        case "Orange": return Color(red: 1.0, green: 0.58, blue: 0.0)
        case "Purple": return Color(red: 0.69, green: 0.32, blue: 0.87)
        case "White": return family.isDark ? .white : .black
        default: return AxisTokens.terracotta
        }
    }
    var theme: PanelTheme {
        PanelTheme(
            family: family,
            glass: GlassStyle(rawValue: glassRaw) ?? .solid,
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
        if !wantDark && family.isDark { familyRaw = ThemeFamily.axisLayered.rawValue }
    }
    func reset() {
        familyRaw = ThemeFamily.axisLayered.rawValue
        glassRaw = GlassStyle.solid.rawValue
        tintRaw = TintChoice.none.rawValue
        densityRaw = Density.regular.rawValue
        cornersRaw = CornerStyle.soft.rawValue
        accentName = "Terracotta"
    }
    func tapSound() {
        guard soundsOn else { return }
        AudioServicesPlaySystemSound(1104)
    }
}

struct PanelBackground: View {
    var theme: PanelTheme
    var body: some View {
        theme.bg.ignoresSafeArea() // flat canvas, no glow gradient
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
            } else if theme.glass == .frosted || theme.glass == .tinted {
                // LiquidGlassKit (MIT, installed as a package), edited to Axis tokens:
                // our tint, our radius, native glass on iOS 26, their material fallback below.
                content.glassSurface(
                    theme.glass == .tinted ? .tinted(theme.tint.color) : .frosted,
                    in: .roundedRectangle(cornerRadius: theme.radius)
                )
            } else {
                content.background {
                    RoundedRectangle(cornerRadius: theme.radius)
                        .fill(theme.card)
                        .overlay(RoundedRectangle(cornerRadius: theme.radius).stroke(theme.line, lineWidth: 1))
                        .shadow(color: .clear, radius: 0) // hairlines, not shadows
                }
            }
        }
        .animation(AxisTokens.spring, value: theme.family)
        .animation(AxisTokens.spring, value: theme.glass)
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
        VStack(alignment: .leading, spacing: AxisTokens.space4) {
            Rectangle().fill(theme.accent).frame(width: 24, height: 2)
            Text("AXIS")
                .font(AxisTokens.monoFont(11, weight: .semibold))
                .tracking(3)
                .foregroundStyle(theme.secondary)
            Text(title)
                .font(AxisTokens.serifFont(34, weight: .semibold))
                .tracking(-0.5)
                .foregroundStyle(theme.text)
            Text(subtitle)
                .font(AxisTokens.uiFont(13))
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

// Native iPhone feel: real haptics, the way Apple apps respond to touch.
import UIKit
enum Haptics {
    static func tap() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func select() { UISelectionFeedbackGenerator().selectionChanged() }
}
