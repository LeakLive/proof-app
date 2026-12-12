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
// Lights/Radar, 9 settings lower sections, 10 devices Control section.
// Audit states seed local sample
// content only in simulator capture, never fake live status in normal use.
enum AxisAudit {
    static var state: Int { UserDefaults.standard.integer(forKey: "axisTab") }
    static var tab: Int { [0,1,2,3,4,2,0,2,1,4,1][min(max(state,0),10)] }
}

struct RootView: View {
    @Environment(ThemeStore.self) var themes
    @Environment(PanelStore.self) var store
    @State private var tab = 0
    @State private var devicesAnchor = ""

    let tabs: [(String, String)] = [
        ("Home", "house"),
        ("Devices", "square.grid.2x2"),
        ("AI", "sparkles"),
        ("Life", "heart"),
        ("Settings", "gearshape"),
    ]

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch tab {
                case 0: HomeView(tab: $tab, devicesAnchor: $devicesAnchor)
                case 1: DevicesView(anchor: $devicesAnchor)
                case 2: AIView()
                case 3: LifeView()
                default: SettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(AxisTokens.spring, value: tab)

            VStack {
                LinearGradient(colors: [themes.theme.bg, themes.theme.bg.opacity(0)],
                               startPoint: .top, endPoint: .bottom)
                    .frame(height: 58)
                    .allowsHitTesting(false)
                Spacer()
            }
            .ignoresSafeArea(edges: .top)

            dock
                .padding(.horizontal, 32)
                .padding(.bottom, 12)
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(20))
                store.checkAll()
            }
        }
        .onChange(of: tab) { _, _ in store.checkAll() }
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
        HStack(spacing: 0) {
            ForEach(Array(tabs.enumerated()), id: \.offset) { index, item in
                Button {
                    themes.tapSound()
                    Haptics.select()
                    withAnimation(AxisTokens.spring) { tab = index }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: item.1)
                            .font(.system(size: 19, weight: .medium))
                        Circle()
                            .fill(tab == index ? AxisTokens.blue : Color.clear)
                            .frame(width: 5, height: 5)
                    }
                    .foregroundStyle(tab == index ? AxisTokens.blue : themes.theme.secondary)
                    .frame(maxWidth: .infinity, minHeight: 40)
                    .background(tab == index ? AxisTokens.blue.opacity(0.10) : Color.clear,
                                in: Capsule())
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.0)
                .accessibilityAddTraits(tab == index ? .isSelected : [])
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(themes.theme.family.isDark ? AxisTokens.elevated : AxisTokens.surface, in: Capsule())
        .overlay(Capsule().stroke(themes.theme.line, lineWidth: 1))
        .shadow(color: AxisTokens.charcoal.opacity(0.08), radius: 12, y: 4)
    }
}
