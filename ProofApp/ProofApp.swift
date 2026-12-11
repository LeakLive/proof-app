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

struct RootView: View {
    @Environment(ThemeStore.self) var themes
    @Environment(PanelStore.self) var store

    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("Home", systemImage: "house.fill") }
            DevicesView()
                .tabItem { Label("Devices", systemImage: "square.grid.2x2.fill") }
            AIView()
                .tabItem { Label("AI", systemImage: "sparkles") }
            LifeView()
                .tabItem { Label("Life", systemImage: "heart.fill") }
            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
        }
        .tint(themes.theme.accent)
        .onAppear {
            themes.applyAutoIfNeeded()
            store.checkAll()
        }
    }
}
