import SwiftUI

@main
struct ProofApp: App {
    @State private var themes = ThemeStore()
    @State private var store = PanelStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(themes)
                .environment(store)
                .preferredColorScheme(themes.family.isDark ? .dark : .light)
        }
    }
}

// Axis shell: no standard tab bar. A floating glass dock, edited from the
// LiquidGlassKit pattern, with a spring selected pill that slides between tabs.
// Builder audit route (permanent): -axisTab 0-4 tabs, 5 model sheet,
// 6 next-move sheet, 7 AI thinking/code state, 8 devices scrolled to
// Lights/Radar, 9 settings lower sections. Audit states seed local sample
// content only in simulator capture, never fake live status in normal use.
enum AxisAudit {
    static var state: Int { UserDefaults.standard.integer(forKey: "axisTab") }
    static var tab: Int { [0,1,2,3,4,2,0,2,1,4][min(max(state,0),9)] }
}

struct RootView: View {
    @Environment(ThemeStore.self) var themes
    @Environment(PanelStore.self) var store
    @State private var tab = 0
    @Namespace private var dockPill

    let tabs: [(String, String)] = [
        ("Home", "house.fill"),
        ("Devices", "square.grid.2x2.fill"),
        ("AI", "sparkles"),
        ("Life", "heart.fill"),
        ("Settings", "gearshape.fill"),
    ]

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch tab {
                case 0: HomeView()
                case 1: DevicesView()
                case 2: AIView()
                case 3: LifeView()
                default: SettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(AxisTokens.spring, value: tab)

            dock
                .padding(.horizontal, 28)
                .padding(.bottom, 14)
        }
        .onAppear {
            themes.applyAutoIfNeeded()
            store.checkAll()
            // Simulator screenshots launch with -axisTab N to open a tab directly.
            tab = AxisAudit.tab
        }
        .onOpenURL { url in
            // axis://tab/2 opens a tab directly. Lets the simulator screenshot every screen.
            if url.host == "tab", let n = Int(url.lastPathComponent), (0...4).contains(n) {
                tab = n
            }
        }
    }

    var dock: some View {
        HStack(spacing: 4) {
            ForEach(Array(tabs.enumerated()), id: \.offset) { index, item in
                Button {
                    themes.tapSound()
                    Haptics.select()
                    withAnimation(AxisTokens.spring) { tab = index }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: item.1)
                            .font(.system(size: 17, weight: .medium))
                            .scaleEffect(tab == index ? 1.1 : 1)
                        Circle()
                            .fill(tab == index ? AxisTokens.blue : Color.clear)
                            .frame(width: 5, height: 5)
                    }
                    .foregroundStyle(tab == index ? AxisTokens.blue : themes.theme.secondary.opacity(0.75))
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .padding(.vertical, 8)
                    .background {
                        if tab == index {
                            Capsule()
                                .fill(themes.theme.subtle.opacity(themes.theme.family.isDark ? 0.9 : 1))
                                .matchedGeometryEffect(id: "dockPill", in: dockPill)
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.0)
                .accessibilityAddTraits(tab == index ? .isSelected : [])
            }
        }
        .padding(5)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(themes.theme.line, lineWidth: 1))
        .shadow(color: AxisTokens.charcoal.opacity(0.10), radius: 14, y: 6)
    }
}
