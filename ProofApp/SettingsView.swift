import SwiftUI

struct SettingsView: View {
    @Environment(ThemeStore.self) var themes
    @Environment(PanelStore.self) var store
    @State private var openSection = ""
    @AppStorage("lightsPreset") private var lightsPreset = "Ambient"
    let accents = ["Blue", "Indigo", "Green", "Orange", "Pink", "Purple", "White"]

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 12) {
                    IceHeader(title: "Settings", subtitle: "Preferences")
                    HubPill()

                    group("Hub & Connection") {
                        row("Hub Pairing", store.hubOnline == true ? "Connected" : store.hubReason) {
                            VStack(alignment: .leading, spacing: 10) {
                                SecureField("Hub Code", text: Binding(get: { store.hubCode }, set: { store.hubCode = $0 }))
                                    .keyboardType(.numberPad).padding(12)
                                    .background(RoundedRectangle(cornerRadius: 12).fill(Ice.canvas))
                                Button("Save And Verify") { store.hubAction("pc_status", label: "PC Status") }
                                    .font(.system(size: 15, weight: .bold)).foregroundStyle(Ice.blue)
                                Text(store.hubResult).font(.system(size: 13)).foregroundStyle(Ice.secondary)
                            }
                        }
                        Divider()
                        row("Network", "Local Wi-Fi · \(store.pcAddress)") {
                            VStack(alignment: .leading, spacing: 8) {
                                addressRow("Mini PC", Binding(get: { store.pcAddress }, set: { store.pcAddress = $0 }))
                                addressRow("TV", Binding(get: { store.tvAddress }, set: { store.tvAddress = $0 }))
                                addressRow("A16", Binding(get: { store.a16Address }, set: { store.a16Address = $0 }))
                                addressRow("PS4", Binding(get: { store.ps4Address }, set: { store.ps4Address = $0 }))
                            }
                        }
                        Divider()
                        row("Sync Mode", "Every 20 Seconds") {
                            Button("Check All Now") { store.checkAll() }
                                .font(.system(size: 15, weight: .bold)).foregroundStyle(Ice.blue)
                        }
                    }

                    group("Device Settings") {
                        row("Lights Default", lightsPreset) {
                            chipRow(["Ambient", "Focus", "Night"], selected: lightsPreset) { lightsPreset = $0 }
                        }
                        Divider()
                        row("AI Model", store.ollamaModel == "axis-brain" ? "Axis Brain" : store.ollamaModel) {
                            VStack(alignment: .leading, spacing: 8) {
                                TextField("axis-brain", text: Binding(get: { store.ollamaModel }, set: { store.ollamaModel = $0 }))
                                    .autocorrectionDisabled().textInputAutocapitalization(.never)
                                    .padding(12).background(RoundedRectangle(cornerRadius: 12).fill(Ice.canvas))
                                if !store.availableModels.isEmpty {
                                    chipRow(store.availableModels, selected: store.ollamaModel) { store.ollamaModel = $0 }
                                }
                                Text("Runs Locally On Your Mini PC.").font(.system(size: 13)).foregroundStyle(Ice.secondary)
                            }
                        }
                        Divider()
                        row("Alerts", themes.hapticsOn ? "Haptics On" : "Haptics Off") {
                            @Bindable var themes = themes
                            VStack(alignment: .leading, spacing: 10) {
                                Toggle("Haptics", isOn: $themes.hapticsOn).tint(Ice.blue)
                                Toggle("Sounds", isOn: $themes.soundsOn).tint(Ice.blue)
                                Toggle("Automatic Light And Dark", isOn: $themes.autoTheme).tint(Ice.blue)
                                    .onChange(of: themes.autoTheme) { _ in themes.applyAutoIfNeeded() }
                            }.font(.system(size: 15))
                        }
                    }

                    group("System & Storage") {
                        row("Diagnostics Log", "View Activity") {
                            VStack(alignment: .leading, spacing: 6) {
                                if store.activity.isEmpty { Text("No Activity Yet").foregroundStyle(Ice.secondary) }
                                ForEach(Array(store.activity.prefix(6).enumerated()), id: \.offset) { _, line in
                                    Text(line).font(.system(size: 13)).foregroundStyle(Ice.ink).lineLimit(1)
                                }
                            }
                        }
                        Divider()
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Local Cache").font(.system(size: 15, weight: .semibold)).foregroundStyle(Ice.ink)
                                Text("Answer Cache · On Phone").font(.system(size: 13)).foregroundStyle(Ice.secondary)
                            }
                            Spacer()
                            Button("Clear") { UserDefaults.standard.removeObject(forKey: "axisAnswerCache") }
                                .font(.system(size: 13, weight: .semibold)).foregroundStyle(Ice.ink)
                                .padding(.horizontal, 14).padding(.vertical, 7)
                                .background(Capsule().fill(Ice.ink.opacity(0.06)))
                        }
                    }

                    group("App Preferences") {
                        row("Appearance", themes.familyRaw) {
                            VStack(alignment: .leading, spacing: 4) {
                                ForEach(ThemeFamily.allCases) { family in
                                    Button {
                                        themes.familyRaw = family.rawValue
                                    } label: {
                                        HStack {
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(family.rawValue).font(.system(size: 15, weight: .semibold)).foregroundStyle(Ice.ink)
                                                Text(family.blurb).font(.system(size: 12)).foregroundStyle(Ice.secondary)
                                            }
                                            Spacer()
                                            if themes.family == family {
                                                Image(systemName: "checkmark.circle.fill").foregroundStyle(Ice.blue)
                                            }
                                        }.padding(.vertical, 6).contentShape(Rectangle())
                                    }.buttonStyle(.plain)
                                }
                                Text("Accent").font(.system(size: 14, weight: .bold)).padding(.top, 8)
                                chipRow(accents, selected: themes.accentName) { themes.accentName = $0 }
                                Text("Glass").font(.system(size: 14, weight: .bold)).padding(.top, 8)
                                chipRow(GlassStyle.allCases.map { $0.rawValue }, selected: themes.glassRaw) { themes.glassRaw = $0 }
                                Text("Density").font(.system(size: 14, weight: .bold)).padding(.top, 8)
                                chipRow(Density.allCases.map { $0.rawValue }, selected: themes.densityRaw) { themes.densityRaw = $0 }
                                Button("Reset To Clean Ice") { themes.reset() }
                                    .font(.system(size: 15, weight: .bold)).foregroundStyle(Ice.blue).padding(.top, 10)
                            }
                        }
                        Divider()
                        row("Privacy", "Local First") {
                            Text("Axis Brain Runs On Your Mini PC. Nothing Leaves Home Unless You Tap A Cloud Action.")
                                .font(.system(size: 14)).foregroundStyle(Ice.secondary)
                        }
                        Divider()
                        row("Access", "Text Size And VoiceOver") {
                            Text("Axis Follows Your iPhone Text Size, VoiceOver, And Contrast Settings.")
                                .font(.system(size: 14)).foregroundStyle(Ice.secondary)
                        }
                    }

                    group("Axis Support") {
                        row("About", "Built For Kayden · Real Status Only") {
                            Text("Axis Controls Your Lights, Hub, AI, And Daily Life From One Place.")
                                .font(.system(size: 14)).foregroundStyle(Ice.secondary)
                        }
                    }
                    Color.clear.frame(height: 20).id("settingsEnd")
                }
                .padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 110)
            }
            .iceScreen()
            .onAppear {
                if AxisAudit.state == 9 {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { proxy.scrollTo("settingsEnd", anchor: .bottom) }
                }
            }
        }
    }

    func group<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        IceCard {
            VStack(alignment: .leading, spacing: 12) {
                Text(title).font(.system(size: 17, weight: .bold)).foregroundStyle(Ice.ink)
                content()
            }
        }
    }

    func row<Content: View>(_ title: String, _ detail: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                    openSection = openSection == title ? "" : title
                }
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).font(.system(size: 15, weight: .semibold)).foregroundStyle(Ice.ink)
                        Text(detail).font(.system(size: 13)).foregroundStyle(Ice.secondary).lineLimit(1)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Ice.secondary.opacity(0.6))
                        .rotationEffect(.degrees(openSection == title ? 90 : 0))
                }.contentShape(Rectangle())
            }.buttonStyle(.plain)
            if openSection == title { content() }
        }
    }

    func addressRow(_ label: String, _ text: Binding<String>) -> some View {
        HStack {
            Text(label).font(.system(size: 14, weight: .semibold)).frame(width: 70, alignment: .leading)
            TextField(label, text: text).keyboardType(.numbersAndPunctuation)
                .autocorrectionDisabled().padding(10)
                .background(RoundedRectangle(cornerRadius: 10).fill(Ice.canvas))
        }
    }

    func chipRow(_ options: [String], selected: String, pick: @escaping (String) -> Void) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(options, id: \.self) { option in
                    IceChip(title: option, selected: selected == option) { pick(option) }
                }
            }
        }
    }
}
