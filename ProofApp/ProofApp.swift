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
            .animation(.spring(duration: 0.35), value: tab)

            dock
                .padding(.horizontal, 18)
                .padding(.bottom, 14)
        }
        .onAppear {
            themes.applyAutoIfNeeded()
            store.checkAll()
            // Simulator screenshots launch with -axisTab N to open a tab directly.
            let launchTab = UserDefaults.standard.integer(forKey: "axisTab")
            if (0...4).contains(launchTab) { tab = launchTab }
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
                    withAnimation(.spring(duration: 0.4, bounce: 0.18)) { tab = index }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: item.1)
                            .font(.system(size: 18, weight: .medium))
                        Text(item.0)
                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(tab == index ? themes.theme.accent : themes.theme.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background {
                        if tab == index {
                            Capsule()
                                .fill(themes.theme.accent.opacity(0.14))
                                .matchedGeometryEffect(id: "dockPill", in: dockPill)
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.0)
                .accessibilityAddTraits(tab == index ? .isSelected : [])
            }
        }
        .padding(6)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(themes.theme.line, lineWidth: 1))
        .shadow(color: .black.opacity(0.14), radius: 18, y: 8)
    }
}
