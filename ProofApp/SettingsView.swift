import SwiftUI

// Settings, Clean Ice mockup layout: AXIS header, one grouped white
// card of rows with chevrons, About card. Rows expand to real controls.
struct SettingsView: View {
    @Environment(ThemeStore.self) var themes
    @Environment(PanelStore.self) var store
    var theme: PanelTheme { themes.theme }
    let accents = ["Blue", "Indigo", "Green", "Orange", "Pink", "Purple", "White"]
    @State private var openSection = ""

    var body: some View {
        ZStack {
            PanelBackground(theme: theme)
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        ScreenHeader(title: "Settings",
                                     subtitle: "Make Axis yours.",
                                     theme: theme)
                        previewCard
                        groupedCard
                        aboutCard
                        Color.clear.frame(height: 84).id("settingsEnd")
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 14)
                }
                .onAppear {
                    if AxisAudit.state == 9 {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                            proxy.scrollTo("settingsEnd", anchor: .bottom)
                        }
                    }
                }
            }
        }
    }

    var previewCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Circle().fill(store.hubOnline == true ? AxisTokens.liveGreen : theme.secondary)
                    .frame(width: 9, height: 9)
                Text(store.hubOnline == true ? "Hub online" : "Hub not checked")
                    .font(AxisTokens.uiFont(13, weight: .bold)).foregroundStyle(theme.text)
                Spacer()
                Button("Check hub") { store.hubAction("pc_status", label: "PC status") }
                    .font(AxisTokens.uiFont(13, weight: .bold)).foregroundStyle(AxisTokens.blue)
            }
            Text("Good afternoon, Kayden")
                .font(AxisTokens.uiFont(24, weight: .bold)).foregroundStyle(theme.text)
            HStack(spacing: 10) {
                Text("Axis Brain").font(AxisTokens.uiFont(14, weight: .bold))
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .background(theme.accent.opacity(0.14)).clipShape(Capsule())
                    .foregroundStyle(theme.accent)
                Text(themes.familyRaw + " · " + themes.glassRaw + " · " + themes.densityRaw)
                    .font(AxisTokens.uiFont(13)).foregroundStyle(theme.secondary)
            }
            Text("This preview changes the second you tap a setting below.")
                .font(AxisTokens.uiFont(13)).foregroundStyle(theme.secondary)
        }
        .padding(18).frame(maxWidth: .infinity, alignment: .leading).panelCard(theme)
    }

    var groupedCard: some View {
        VStack(spacing: 0) {
            settingRow("Look", themes.familyRaw)
            if openSection == "Look" { lookControls }
            divider
            settingRow("Accent", themes.accentName)
            if openSection == "Accent" {
                chipRow(options: accents, selected: themes.accentName) { themes.accentName = $0 }
                    .padding(.horizontal, 18).padding(.bottom, 16)
            }
            divider
            settingRow("Glass", themes.glassRaw)
            if openSection == "Glass" {
                chipRow(options: GlassStyle.allCases.map { $0.rawValue }, selected: themes.glassRaw) { themes.glassRaw = $0 }
                    .padding(.horizontal, 18).padding(.bottom, 16)
            }
            divider
            settingRow("Motion", themes.hapticsOn ? "Haptics on" : "Haptics off")
            if openSection == "Motion" { motionControls }
            divider
            settingRow("AI", store.ollamaModel == "axis-brain" ? "Axis Brain" : store.ollamaModel)
            if openSection == "AI" { aiControls }
            divider
            settingRow("Privacy", "Local first")
            if openSection == "Privacy" {
                Text("Axis Brain runs on your mini PC. Nothing leaves home unless you tap a cloud action.")
                    .font(AxisTokens.uiFont(14))
                    .foregroundStyle(theme.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 18).padding(.bottom, 16)
            }
            divider
            settingRow("Hub", store.hubOnline == true ? "Online" : "Not checked")
            if openSection == "Hub" {
                VStack(alignment: .leading, spacing: 10) {
                    Text(store.hubResult)
                        .font(AxisTokens.uiFont(14))
                        .foregroundStyle(theme.secondary)
                    Button("Check hub") {
                        themes.tapSound()
                        store.hubAction("pc_status", label: "PC status")
                    }
                    .font(AxisTokens.uiFont(15, weight: .semibold))
                    .foregroundStyle(AxisTokens.blue)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 18).padding(.bottom, 16)
            }
            divider
            settingRow("Access", "Text size and VoiceOver")
            if openSection == "Access" {
                Text("Axis follows your iPhone text size, VoiceOver, and contrast settings.")
                    .font(AxisTokens.uiFont(14))
                    .foregroundStyle(theme.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 18).padding(.bottom, 16)
            }
        }
        .panelCard(theme)
    }

    var divider: some View {
        Divider().overlay(theme.line).padding(.leading, 18)
    }

    func settingRow(_ title: String, _ detail: String) -> some View {
        Button {
            themes.tapSound()
            withAnimation(AxisTokens.spring) {
                openSection = openSection == title ? "" : title
            }
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(AxisTokens.uiFont(17, weight: .bold))
                        .foregroundStyle(theme.text)
                    Text(detail)
                        .font(AxisTokens.uiFont(14))
                        .foregroundStyle(theme.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(theme.secondary)
                    .rotationEffect(.degrees(openSection == title ? 90 : 0))
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    var lookControls: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(ThemeFamily.allCases) { family in
                pickRow(title: family.rawValue, detail: family.blurb, selected: themes.family == family) {
                    themes.familyRaw = family.rawValue
                }
            }
            Text("Tint")
                .font(AxisTokens.uiFont(14, weight: .semibold))
                .foregroundStyle(theme.text)
                .padding(.top, 8)
            chipRow(options: TintChoice.allCases.map { $0.rawValue }, selected: themes.tintRaw) { themes.tintRaw = $0 }
            Text("Density")
                .font(AxisTokens.uiFont(14, weight: .semibold))
                .foregroundStyle(theme.text)
                .padding(.top, 8)
            chipRow(options: Density.allCases.map { $0.rawValue }, selected: themes.densityRaw) { themes.densityRaw = $0 }
            Text("Corners")
                .font(AxisTokens.uiFont(14, weight: .semibold))
                .foregroundStyle(theme.text)
                .padding(.top, 8)
            chipRow(options: CornerStyle.allCases.map { $0.rawValue }, selected: themes.cornersRaw) { themes.cornersRaw = $0 }
            Button("Reset to Clean Ice") { themes.reset(); themes.tapSound() }
                .font(AxisTokens.uiFont(15, weight: .semibold))
                .foregroundStyle(AxisTokens.blue)
                .padding(.top, 10)
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 16)
    }

    var motionControls: some View {
        @Bindable var themes = themes
        return VStack(alignment: .leading, spacing: 12) {
            Toggle("Automatic light and dark", isOn: $themes.autoTheme)
                .font(AxisTokens.uiFont(15))
                .foregroundStyle(theme.text)
                .tint(AxisTokens.blue)
                .onChange(of: themes.autoTheme) { _ in themes.applyAutoIfNeeded() }
            Toggle("Sounds", isOn: $themes.soundsOn)
                .font(AxisTokens.uiFont(15))
                .foregroundStyle(theme.text)
                .tint(AxisTokens.blue)
            Toggle("Haptics", isOn: $themes.hapticsOn)
                .font(AxisTokens.uiFont(15))
                .foregroundStyle(theme.text)
                .tint(AxisTokens.blue)
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 16)
    }

    var aiControls: some View {
        @Bindable var store = store
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Model")
                    .font(AxisTokens.uiFont(15))
                    .foregroundStyle(theme.text)
                    .frame(width: 70, alignment: .leading)
                TextField("axis-brain", text: $store.ollamaModel)
                    .font(AxisTokens.uiFont(15))
                    .foregroundStyle(theme.text)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
            }
            if !store.availableModels.isEmpty {
                Text("Available models")
                    .font(AxisTokens.uiFont(14, weight: .semibold))
                    .foregroundStyle(theme.text)
                chipRow(options: store.availableModels, selected: store.ollamaModel) { store.ollamaModel = $0 }
            }
            Text("Runs locally on your mini PC.")
                .font(AxisTokens.uiFont(14))
                .foregroundStyle(theme.secondary)
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 16)
    }

    var aboutCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Axis")
                .font(AxisTokens.uiFont(20, weight: .bold))
                .foregroundStyle(theme.text)
            Text("Built for Kayden. Real status only.")
                .font(AxisTokens.uiFont(14))
                .foregroundStyle(theme.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .panelCard(theme)
    }

    func pickRow(title: String, detail: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button { themes.tapSound(); action() } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(AxisTokens.uiFont(16, weight: .semibold))
                        .foregroundStyle(theme.text)
                    Text(detail)
                        .font(AxisTokens.uiFont(13))
                        .foregroundStyle(theme.secondary)
                }
                Spacer()
                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(AxisTokens.blue)
                }
            }
            .padding(.vertical, 7)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    func chipRow(options: [String], selected: String, pick: @escaping (String) -> Void) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(options, id: \.self) { option in
                    Button(option) { pick(option) }
                        .font(AxisTokens.uiFont(14, weight: .semibold))
                        .foregroundStyle(selected == option ? .white : theme.text)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(selected == option ? AxisTokens.blue : theme.subtle)
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(theme.line, lineWidth: 1))
                }
            }
        }
    }
}
