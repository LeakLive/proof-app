import SwiftUI

struct SettingsView: View {
    @Environment(ThemeStore.self) var themes
    @Environment(PanelStore.self) var store
    var theme: PanelTheme { themes.theme }
    let accents = ["Blue", "Pink", "Green", "Orange", "Purple", "White"]

    var body: some View {
        @Bindable var store = store
        @Bindable var themes = themes
        ZStack {
            PanelBackground(theme: theme)
            ScrollView {
                VStack(alignment: .leading, spacing: theme.density.spacing) {
                    Text("Settings")
                        .font(.system(size: 24, weight: .semibold, design: .rounded))
                        .foregroundStyle(theme.text)
                    Text("Every style, many varieties. Changes apply live, everywhere.")
                        .font(.system(size: 13, design: .rounded))
                        .foregroundStyle(theme.secondary)

                    preview

                    section("Style family") {
                        ForEach(ThemeFamily.allCases) { family in
                            pickRow(title: family.rawValue, detail: family.blurb, selected: themes.family == family) {
                                themes.familyRaw = family.rawValue
                            }
                        }
                    }

                    section("Glass") {
                        chipRow(options: GlassStyle.allCases.map { $0.rawValue }, selected: themes.glassRaw) { themes.glassRaw = $0 }
                        Text("Solid, frosted, or tinted glass on every card.")
                            .font(.system(size: 12, design: .rounded))
                            .foregroundStyle(theme.secondary)
                    }

                    section("Tint") {
                        chipRow(options: TintChoice.allCases.map { $0.rawValue }, selected: themes.tintRaw) { themes.tintRaw = $0 }
                    }

                    section("Accent") {
                        chipRow(options: accents, selected: themes.accentName) { themes.accentName = $0 }
                    }

                    section("Size and shape") {
                        Text("Density")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(theme.text)
                        chipRow(options: Density.allCases.map { $0.rawValue }, selected: themes.densityRaw) { themes.densityRaw = $0 }
                        Text("Corners")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(theme.text)
                        chipRow(options: CornerStyle.allCases.map { $0.rawValue }, selected: themes.cornersRaw) { themes.cornersRaw = $0 }
                    }

                    section("Auto theme") {
                        Toggle("Light in the day, black at night", isOn: $themes.autoTheme)
                            .font(.system(size: 14, design: .rounded))
                            .foregroundStyle(theme.text)
                            .tint(theme.accent)
                            .onChange(of: themes.autoTheme) { _ in themes.applyAutoIfNeeded() }
                        Toggle("Subtle sounds", isOn: $themes.soundsOn)
                            .font(.system(size: 14, design: .rounded))
                            .foregroundStyle(theme.text)
                            .tint(theme.accent)
                    }

                    section("Reset look") {
                        Button("Back to Pure Black defaults") { themes.reset(); themes.tapSound() }
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(theme.accent)
                    }

                    section("Panel AI") {
                        HStack {
                            Text("Model")
                                .font(.system(size: 14, design: .rounded))
                                .foregroundStyle(theme.text)
                                .frame(width: 80, alignment: .leading)
                            TextField("qwen2.5:1.5b", text: $store.ollamaModel)
                                .font(.system(size: 14, design: .rounded))
                                .foregroundStyle(theme.text)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.never)
                        }
                        if !store.availableModels.isEmpty {
                            Text("Models on your PC")
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundStyle(theme.text)
                            chipRow(options: store.availableModels, selected: store.ollamaModel) { store.ollamaModel = $0 }
                        }
                        Text("Runs on Ollama on your mini PC at \(store.pcAddress):11434. Change the PC address in Devices.")
                            .font(.system(size: 12, design: .rounded))
                            .foregroundStyle(theme.secondary)
                    }
                }
                .padding(16)
            }
        }
    }

    var preview: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Preview: \(themes.family.rawValue)")
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(theme.text)
            HStack(spacing: 10) {
                miniCard("Mini PC", "Online")
                miniCard("PS4", "nexHEN")
                miniCard("Cruze", "Parked")
            }
        }
        .padding(theme.density.pad)
        .panelCard(theme)
    }

    func miniCard(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Circle().fill(Color.green).frame(width: 7, height: 7)
            Text(title)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(theme.text)
            Text(detail)
                .font(.system(size: 11, design: .rounded))
                .foregroundStyle(theme.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .panelCard(theme)
    }

    func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(theme.text)
            content()
        }
        .padding(theme.density.pad)
        .frame(maxWidth: .infinity, alignment: .leading)
        .panelCard(theme)
    }

    func pickRow(title: String, detail: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button { themes.tapSound(); action() } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(theme.text)
                    Text(detail)
                        .font(.system(size: 12, design: .rounded))
                        .foregroundStyle(theme.secondary)
                }
                Spacer()
                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(theme.accent)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    func chipRow(options: [String], selected: String, pick: @escaping (String) -> Void) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(options, id: \.self) { option in
                    Button(option) { pick(option) }
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(selected == option ? .white : theme.text)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 8)
                        .background(selected == option ? theme.accent : theme.card)
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(theme.line, lineWidth: 1))
                }
            }
        }
    }
}
