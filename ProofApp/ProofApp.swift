import SwiftUI

@main
struct ProofApp: App {
    @StateObject private var themes = ThemeStore()
    @StateObject private var store = PanelStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(themes)
                .environmentObject(store)
                .preferredColorScheme(themes.family.isDark ? .dark : .light)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var themes: ThemeStore
    @EnvironmentObject var store: PanelStore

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
