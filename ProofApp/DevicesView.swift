import SwiftUI
import UIKit

// Devices, Clean Ice mockup layout: AXIS header, one white card per
// device with blue outline icon and status pill, then Lights and Radar
// mockup sections, Control, Addresses.
struct DevicesView: View {
    @Environment(ThemeStore.self) var themes
    @Environment(PanelStore.self) var store
    @Binding var anchor: String
    var theme: PanelTheme { themes.theme }
    @AppStorage("lightsBrightness") private var brightness: Double = 55
    @AppStorage("lightsOn") private var lightsOn = true
    @State private var showScreenshot = false
    @State private var detailTitle: String?

    var body: some View {
        ZStack {
            PanelBackground(theme: theme)
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        ScreenHeader(title: "Devices",
                                     subtitle: "Tap any device to check it live.",
                                     theme: theme)
                        HStack(spacing: 10) {
                            Circle().fill(store.hubOnline == true ? Color.green : Color.orange).frame(width: 10, height: 10)
                            Text(store.hubOnline == true ? "Hub connected · \(store.hubLatencyMs ?? 0) ms" : store.hubReason)
                                .font(AxisTokens.uiFont(14, weight: .bold)).foregroundStyle(theme.text)
                            Spacer()
                            Button("Retry ping") { store.checkAll() }
                                .font(AxisTokens.uiFont(13, weight: .bold)).foregroundStyle(AxisTokens.blue)
                        }
                        .padding(14).panelCard(theme)
                        if let data = store.hubImageData, let img = UIImage(data: data) {
                            Button { showScreenshot = true } label: {
                                HStack(spacing: 14) {
                                    Image(uiImage: img).resizable().scaledToFill()
                                        .frame(width: 72, height: 48)
                                        .clipShape(RoundedRectangle(cornerRadius: 10))
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("Last Capture").font(AxisTokens.uiFont(17, weight: .bold)).foregroundStyle(theme.text)
                                        Text("Tap to open").font(AxisTokens.uiFont(14)).foregroundStyle(theme.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right").foregroundStyle(theme.secondary)
                                }
                                .padding(16).panelCard(theme)
                            }
                            .buttonStyle(.axisPress)
                        }
                        VStack(alignment: .leading, spacing: 10) {
                            Button { detailTitle = "Controls" } label: { HStack { Text("Controls").font(AxisTokens.uiFont(17, weight: .bold)).foregroundStyle(theme.text); Spacer(); Image(systemName: "chevron.right").foregroundStyle(theme.secondary) } }
                            HStack(spacing: 10) {
                                Button("Sync Lights") { store.hubAction("lights_status", label: "Lights") }
                                Button("Test Radar") { store.hubAction("radar_status", label: "Radar") }
                                Button("Ping Hub") { store.checkAll() }
                                Button("Job & Money") { detailTitle = "Job & Money" }
                                Button("Shift & Log") { detailTitle = "Shift & Log" }
                                Button("Car") { detailTitle = "Car" }
                                Button("Brief & Today") { detailTitle = "Brief & Today" }
                                Button("Lights Detail") { detailTitle = "Lights Detail" }
                            }
                            .font(AxisTokens.uiFont(14, weight: .bold))
                            .foregroundStyle(AxisTokens.blue)
                        }
                        .padding(16).frame(maxWidth: .infinity, alignment: .leading).panelCard(theme)
                        VStack(alignment: .leading, spacing: 10) {
                            Button { detailTitle = "Scenes" } label: { HStack { Text("Scenes").font(AxisTokens.uiFont(17, weight: .bold)).foregroundStyle(theme.text); Spacer(); Image(systemName: "chevron.right").foregroundStyle(theme.secondary) } }
                            HStack(spacing: 10) {
                                Button("Ambient") { store.hubAction("lights_scene", label: "Ambient", params: ["scene": "ambient"]) }
                                Button("Calm") { store.hubAction("lights_scene", label: "Calm", params: ["scene": "calm"]) }
                                Button("Focus") { store.hubAction("lights_scene", label: "Focus", params: ["scene": "focus"]) }
                                Button("Night") { store.hubAction("lights_brightness", label: "Night", params: ["value": 15]) }
                                Button("Off") { store.hubAction("lights_scene", label: "Off", params: ["scene": "off"]) }
                            }
                            .font(AxisTokens.uiFont(14, weight: .bold)).foregroundStyle(AxisTokens.blue)
                        }
                        .padding(16).frame(maxWidth: .infinity, alignment: .leading).panelCard(theme)
                        ForEach(store.devices) { device in
                            deviceCard(device)
                        }
                        lightsSection.id("lights")
                        radarSection.id("radar")
                        control.id("control")
                        addresses
                        Color.clear.frame(height: 84)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 14)
                }
                .refreshable { store.checkAll() }
                .sheet(item: Binding(get: { detailTitle.map { ActivityItem(text: $0) } },
                                     set: { detailTitle = $0?.text })) { item in
                    NavigationStack {
                        VStack(alignment: .leading, spacing: 14) {
                            Text(item.text).font(AxisTokens.uiFont(28, weight: .bold))
                            Text(store.hubResult).font(AxisTokens.uiFont(15)).foregroundStyle(theme.secondary)
                            Button("Check live") {
                                if item.text == "Lights" { store.hubAction("lights_status", label: "Lights") }
                                else if item.text == "Radar" { store.hubAction("radar_status", label: "Radar") }
                                else { store.checkAll() }
                            }
                            .font(AxisTokens.uiFont(15, weight: .bold)).foregroundStyle(AxisTokens.blue)
                            Spacer()
                        }
                        .padding(24).frame(maxWidth: .infinity, alignment: .leading)
                        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { detailTitle = nil } } }
                    }
                    .presentationDetents([.medium, .large])
                }
                .onAppear {
                    let target = AxisAudit.state == 8 ? "lights"
                        : AxisAudit.state == 10 ? "control" : anchor
                    if !target.isEmpty {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                            withAnimation(AxisTokens.spring) {
                                proxy.scrollTo(target, anchor: .top)
                            }
                        }
                    }
                }
            }
        }
    }

    func subtitle(for device: DeviceItem) -> String {
        switch device.name {
        case "Mini PC": return "Hub and Axis Brain"
        case "iPhone": return store.batteryText
        case "TV": return "Vizio"
        case "A16": return "Kayden Home"
        case "PS4": return "nexHEN"
        case "Network": return "Ward HQ"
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
                         subtitle: "Real control through your mini PC.",
                         theme: theme)
            Button {
                themes.tapSound()
                store.hubAction("lights_status", label: "Lights")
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
                        Text(store.lightsConnected == true ? "Connected" : "Check lights")
                            .font(AxisTokens.uiFont(22, weight: .bold))
                            .foregroundStyle(theme.text)
                        Text(store.lightsMessage)
                            .font(AxisTokens.uiFont(14))
                            .foregroundStyle(theme.secondary)
                            .multilineTextAlignment(.center)
                        Text(store.lightsConnected == true
                             ? "Synced · \(store.hubLatencyMs ?? 0) ms · Brightness \(Int(brightness)) · Ambient \(store.ambientOn == true ? "on" : "off")"
                             : "Tap to check live")
                            .font(AxisTokens.uiFont(12, weight: .bold))
                            .foregroundStyle(store.lightsConnected == true ? Color.green : AxisTokens.blue)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
                .panelCard(theme)
            }
            .buttonStyle(.axisPress)

            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Brightness")
                        .font(AxisTokens.uiFont(16, weight: .semibold))
                        .foregroundStyle(theme.text)
                    Spacer()
                    Text("\(Int(brightness))")
                        .font(AxisTokens.uiFont(16, weight: .semibold))
                        .foregroundStyle(AxisTokens.blue)
                        .contentTransition(.numericText())
                }
                Slider(value: $brightness, in: 0...100, step: 1) { editing in
                    if !editing {
                        lightsOn = brightness > 0
                        store.hubAction("lights_brightness", label: "Brightness",
                                        params: ["value": Int(brightness)])
                    }
                }
                .tint(AxisTokens.blue)
                .onChange(of: brightness) { Haptics.select() }
                Toggle("Lights on", isOn: $lightsOn)
                    .font(AxisTokens.uiFont(15))
                    .foregroundStyle(theme.text)
                    .tint(AxisTokens.blue)
                    .onChange(of: lightsOn) { _, on in
                        store.hubAction("lights_power", label: on ? "Lights on" : "Lights off",
                                        params: ["on": on])
                    }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .panelCard(theme)

            HStack(spacing: 10) {
                sceneChip("Ambient") {
                    lightsOn = true
                    store.hubAction("lights_scene", label: "Ambient",
                                    params: ["scene": "ambient"])
                }
                sceneChip("Calm") {
                    brightness = 35; lightsOn = true
                    store.hubAction("lights_scene", label: "Calm",
                                    params: ["scene": "calm"])
                }
                sceneChip("Focus") {
                    brightness = 80; lightsOn = true
                    store.hubAction("lights_scene", label: "Focus",
                                    params: ["scene": "focus"])
                }
                sceneChip("Off") {
                    lightsOn = false
                    store.hubAction("lights_scene", label: "Off",
                                    params: ["scene": "off"])
                }
            }

            VStack(alignment: .leading, spacing: 12) {
                Text("Color")
                    .font(AxisTokens.uiFont(16, weight: .semibold))
                    .foregroundStyle(theme.text)
                HStack(spacing: 14) {
                    colorSwatch("Deep Red", r: 160, g: 2, b: 0)
                    colorSwatch("Blue", r: 0, g: 90, b: 255)
                    colorSwatch("Warm", r: 255, g: 180, b: 90)
                    colorSwatch("White", r: 255, g: 240, b: 220)
                    Spacer()
                }
                if let ambient = store.ambientOn {
                    Text(ambient ? "Ambient sync is on. It follows the TV picture."
                                 : "Ambient sync is off.")
                        .font(AxisTokens.uiFont(14))
                        .foregroundStyle(theme.secondary)
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .panelCard(theme)
        }
        .padding(.top, 10)
    }

    func colorSwatch(_ title: String, r: Int, g: Int, b: Int) -> some View {
        Button {
            themes.tapSound()
            Haptics.tap()
            lightsOn = true
            store.hubAction("lights_color", label: title,
                            params: ["r": r, "g": g, "b": b, "label": title])
        } label: {
            VStack(spacing: 6) {
                Circle()
                    .fill(Color(red: Double(r) / 255, green: Double(g) / 255,
                                blue: Double(b) / 255))
                    .frame(width: 40, height: 40)
                    .overlay(Circle().stroke(theme.line, lineWidth: 1))
                Text(title)
                    .font(AxisTokens.uiFont(12, weight: .medium))
                    .foregroundStyle(theme.secondary)
            }
        }
        .buttonStyle(.axisPress)
        .accessibilityLabel("Set lights to \(title)")
    }

    func sceneChip(_ title: String, action: @escaping () -> Void) -> some View {
        Button {
            themes.tapSound()
            Haptics.tap()
            action()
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
                         subtitle: "Who is awake at Ward HQ.",
                         theme: theme)
            Button {
                themes.tapSound()
                store.hubAction("radar_status", label: "Radar")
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
                    Text("Check radar")
                        .font(AxisTokens.uiFont(22, weight: .bold))
                        .foregroundStyle(theme.text)
                    Text(store.radarMessage)
                        .font(AxisTokens.uiFont(14))
                        .foregroundStyle(theme.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 22)
                .panelCard(theme)
            }
            .buttonStyle(.axisPress)

            VStack(alignment: .leading, spacing: 8) {
                Text("Presence")
                    .font(AxisTokens.uiFont(16, weight: .semibold))
                    .foregroundStyle(theme.text)
                Text(store.radarMessage)
                    .font(AxisTokens.uiFont(15))
                    .foregroundStyle(theme.secondary)
                Text(store.hubOnline == true ? "Connected · Ward Radar · \(store.hubLatencyMs ?? 0) ms · " + store.updatedText : store.hubReason)
                    .font(AxisTokens.uiFont(12, weight: .bold))
                    .foregroundStyle(store.hubOnline == true ? Color.green : AxisTokens.blue)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .panelCard(theme)

            HStack(spacing: 10) {
                sceneChip("Presence") { store.hubAction("radar_status", label: "Presence") }
                sceneChip("Devices") { store.checkAll() }
                sceneChip("Lights") { store.hubAction("lights_status", label: "Lights") }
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
            addressField("Mini PC address", text: $store.pcAddress, hint: "10.0.0.65")
            addressField("TV address", text: $store.tvAddress, hint: "10.0.0.10")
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
            HStack(spacing: 10) {
                Text("Control")
                    .font(AxisTokens.uiFont(20, weight: .bold))
                    .foregroundStyle(theme.text)
                if store.hubBusy { ProgressView().tint(AxisTokens.blue) }
                Spacer()
                if let online = store.hubOnline {
                    Text(online ? "Hub online" : "Hub offline")
                        .font(AxisTokens.uiFont(13, weight: .semibold))
                        .foregroundStyle(online ? AxisTokens.liveGreen : theme.secondary)
                }
            }
            Text(store.hubCode.isEmpty ? "Add your hub code below. Then every button runs live on your mini PC." : "Real actions through your mini PC. " + store.updatedText + ".")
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
            if let data = store.hubImageData, let image = UIImage(data: data) {
                Button { showScreenshot = true } label: {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(theme.line, lineWidth: 1))
                }
                .buttonStyle(.axisPress)
                .accessibilityLabel("Latest screenshot. Tap to view full screen.")
                .sheet(isPresented: $showScreenshot) {
                    NavigationStack {
                        VStack(spacing: 14) {
                            Image(uiImage: image).resizable().scaledToFit()
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                            Text(store.hubResult).font(AxisTokens.uiFont(14))
                                .foregroundStyle(theme.secondary)
                            Button(store.hubBusy ? "Refreshing..." : "Refresh screenshot") {
                                store.hubAction("pc_screenshot", label: "PC screenshot")
                            }
                            .font(AxisTokens.uiFont(15, weight: .bold))
                            .foregroundStyle(AxisTokens.blue)
                            .disabled(store.hubBusy)
                            Spacer()
                        }
                        .padding(20)
                        .navigationTitle("PC screenshot")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Done") { showScreenshot = false }
                            }
                        }
                    }
                }
            }
            Text("Hub code")
                .font(AxisTokens.uiFont(14, weight: .medium))
                .foregroundStyle(theme.text)
            SecureField("Code you set on the hub", text: $store.hubCode)
                .keyboardType(.numberPad)
                .font(AxisTokens.uiFont(15))
                .foregroundStyle(theme.text)
                .padding(12)
                .background(theme.subtle)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(theme.line, lineWidth: 1))
            Button(store.hubBusy ? "Checking..." : store.hubOnline == true ? "Verified · \(store.hubLatencyMs ?? 0) ms" : "Save and verify") {
                store.hubAction("pc_status", label: "PC status")
            }
            .font(AxisTokens.uiFont(15, weight: .bold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity).padding(.vertical, 13)
            .background(store.hubOnline == true ? Color.green : AxisTokens.blue)
            .clipShape(Capsule())
            .disabled(store.hubBusy || store.hubCode.isEmpty)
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
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 42, height: 42)
                    .background(AxisTokens.blue)
                    .clipShape(Circle())
                Text(title)
                    .font(AxisTokens.uiFont(15, weight: .bold))
                    .foregroundStyle(theme.text)
                if action == "pc_screenshot", let data = store.hubImageData, let img = UIImage(data: data) {
                    Image(uiImage: img).resizable().scaledToFill()
                        .frame(height: 54).clipShape(RoundedRectangle(cornerRadius: 10))
                }
                Text(store.hubBusy ? "Working..." : action == "pc_status" && store.hubLatencyMs != nil ? "Live · \(store.hubLatencyMs!) ms" : "Tap to run live")
                    .font(AxisTokens.uiFont(12))
                    .foregroundStyle(theme.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(theme.line, lineWidth: 1))
        }
        .buttonStyle(.axisPress)
        .disabled(store.hubBusy)
        .opacity(store.hubBusy ? 0.55 : 1)
    }
}
