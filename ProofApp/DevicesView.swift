import SwiftUI

// Devices, Clean Ice mockup layout: AXIS header, one white card per
// device with blue outline icon and status pill, then Lights and Radar
// mockup sections, Control, Addresses.
struct DevicesView: View {
    @Environment(ThemeStore.self) var themes
    @Environment(PanelStore.self) var store
    var theme: PanelTheme { themes.theme }
    @State private var brightness: Double = 55

    var body: some View {
        ZStack {
            PanelBackground(theme: theme)
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        ScreenHeader(title: "Devices",
                                     subtitle: "Real checks. No guessed status.",
                                     theme: theme)
                        ForEach(store.devices) { device in
                            deviceCard(device)
                        }
                        lightsSection.id("lights")
                        radarSection
                        control
                        addresses
                        Color.clear.frame(height: 84)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 14)
                }
                .refreshable { store.checkAll() }
                .onAppear {
                    if AxisAudit.state == 8 {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                            proxy.scrollTo("lights", anchor: .top)
                        }
                    }
                }
            }
        }
    }

    func subtitle(for device: DeviceItem) -> String {
        switch device.name {
        case "Mini PC": return "Hub + Ollama · check live"
        case "iPhone": return "This phone · \(store.batteryText.lowercased())"
        case "TV": return "Vizio · check live"
        case "A16": return "Kayden Home · check live"
        case "PS4": return "nexHEN · check live"
        case "Network": return "Ward HQ · check live"
        default: return device.detail
        }
    }

    func icon(for device: DeviceItem) -> String {
        switch device.name {
        case "A16": return "square.grid.2x2.fill"
        case "Network": return "dot.radiowaves.left.and.right"
        default: return device.icon
        }
    }

    func deviceCard(_ device: DeviceItem) -> some View {
        let state = store.state(for: device)
        return Button {
            themes.tapSound()
            store.check(device)
        } label: {
            HStack(spacing: 14) {
                Image(systemName: icon(for: device))
                    .font(.system(size: 26, weight: .regular))
                    .foregroundStyle(AxisTokens.blue)
                    .frame(width: 40)
                VStack(alignment: .leading, spacing: 3) {
                    Text(device.name)
                        .font(AxisTokens.uiFont(20, weight: .bold))
                        .foregroundStyle(theme.text)
                    Text(subtitle(for: device))
                        .font(AxisTokens.uiFont(14))
                        .foregroundStyle(theme.secondary)
                }
                Spacer()
                Text(state == .unknown ? "Check" : state.label)
                    .font(AxisTokens.uiFont(14, weight: .semibold))
                    .foregroundStyle(state == .online ? AxisTokens.liveGreen : AxisTokens.blue)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(AxisTokens.blue.opacity(0.10))
                    .clipShape(Capsule())
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .panelCard(theme)
            .contentShape(Rectangle())
        }
        .buttonStyle(.axisPress)
        .accessibilityLabel("\(device.name), \(state.label). Tap to check.")
    }

    var miniPCState: String {
        guard let pc = store.devices.first(where: { $0.name == "Mini PC" }) else { return "Not checked" }
        return store.state(for: pc).label
    }

    // Lights mockup: radial amber card, brightness card, scene chips, safety.
    var lightsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            ScreenHeader(title: "Lights",
                         subtitle: "Direct control, honest status.",
                         theme: theme)
            Button {
                themes.tapSound()
                store.checkAll()
            } label: {
                VStack(spacing: 14) {
                    ZStack {
                        Circle().fill(Color(red: 1, green: 0.85, blue: 0.45).opacity(0.25)).frame(width: 150, height: 150)
                        Circle().fill(Color(red: 1, green: 0.82, blue: 0.40).opacity(0.35)).frame(width: 112, height: 112)
                        Circle().fill(Color(red: 1, green: 0.80, blue: 0.35).opacity(0.45)).frame(width: 76, height: 76)
                        Image(systemName: "lightbulb")
                            .font(.system(size: 30, weight: .medium))
                            .foregroundStyle(Color(red: 1, green: 0.58, blue: 0))
                    }
                    VStack(spacing: 3) {
                        Text("Check live")
                            .font(AxisTokens.uiFont(22, weight: .bold))
                            .foregroundStyle(theme.text)
                        Text("Strip runs through the mini PC · Mini PC: \(miniPCState)")
                            .font(AxisTokens.uiFont(14))
                            .foregroundStyle(theme.secondary)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
                .panelCard(theme)
            }
            .buttonStyle(.axisPress)

            VStack(alignment: .leading, spacing: 12) {
                Text("BRIGHTNESS")
                    .font(AxisTokens.uiFont(12, weight: .semibold))
                    .tracking(0.5)
                    .foregroundStyle(theme.secondary)
                Slider(value: $brightness, in: 0...100, step: 1)
                    .tint(AxisTokens.blue)
                    .onChange(of: brightness) { Haptics.select() }
                Text("Brightness \(Int(brightness)) · drag with haptic ticks. Night cap stays safe.")
                    .font(AxisTokens.uiFont(14))
                    .foregroundStyle(theme.secondary)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .panelCard(theme)

            HStack(spacing: 10) {
                sceneChip("Ambient") { brightness = 55 }
                sceneChip("Calm") { brightness = 35 }
                sceneChip("Focus") { brightness = 80 }
                sceneChip("Off") { brightness = 0 }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("SAFETY")
                    .font(AxisTokens.uiFont(12, weight: .semibold))
                    .tracking(0.5)
                    .foregroundStyle(theme.secondary)
                Text("Restore after tests. Confirm hub writes.")
                    .font(AxisTokens.uiFont(16))
                    .foregroundStyle(theme.text)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .panelCard(theme)
        }
        .padding(.top, 10)
    }

    func sceneChip(_ title: String, action: @escaping () -> Void) -> some View {
        Button {
            themes.tapSound()
            Haptics.tap()
            action()
            store.checkAll()
        } label: {
            Text(title)
                .font(AxisTokens.uiFont(15, weight: .semibold))
                .foregroundStyle(theme.text)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .panelCard(theme)
        }
        .buttonStyle(.axisPress)
    }

    // Radar mockup: indigo rings with sweep, presence card, chips.
    var radarSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            ScreenHeader(title: "Radar",
                         subtitle: "Ward Radar on the mini PC.",
                         theme: theme)
            Button {
                themes.tapSound()
                store.checkAll()
            } label: {
                VStack(spacing: 10) {
                    ZStack {
                        ForEach([210, 160, 110, 60], id: \.self) { d in
                            Circle()
                                .stroke(AxisTokens.indigo.opacity(0.25), lineWidth: 1)
                                .frame(width: CGFloat(d), height: CGFloat(d))
                        }
                        Path { path in
                            path.move(to: CGPoint(x: 105, y: 105))
                            path.addLine(to: CGPoint(x: 180, y: 30))
                        }
                        .stroke(AxisTokens.indigo, lineWidth: 3)
                        .frame(width: 210, height: 210)
                        Circle().fill(AxisTokens.indigo).frame(width: 12, height: 12)
                    }
                    Text("Check live")
                        .font(AxisTokens.uiFont(22, weight: .bold))
                        .foregroundStyle(theme.text)
                    Text("Mini PC: \(miniPCState)")
                        .font(AxisTokens.uiFont(14))
                        .foregroundStyle(theme.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 22)
                .panelCard(theme)
            }
            .buttonStyle(.axisPress)

            VStack(alignment: .leading, spacing: 8) {
                Text("PRESENCE")
                    .font(AxisTokens.uiFont(12, weight: .semibold))
                    .tracking(0.5)
                    .foregroundStyle(theme.secondary)
                Text("Real check first. List view for accessibility, no fake dots.")
                    .font(AxisTokens.uiFont(16))
                    .foregroundStyle(theme.text)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .panelCard(theme)

            HStack(spacing: 10) {
                sceneChip("Presence") {}
                sceneChip("Devices") {}
                sceneChip("History") {}
            }
        }
        .padding(.top, 10)
    }

    var addresses: some View {
        @Bindable var store = store
        return VStack(alignment: .leading, spacing: 12) {
            Text("Addresses")
                .font(AxisTokens.uiFont(17, weight: .bold))
                .foregroundStyle(theme.text)
            addressField("A16 address", text: $store.a16Address, hint: "From A16 Wi-Fi settings")
            addressField("PS4 address", text: $store.ps4Address, hint: "From PS4 network settings")
            Text("If every device says No answer, allow Axis in Settings, Privacy, Local Network.")
                .font(AxisTokens.uiFont(13))
                .foregroundStyle(theme.secondary)
        }
        .padding(18)
        .panelCard(theme)
    }

    func addressField(_ label: String, text: Binding<String>, hint: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(AxisTokens.uiFont(14, weight: .medium))
                .foregroundStyle(theme.text)
            TextField(hint, text: text)
                .font(AxisTokens.uiFont(15))
                .foregroundStyle(theme.text)
                .keyboardType(.decimalPad)
                .padding(12)
                .background(theme.subtle)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(theme.line, lineWidth: 1))
        }
    }
}

