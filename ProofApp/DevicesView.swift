import SwiftUI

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
                VStack(alignment: .leading, spacing: AxisTokens.space20) {
                    ScreenHeader(title: "Devices",
                                 subtitle: "Tap a device to check it again.",
                                 theme: theme)
                    timeline
                    lightsSection.id("lights")
                    radarSection
                    control
                    addresses
                    Button {
                        themes.tapSound()
                        store.checkAll()
                    } label: {
                        Label("Check all devices", systemImage: "arrow.clockwise")
                            .font(AxisTokens.uiFont(15, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(15)
                            .background(theme.accent)
                            .clipShape(RoundedRectangle(cornerRadius: AxisTokens.cardRadius))
                    }
                    .buttonStyle(.axisPress)
                }
                .padding(16)
                .padding(.bottom, 96)
            }
            .refreshable { store.checkAll() }
            .onAppear { if AxisAudit.state == 8 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { proxy.scrollTo("lights", anchor: .top) } } }
            }
        }
    }

    var timeline: some View {
        VStack(spacing: 0) {
            ForEach(store.devices) { device in
                HStack(alignment: .top, spacing: 14) {
                    VStack(spacing: 0) {
                        Circle()
                            .fill(store.state(for: device).color)
                            .frame(width: 9, height: 9)
                            .padding(.top, 20)
                        Rectangle()
                            .fill(theme.line)
                            .frame(width: 1)
                            .frame(maxHeight: .infinity)
                            .opacity(device.id == store.devices.last?.id ? 0 : 1)
                    }
                    .frame(width: 9)
                    VStack(spacing: 0) {
                        deviceRow(device)
                        if device.id != store.devices.last?.id {
                            Divider().overlay(theme.line)
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
        .panelCard(theme)
        
    }

    func deviceRow(_ device: DeviceItem) -> some View {
        let state = store.state(for: device)
        return Button {
            themes.tapSound()
            store.check(device)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: device.icon)
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(theme.text)
                    .frame(width: 26)
                VStack(alignment: .leading, spacing: 2) {
                    Text(device.name)
                        .font(AxisTokens.uiFont(16, weight: .semibold))
                        .foregroundStyle(theme.text)
                    Text(device.detail)
                        .font(AxisTokens.uiFont(12))
                        .foregroundStyle(theme.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(state.label)
                        .font(AxisTokens.uiFont(13, weight: .semibold))
                        .foregroundStyle(state.color)
                    if let when = store.lastChecked {
                        Text(when, style: .time)
                            .font(AxisTokens.uiFont(11))
                            .foregroundStyle(theme.secondary)
                    }
                }
            }
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(device.name), \(state.label), \(device.detail). Tap to check again.")
    }

    var miniPCState: String {
        guard let pc = store.devices.first(where: { $0.name == "Mini PC" }) else { return "Not checked" }
        return store.state(for: pc).label
    }

    // Info only: last confirmed setting, no invented live light state.
    var lightsSection: some View {
        VStack(alignment: .leading, spacing: AxisTokens.space12) {
            HStack(spacing: AxisTokens.space8) {
                Circle().fill(AxisTokens.deepRed).frame(width: 9, height: 9)
                Text("LIGHTS")
                    .font(AxisTokens.monoFont(11, weight: .semibold))
                    .tracking(2)
                    .foregroundStyle(theme.secondary)
                Spacer()
                Text("Ambient paused")
                    .font(AxisTokens.uiFont(12, weight: .medium))
                    .foregroundStyle(theme.secondary)
            }
            HStack(spacing: AxisTokens.space16) {
                ZStack {
                    Circle().stroke(AxisTokens.deepRed.opacity(0.25), lineWidth: 10).frame(width: 84, height: 84)
                    Circle().trim(from: 0, to: brightness / 100)
                        .stroke(AxisTokens.deepRed, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                        .frame(width: 84, height: 84).rotationEffect(.degrees(-90))
                    Text("\(Int(brightness))").font(AxisTokens.monoFont(17, weight: .semibold)).foregroundStyle(theme.text)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("Deep red").font(AxisTokens.serifFont(22, weight: .semibold)).foregroundStyle(theme.text)
                    Text("#A00200").font(AxisTokens.codeFont).foregroundStyle(theme.secondary)
                }
            }
            Slider(value: $brightness, in: 0...100, step: 1)
                .tint(AxisTokens.deepRed)
                .onChange(of: brightness) { Haptics.select() }
            Text("160, 2, 0 · brightness \(Int(brightness)) · last confirmed 55")
                .font(AxisTokens.codeFont)
                .foregroundStyle(theme.secondary)
            Text("Axis has no live light probe yet. Check live re-checks the mini PC that runs the strip.")
                .font(AxisTokens.uiFont(12))
                .foregroundStyle(theme.secondary)
            checkLiveRow
        }
        .padding(AxisTokens.space16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .panelCard(theme)
    }

    var radarSection: some View {
        VStack(alignment: .leading, spacing: AxisTokens.space12) {
            HStack(spacing: AxisTokens.space8) {
                Image(systemName: "dot.radiowaves.left.and.right")
                    .font(AxisTokens.uiFont(13, weight: .medium))
                    .foregroundStyle(theme.accent)
                Text("RADAR")
                    .font(AxisTokens.monoFont(11, weight: .semibold))
                    .tracking(2)
                    .foregroundStyle(theme.secondary)
            }
            HStack(spacing: AxisTokens.space16) {
                ZStack {
                    ForEach([84, 58, 32], id: \.self) { d in
                        Circle().stroke(theme.accent.opacity(0.35), lineWidth: 1).frame(width: CGFloat(d), height: CGFloat(d))
                    }
                    Circle().fill(AxisTokens.deepRed).frame(width: 7, height: 7)
                }.frame(width: 88, height: 88)
                Text("Ward Radar").font(AxisTokens.serifFont(22, weight: .semibold)).foregroundStyle(theme.text)
            }
            Text("Runs on the mini PC. Mini PC: \(miniPCState)")
                .font(AxisTokens.codeFont)
                .foregroundStyle(theme.secondary)
            checkLiveRow
        }
        .padding(AxisTokens.space16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .panelCard(theme)
    }

    var checkLiveRow: some View {
        Button {
            themes.tapSound()
            store.checkAll()
        } label: {
            Label("Check live", systemImage: "arrow.clockwise")
                .font(AxisTokens.uiFont(13, weight: .semibold))
                .foregroundStyle(theme.accent)
                .padding(.horizontal, AxisTokens.space12)
                .padding(.vertical, AxisTokens.space8)
                .background(theme.subtle)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(theme.line, lineWidth: 1))
        }
        .buttonStyle(.axisPress)
    }

    var addresses: some View {
        @Bindable var store = store
        return VStack(alignment: .leading, spacing: 12) {
            Text("ADDRESSES")
                .font(AxisTokens.uiFont(11, weight: .semibold))
                .tracking(2)
                .foregroundStyle(theme.secondary)
            addressField("A16 address", text: $store.a16Address, hint: "From A16 Wi-Fi settings")
            addressField("PS4 address", text: $store.ps4Address, hint: "From PS4 network settings")
            Text("Addresses are set from your network: Mini PC 10.0.0.65, A16 10.0.0.89, PS4 10.0.0.160, TV 10.0.0.10, router 10.0.0.1. Each device is checked on every port it really uses. If everything says No answer, iPhone may have blocked local network access: Settings, Privacy, Local Network, turn Axis on.")
                .font(AxisTokens.uiFont(12))
                .foregroundStyle(theme.secondary)
        }
        .padding(16)
        .panelCard(theme)
    }

    func addressField(_ label: String, text: Binding<String>, hint: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(AxisTokens.uiFont(13, weight: .medium))
                .foregroundStyle(theme.text)
            TextField(hint, text: text)
                .font(AxisTokens.uiFont(14))
                .foregroundStyle(theme.text)
                .keyboardType(.decimalPad)
                .padding(11)
                .background(theme.subtle)
                .clipShape(RoundedRectangle(cornerRadius: AxisTokens.controlRadius))
                .overlay(RoundedRectangle(cornerRadius: AxisTokens.controlRadius).stroke(theme.line, lineWidth: 1))
        }
    }
}

extension DevicesView {
    var control: some View {
        @Bindable var store = store
        return VStack(alignment: .leading, spacing: 12) {
            Text("CONTROL")
                .font(AxisTokens.uiFont(11, weight: .semibold))
                .tracking(2)
                .foregroundStyle(theme.secondary)
            Text("Direct input and output through your mini PC hub. Tap an action, the hub does it on the real device and answers here.")
                .font(AxisTokens.uiFont(12))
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
                .font(AxisTokens.codeFont)
                .foregroundStyle(AxisTokens.parchment)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(AxisTokens.code)
                .clipShape(RoundedRectangle(cornerRadius: AxisTokens.controlRadius))
                .overlay(RoundedRectangle(cornerRadius: AxisTokens.controlRadius).stroke(theme.line, lineWidth: 1))
            Text("Hub code")
                .font(AxisTokens.uiFont(13, weight: .medium))
                .foregroundStyle(theme.text)
            SecureField("Code you set on the hub", text: $store.hubCode)
                .font(AxisTokens.uiFont(14))
                .foregroundStyle(theme.text)
                .padding(11)
                .background(theme.subtle)
                .clipShape(RoundedRectangle(cornerRadius: AxisTokens.controlRadius))
                .overlay(RoundedRectangle(cornerRadius: AxisTokens.controlRadius).stroke(theme.line, lineWidth: 1))
        }
        .padding(16)
        .panelCard(theme)
    }

    func controlButton(_ title: String, _ icon: String, _ action: String) -> some View {
        Button {
            themes.tapSound()
            Haptics.tap()
            store.hubAction(action, label: title)
        } label: {
            Label(title, systemImage: icon)
                .font(AxisTokens.uiFont(13, weight: .semibold))
                .foregroundStyle(theme.text)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(theme.subtle)
                .clipShape(RoundedRectangle(cornerRadius: AxisTokens.controlRadius))
                .overlay(RoundedRectangle(cornerRadius: AxisTokens.controlRadius).stroke(theme.line, lineWidth: 1))
        }
        .buttonStyle(.axisPress)
        .disabled(store.hubBusy)
    }
}
