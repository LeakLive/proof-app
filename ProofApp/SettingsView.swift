import SwiftUI

struct SettingsView: View {
    @Environment(ThemeStore.self) var themes
    @Environment(PanelStore.self) var store
    var theme: PanelTheme { themes.theme }
    let accents = ["Terracotta", "Deep Red", "Blue", "Pink", "Green", "Orange", "Purple", "White"]

    var body: some View {
        @Bindable var store = store
        @Bindable var themes = themes
        ZStack {
            PanelBackground(theme: theme)
            ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: theme.density.spacing) {
                    ScreenHeader(title: "Settings",
                                 subtitle: "Every style, many varieties. Changes apply live, everywhere.",
                                 theme: theme)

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
                            .font(AxisTokens.uiFont(12))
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
                            .font(AxisTokens.uiFont(13, weight: .semibold))
                            .foregroundStyle(theme.text)
                        chipRow(options: Density.allCases.map { $0.rawValue }, selected: themes.densityRaw) { themes.densityRaw = $0 }
                        Text("Corners")
                            .font(AxisTokens.uiFont(13, weight: .semibold))
                            .foregroundStyle(theme.text)
                        chipRow(options: CornerStyle.allCases.map { $0.rawValue }, selected: themes.cornersRaw) { themes.cornersRaw = $0 }
                    }

                    section("Auto theme") {
                        Toggle("Light in the day, black at night", isOn: $themes.autoTheme)
                            .font(AxisTokens.uiFont(14))
                            .foregroundStyle(theme.text)
                            .tint(theme.accent)
                            .onChange(of: themes.autoTheme) { _ in themes.applyAutoIfNeeded() }
                        Toggle("Subtle sounds", isOn: $themes.soundsOn)
                            .font(AxisTokens.uiFont(14))
                            .foregroundStyle(theme.text)
                            .tint(theme.accent)
                    }

                    section("Reset look") {
                        Button("Back to Axis defaults") { themes.reset(); themes.tapSound() }
                            .font(AxisTokens.uiFont(14, weight: .semibold))
                            .foregroundStyle(theme.accent)
                    }

                    section("Panel AI") {
                        HStack {
                            Text("Model")
                                .font(AxisTokens.uiFont(14))
                                .foregroundStyle(theme.text)
                                .frame(width: 80, alignment: .leading)
                            TextField("qwen2.5:1.5b", text: $store.ollamaModel)
                                .font(AxisTokens.codeFont)
                                .foregroundStyle(theme.text)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.never)
                        }
                        if !store.availableModels.isEmpty {
                            Text("Models on your PC")
                                .font(AxisTokens.uiFont(13, weight: .semibold))
                                .foregroundStyle(theme.text)
                            chipRow(options: store.availableModels, selected: store.ollamaModel) { store.ollamaModel = $0 }
                        }
                        Text("Runs on Ollama on your mini PC at \(store.pcAddress):11434. Change the PC address in Devices.")
                            .font(AxisTokens.uiFont(12))
                            .foregroundStyle(theme.secondary)
                    }
                }
                .padding(16)
                Color.clear.frame(height: 1).id("settingsEnd")
                .padding(.bottom, 140)
            }
            .onAppear { if AxisAudit.state == 9 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { proxy.scrollTo("settingsEnd", anchor: .bottom) } } }
            }
        }
    }

    var preview: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Preview: \(themes.family.rawValue)")
                .font(AxisTokens.uiFont(13, weight: .semibold))
                .foregroundStyle(theme.text)
            HStack(spacing: 10) {
                miniCard("Mini PC", store.state(for: store.devices[0]).label)
                miniCard("PS4", "nexHEN")
                miniCard("Cruze", "Parked")
            }
        }
        .padding(theme.density.pad)
        .panelCard(theme)
    }

    func miniCard(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Circle().fill(AxisTokens.terracotta).frame(width: 7, height: 7)
            Text(title)
                .font(AxisTokens.uiFont(13, weight: .semibold))
                .foregroundStyle(theme.text)
            Text(detail)
                .font(AxisTokens.uiFont(11))
                .foregroundStyle(theme.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .panelCard(theme)
    }

    func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(AxisTokens.serifFont(18, weight: .semibold))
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
                        .font(AxisTokens.uiFont(15, weight: .semibold))
                        .foregroundStyle(theme.text)
                    Text(detail)
                        .font(AxisTokens.uiFont(12))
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
                        .font(AxisTokens.uiFont(13, weight: .semibold))
                        .foregroundStyle(selected == option ? .white : theme.text)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 8)
                        .background(selected == option ? theme.accent : theme.subtle)
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(theme.line, lineWidth: 1))
                }
            }
        }
    }
}