extension DevicesView {
    var control: some View {
        @Bindable var store = store
        return VStack(alignment: .leading, spacing: 12) {
            Text("CONTROL")
                .font(AxisTokens.uiFont(12, weight: .semibold))
                .tracking(0.5)
                .foregroundStyle(theme.secondary)
            Text("PC status · screenshot · A16 wake")
                .font(AxisTokens.uiFont(18, weight: .bold))
                .foregroundStyle(theme.text)
            Text("TV power · PS4 status, through hub")
                .font(AxisTokens.uiFont(14))
                .foregroundStyle(theme.secondary)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                controlButton("PC status", "desktopcomputer", "pc_status")
                controlButton("PC screenshot", "camera.viewfinder", "pc_screenshot")
                controlButton("A16 screenshot", "iphone", "a16_screenshot")
                controlButton("A16 wake", "sun.max", "a16_wake")
                controlButton("TV power", "power", "tv_power")
                controlButton("PS4 status", "gamecontroller", "ps4_status")
            }
            Text(store.hubResult)
                .font(AxisTokens.uiFont(14))
                .foregroundStyle(theme.text)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(theme.subtle)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            Text("Hub code")
                .font(AxisTokens.uiFont(14, weight: .medium))
                .foregroundStyle(theme.text)
            SecureField("Code you set on the hub", text: $store.hubCode)
                .font(AxisTokens.uiFont(15))
                .foregroundStyle(theme.text)
                .padding(12)
                .background(theme.subtle)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(theme.line, lineWidth: 1))
        }
        .padding(18)
        .panelCard(theme)
    }

    func controlButton(_ title: String, _ icon: String, _ action: String) -> some View {
        Button {
            themes.tapSound()
            Haptics.tap()
            store.hubAction(action, label: title)
        } label: {
            Label(title, systemImage: icon)
                .font(AxisTokens.uiFont(14, weight: .semibold))
                .foregroundStyle(theme.text)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(theme.subtle)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(theme.line, lineWidth: 1))
        }
        .buttonStyle(.axisPress)
        .disabled(store.hubBusy)
    }
}
