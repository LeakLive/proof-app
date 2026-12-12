import SwiftUI

struct DevicesView: View {
    @Environment(ThemeStore.self) var themes
    @Environment(PanelStore.self) var store
    var theme: PanelTheme { themes.theme }

    var body: some View {
        ZStack {
            PanelBackground(theme: theme)
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    ScreenHeader(title: "Devices",
                                 subtitle: "Real checks only. Tap a device to check it again.",
                                 theme: theme)
                    timeline
                    control
                    addresses
                    Button {
                        themes.tapSound()
                        store.checkAll()
                    } label: {
                        Label("Check all devices", systemImage: "arrow.clockwise")
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(15)
                            .background(theme.accent)
                            .clipShape(RoundedRectangle(cornerRadius: theme.radius))
                    }
                    .buttonStyle(.plain)
                }
                .padding(16)
                .padding(.bottom, 84)
            }
            .refreshable { store.checkAll() }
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
        .shadow(color: .black.opacity(theme.family.isDark ? 0 : 0.05), radius: 12, y: 5)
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
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(theme.text)
                    Text(device.detail)
                        .font(.system(size: 12, design: .rounded))
                        .foregroundStyle(theme.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(state.label)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(state.color)
                    if let when = store.lastChecked {
                        Text(when, style: .time)
                            .font(.system(size: 11, design: .rounded))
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

    var addresses: some View {
        @Bindable var store = store
        return VStack(alignment: .leading, spacing: 12) {
            Text("ADDRESSES")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .tracking(2)
                .foregroundStyle(theme.secondary)
            addressField("A16 address", text: $store.a16Address, hint: "From A16 Wi-Fi settings")
            addressField("PS4 address", text: $store.ps4Address, hint: "From PS4 network settings")
            Text("Addresses are set from your network: Mini PC 10.0.0.65, A16 10.0.0.89, PS4 10.0.0.160, TV 10.0.0.10, router 10.0.0.1. Each device is checked on every port it really uses. If everything says No answer, iPhone may have blocked local network access: Settings, Privacy, Local Network, turn Axis on.")
                .font(.system(size: 12, design: .rounded))
                .foregroundStyle(theme.secondary)
        }
        .padding(16)
        .panelCard(theme)
    }

    func addressField(_ label: String, text: Binding<String>, hint: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(theme.text)
            TextField(hint, text: text)
                .font(.system(size: 14, design: .rounded))
                .foregroundStyle(theme.text)
                .keyboardType(.decimalPad)
                .padding(11)
                .background(theme.family.isDark ? Color.white.opacity(0.07) : Color.black.opacity(0.04))
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }
}

extension DevicesView {
    var control: some View {
        @Bindable var store = store
        return VStack(alignment: .leading, spacing: 12) {
            Text("CONTROL")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .tracking(2)
                .foregroundStyle(theme.secondary)
            Text("Direct input and output through your mini PC hub. Tap an action, the hub does it on the real device and answers here.")
                .font(.system(size: 12, design: .rounded))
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
                .font(.system(size: 13, design: .rounded))
                .foregroundStyle(theme.text)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(theme.family.isDark ? Color.white.opacity(0.07) : Color.black.opacity(0.04))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            Text("Hub code")
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(theme.text)
            SecureField("Code you set on the hub", text: $store.hubCode)
                .font(.system(size: 14, design: .rounded))
                .foregroundStyle(theme.text)
                .padding(11)
                .background(theme.family.isDark ? Color.white.opacity(0.07) : Color.black.opacity(0.04))
                .clipShape(RoundedRectangle(cornerRadius: 10))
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
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(theme.text)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(theme.accent.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .disabled(store.hubBusy)
    }
}
