import SwiftUI
import UIKit

enum DevicesRoute: Hashable { case lights, control, capture, nodes }

struct DevicesView: View {
    @Environment(PanelStore.self) var store
    @Binding var anchor: String
    @State private var route: DevicesRoute?
    @State private var filterText = ""
    @State private var filter = "All"
    @AppStorage("lightsOn") private var lightsOn = true
    @AppStorage("lightsPreset") private var lightsPreset = "Ambient"

    var showTiles: Bool { filter != "Hub" && (filterText.isEmpty || "lights control brief".localizedCaseInsensitiveContains(filterText)) }
    var showScenes: Bool { filter == "All" || filter == "Active" }
    var showDiag: Bool { filter == "All" || filter == "Hub" }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    IceHeader(title: "Devices", subtitle: "Control")
                    HubPill()
                    HStack(spacing: 8) {
                        HStack(spacing: 8) {
                            Image(systemName: "magnifyingglass").foregroundStyle(Ice.secondary)
                            TextField("Filter devices...", text: $filterText).font(.system(size: 14))
                        }
                        .padding(.horizontal, 14).padding(.vertical, 11)
                        .background(Capsule().fill(Ice.card).stroke(Ice.ink.opacity(0.10), lineWidth: 1))
                        ForEach(["All", "Active", "Hub"], id: \.self) { f in
                            Button(f) { filter = f }
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(filter == f ? Ice.blue : Ice.ink)
                                .padding(.horizontal, 13).padding(.vertical, 10)
                                .background(Capsule().fill(Ice.card).stroke(filter == f ? Ice.blue : Ice.ink.opacity(0.12), lineWidth: 1))
                        }
                    }

                    if showTiles {
                        HStack(spacing: 12) {
                            Button { route = .lights } label: {
                                IceCard(dark: lightsOn) {
                                    VStack(alignment: .leading, spacing: 5) {
                                        HStack { Spacer(); Image(systemName: "lightbulb.fill").font(.system(size: 22)).foregroundStyle(.yellow) }
                                        Text("Lights").font(.system(size: 18, weight: .bold)).foregroundStyle(lightsOn ? .white : Ice.ink)
                                        Text("\(lightsPreset) · \(lightsOn ? "On" : "Off")").font(.system(size: 13))
                                            .foregroundStyle(lightsOn ? .white.opacity(0.7) : Ice.secondary)
                                        Text("Sync").font(.system(size: 13, weight: .bold)).foregroundStyle(Ice.ink)
                                            .padding(.horizontal, 14).padding(.vertical, 7)
                                            .background(Capsule().fill(Color.white.opacity(0.9)))
                                            .onTapGesture { store.hubAction("lights_status", label: "Lights") }
                                    }.frame(minHeight: 96, alignment: .bottomLeading)
                                }
                            }.buttonStyle(.plain)
                            Button { route = .control } label: {
                                IceCard {
                                    VStack(alignment: .leading, spacing: 5) {
                                        HStack { Spacer(); Image(systemName: "slider.horizontal.3").font(.system(size: 20)).foregroundStyle(Ice.blue) }
                                        Text("Control").font(.system(size: 18, weight: .bold)).foregroundStyle(Ice.ink)
                                        Text("Daily Actions").font(.system(size: 13)).foregroundStyle(Ice.secondary)
                                        Text("Open").font(.system(size: 13, weight: .bold)).foregroundStyle(Ice.ink)
                                            .padding(.horizontal, 14).padding(.vertical, 7)
                                            .background(Capsule().stroke(Ice.ink.opacity(0.2), lineWidth: 1))
                                    }.frame(minHeight: 96, alignment: .bottomLeading)
                                }
                            }.buttonStyle(.plain)
                        }
                    }

                    if showScenes {
                        IceCard {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("SCENES & ROUTINES").font(.system(size: 12, weight: .bold)).tracking(0.6).foregroundStyle(Ice.secondary)
                                Button {
                                    lightsPreset = "Ambient"; lightsOn = true
                                    store.hubAction("lights_scene", label: "Ambient", params: ["scene": "ambient"])
                                } label: {
                                    HStack(spacing: 14) {
                                        Image(systemName: "lamp.table").font(.system(size: 20)).foregroundStyle(Ice.ink).frame(width: 26)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("Ambient").font(.system(size: 16, weight: .semibold)).foregroundStyle(Ice.ink)
                                            Text("Warm Glow").font(.system(size: 13)).foregroundStyle(Ice.secondary)
                                        }
                                        Spacer()
                                        if lightsPreset == "Ambient" && lightsOn {
                                            Image(systemName: "checkmark.circle.fill").font(.system(size: 22)).foregroundStyle(Ice.blue)
                                        }
                                    }.contentShape(Rectangle())
                                }.buttonStyle(.plain)
                                Divider()
                                HStack(spacing: 14) {
                                    Image(systemName: "lamp.desk").font(.system(size: 20)).foregroundStyle(Ice.ink).frame(width: 26)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Focus").font(.system(size: 16, weight: .semibold)).foregroundStyle(Ice.ink)
                                        Text("Bright Desk").font(.system(size: 13)).foregroundStyle(Ice.secondary)
                                    }
                                    Spacer()
                                    Toggle("", isOn: Binding(
                                        get: { lightsPreset == "Focus" && lightsOn },
                                        set: { on in
                                            if on { lightsPreset = "Focus"; lightsOn = true
                                                store.hubAction("lights_scene", label: "Focus", params: ["scene": "focus"]) }
                                            else { lightsOn = false
                                                store.hubAction("lights_power", label: "Lights Off", params: ["on": false]) }
                                        })).labelsHidden().tint(Ice.blue)
                                }
                            }
                        }
                    }

                    if showDiag {
                        IceCard {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("HUB & DIAGNOSTICS").font(.system(size: 12, weight: .bold)).tracking(0.6).foregroundStyle(Ice.secondary)
                                HStack(spacing: 14) {
                                    Image(systemName: "waveform.path.ecg").font(.system(size: 20)).foregroundStyle(Ice.ink).frame(width: 26)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Ping Hub").font(.system(size: 16, weight: .semibold)).foregroundStyle(Ice.ink)
                                        Text(store.hubOnline == true ? "Live · \(store.hubLatencyMs ?? 0) ms" : store.hubReason)
                                            .font(.system(size: 13)).foregroundStyle(Ice.secondary)
                                    }
                                    Spacer()
                                    Button("Retry") { store.checkAll() }
                                        .font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                                        .padding(.horizontal, 18).padding(.vertical, 9)
                                        .background(Capsule().fill(Ice.blue))
                                }
                                Divider()
                                Button { route = .capture } label: {
                                    HStack(spacing: 14) {
                                        Image(systemName: "camera").font(.system(size: 20)).foregroundStyle(Ice.ink).frame(width: 26)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("Last Capture").font(.system(size: 16, weight: .semibold)).foregroundStyle(Ice.ink)
                                            Text(store.hubImageData == nil ? "Tap To Capture" : "Tap To Open")
                                                .font(.system(size: 13)).foregroundStyle(Ice.secondary)
                                        }
                                        Spacer()
                                        if let data = store.hubImageData, let img = UIImage(data: data) {
                                            Image(uiImage: img).resizable().scaledToFill()
                                                .frame(width: 44, height: 32).clipShape(RoundedRectangle(cornerRadius: 8))
                                        }
                                        Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(Ice.secondary.opacity(0.6))
                                    }.contentShape(Rectangle())
                                }.buttonStyle(.plain)
                                Divider()
                                Button { route = .nodes } label: {
                                    HStack(spacing: 14) {
                                        Image(systemName: "iphone").font(.system(size: 20)).foregroundStyle(Ice.ink).frame(width: 26)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("Nodes").font(.system(size: 16, weight: .semibold)).foregroundStyle(Ice.ink)
                                            Text("iPhone · Online").font(.system(size: 13)).foregroundStyle(Ice.secondary)
                                        }
                                        Spacer()
                                        Circle().fill(Ice.green).frame(width: 10, height: 10)
                                    }.contentShape(Rectangle())
                                }.buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 110)
            }
            .iceScreen()
            .navigationBarHidden(true)
            .navigationDestination(item: $route) { dest in
                switch dest {
                case .lights: LightsPage()
                case .control: ControlPage(openLights: { route = .lights })
                case .capture: CapturePage()
                case .nodes: NodesPage()
                }
            }
            .onAppear {
                if anchor == "lights" || AxisAudit.state == 8 { route = .lights }
                if anchor == "control" || AxisAudit.state == 10 { route = .control }
                anchor = ""
            }
        }
    }
}

struct LightsPage: View {
    @Environment(PanelStore.self) var store
    @Environment(\.dismiss) var dismiss
    @AppStorage("lightsOn") private var lightsOn = true
    @AppStorage("lightsPreset") private var lightsPreset = "Ambient"
    @AppStorage("lightsBrightness") private var brightness: Double = 55
    @State private var detail: String?

    func preset(_ name: String, _ scene: String) {
        lightsPreset = name; lightsOn = scene != "off"
        if name == "Night" { store.hubAction("lights_brightness", label: "Night", params: ["value": 15]) }
        else { store.hubAction("lights_scene", label: name, params: ["scene": scene]) }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                IceHeader(title: "Lights", subtitle: "Control", backTitle: "Devices") { dismiss() }
                HubPill()
                IceCard(dark: lightsOn) {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(spacing: 12) {
                            Image(systemName: "lightbulb.fill").font(.system(size: 24)).foregroundStyle(.yellow)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Lights · \(lightsOn ? "On" : "Off")").font(.system(size: 18, weight: .bold))
                                    .foregroundStyle(lightsOn ? .white : Ice.ink)
                                Text("\(lightsPreset) · \(lightsOn ? "Active" : "Standby")").font(.system(size: 13))
                                    .foregroundStyle(lightsOn ? .white.opacity(0.7) : Ice.secondary)
                            }
                            Spacer()
                            Menu {
                                Button("Turn Off") { preset("Off", "off") }
                                Button("Sync Now") { store.hubAction("lights_status", label: "Lights") }
                                Button("Ambient Sync") { preset("Ambient", "ambient") }
                            } label: {
                                Image(systemName: "ellipsis").font(.system(size: 18, weight: .bold))
                                    .foregroundStyle(lightsOn ? .white : Ice.ink)
                            }
                        }
                        HStack(spacing: 10) {
                            Image(systemName: "sun.max").foregroundStyle(lightsOn ? .white.opacity(0.8) : Ice.secondary)
                            Slider(value: $brightness, in: 0...100, step: 1) { editing in
                                if !editing {
                                    lightsOn = brightness > 0
                                    store.hubAction("lights_brightness", label: "Brightness",
                                                    params: ["value": Int(brightness)])
                                }
                            }.tint(.white)
                            Text("\(Int(brightness))").font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(lightsOn ? .white : Ice.ink).frame(width: 30)
                        }
                        Text(store.lightsMessage).font(.system(size: 13))
                            .foregroundStyle(lightsOn ? .white.opacity(0.75) : Ice.secondary).lineLimit(2)
                    }
                }

                Text("PRESETS").font(.system(size: 12, weight: .bold)).tracking(0.6).foregroundStyle(Ice.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    presetTile("Ambient", "Warm Glow", "circle.fill", .orange, "ambient")
                    presetTile("Focus", "Bright White", "lamp.desk", Ice.ink, "focus")
                    presetTile("Night", "Soft Dim", "moon", Ice.ink, "night")
                    presetTile("Off", "Standby", "power", Ice.ink, "off")
                }

                IceCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("COLORS").font(.system(size: 12, weight: .bold)).tracking(0.6).foregroundStyle(Ice.secondary)
                        HStack(spacing: 10) {
                            colorChip("Deep Red", 160, 2, 0, Color(red: 160/255, green: 2/255, blue: 0))
                            colorChip("Blue", 0, 80, 255, Ice.blue)
                            colorChip("Warm", 255, 180, 90, .orange)
                            colorChip("White", 255, 255, 255, Color(white: 0.92))
                        }
                    }
                }

                IceCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("SCHEDULE & SYNC").font(.system(size: 12, weight: .bold)).tracking(0.6).foregroundStyle(Ice.secondary)
                        IceRow(icon: "arrow.triangle.2.circlepath", title: "Sync Hub", subtitle: store.ambientOn == true ? "Ambient Sync · On" : "Ready") {
                            store.hubAction("lights_status", label: "Lights")
                        }
                        Divider()
                        IceRow(icon: "slider.horizontal.3", title: "Ambient Sync", subtitle: store.ambientOn == true ? "On · Tap To Stop" : "Off · Tap To Start") {
                            if store.ambientOn == true { preset("Calm", "calm") } else { preset("Ambient", "ambient") }
                        }
                    }
                }
            }
            .padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 110)
        }
        .iceScreen()
        .navigationBarBackButtonHidden(true)
        .onAppear { store.hubAction("lights_status", label: "Lights") }
    }

    func presetTile(_ name: String, _ sub: String, _ icon: String, _ color: Color, _ scene: String) -> some View {
        let selected = lightsPreset == name && (name == "Off" ? !lightsOn : lightsOn)
        return Button { preset(name, scene) } label: {
            HStack(spacing: 10) {
                Image(systemName: icon).font(.system(size: 18)).foregroundStyle(color)
                VStack(alignment: .leading, spacing: 2) {
                    Text(name).font(.system(size: 16, weight: .bold)).foregroundStyle(Ice.ink)
                    Text(sub).font(.system(size: 12)).foregroundStyle(Ice.secondary)
                }
                Spacer()
                if selected { Image(systemName: "checkmark.circle.fill").foregroundStyle(Ice.blue) }
                else { Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundStyle(Ice.secondary.opacity(0.6)) }
            }
            .padding(14).frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Ice.card)
                .stroke(selected ? Ice.blue : Color.clear, lineWidth: 1.5)
                .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 3))
        }.buttonStyle(.plain)
    }

    func colorChip(_ name: String, _ r: Int, _ g: Int, _ b: Int, _ color: Color) -> some View {
        Button {
            lightsOn = true; lightsPreset = name
            store.hubAction("lights_color", label: name, params: ["r": r, "g": g, "b": b, "label": name])
        } label: {
            VStack(spacing: 6) {
                Circle().fill(color).frame(width: 34, height: 34)
                    .overlay(Circle().stroke(Ice.ink.opacity(0.12), lineWidth: 1))
                Text(name).font(.system(size: 11, weight: .semibold)).foregroundStyle(Ice.ink)
            }.frame(maxWidth: .infinity)
        }.buttonStyle(.plain)
    }
}

struct ControlPage: View {
    @Environment(PanelStore.self) var store
    @Environment(\.dismiss) var dismiss
    var openLights: () -> Void
    @State private var sheet: String?
    @AppStorage("lightsOn") private var lightsOn = true
    @AppStorage("lightsPreset") private var lightsPreset = "Ambient"

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                IceHeader(title: "Control", subtitle: "Daily Actions", backTitle: "Devices") { dismiss() }
                HubPill()
                IceCard {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 14) {
                            Image(systemName: "lightbulb.fill").font(.system(size: 26)).foregroundStyle(.yellow)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Lights").font(.system(size: 19, weight: .bold)).foregroundStyle(Ice.ink)
                                Text("\(lightsPreset) · \(lightsOn ? "On" : "Off")").font(.system(size: 13)).foregroundStyle(Ice.secondary)
                            }
                        }
                        HStack(spacing: 8) {
                            IceChip(title: "Ambient", selected: lightsPreset == "Ambient" && lightsOn) {
                                lightsPreset = "Ambient"; lightsOn = true
                                store.hubAction("lights_scene", label: "Ambient", params: ["scene": "ambient"])
                            }
                            IceChip(title: "Night", selected: lightsPreset == "Night") {
                                lightsPreset = "Night"; lightsOn = true
                                store.hubAction("lights_brightness", label: "Night", params: ["value": 15])
                            }
                            IceChip(title: "Sync") { store.hubAction("lights_status", label: "Lights") }
                        }
                    }
                }
                HStack(spacing: 12) {
                    IceCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Image(systemName: "checkmark.circle.fill").font(.system(size: 26)).foregroundStyle(Ice.blue)
                            Text("Next Move").font(.system(size: 17, weight: .bold)).foregroundStyle(Ice.ink)
                            HStack {
                                Text(store.nextMove.hasPrefix("Tap to set") ? "Tap To Set" : store.nextMove)
                                    .font(.system(size: 13)).foregroundStyle(Ice.secondary).lineLimit(1)
                                Spacer()
                                Button("Set") { sheet = "next" }
                                    .font(.system(size: 13, weight: .bold)).foregroundStyle(Ice.ink)
                                    .padding(.horizontal, 14).padding(.vertical, 7)
                                    .background(Capsule().stroke(Ice.ink.opacity(0.2), lineWidth: 1))
                            }
                        }
                    }
                    IceCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Image(systemName: "heart.fill").font(.system(size: 24)).foregroundStyle(Ice.blue)
                            Text("Body").font(.system(size: 17, weight: .bold)).foregroundStyle(Ice.ink)
                            HStack {
                                Text("Pushups · \(store.pushupsToday)").font(.system(size: 13)).foregroundStyle(Ice.secondary)
                                Spacer()
                                Button("+10") { store.pushupsToday += 10; Haptics.tap() }
                                    .font(.system(size: 13, weight: .bold)).foregroundStyle(.white)
                                    .padding(.horizontal, 14).padding(.vertical, 7)
                                    .background(Capsule().fill(Ice.blue))
                            }
                        }
                    }
                }
                IceCard {
                    VStack(alignment: .leading, spacing: 12) {
                        IceRow(icon: "briefcase", title: "Job & Money", subtitle: "Shift & Log") { sheet = "job" }
                        Divider()
                        IceRow(icon: "car", title: "Car", subtitle: "Cruze Checks") { sheet = "car" }
                        Divider()
                        IceRow(icon: "doc.text.magnifyingglass", title: "Brief & Today", subtitle: "Ask Axis") { sheet = "brief" }
                        Divider()
                        IceRow(icon: "lightbulb", title: "Lights Detail", subtitle: "Presets & Sync") { openLights() }
                    }
                }
                IceCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("HUB CODE").font(.system(size: 12, weight: .bold)).tracking(0.6).foregroundStyle(Ice.secondary)
                        SecureField("Hub Code", text: Binding(get: { store.hubCode }, set: { store.hubCode = $0 }))
                            .keyboardType(.numberPad).font(.system(size: 16))
                            .padding(14).background(RoundedRectangle(cornerRadius: 14).fill(Ice.canvas))
                        Button(store.hubBusy ? "Checking..." : store.hubOnline == true ? "Verified · \(store.hubLatencyMs ?? 0) ms" : "Save And Verify") {
                            store.hubAction("pc_status", label: "PC Status")
                        }
                        .font(.system(size: 16, weight: .bold)).foregroundStyle(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 16).fill(store.hubOnline == true ? Ice.green : Ice.blue))
                        .disabled(store.hubBusy || store.hubCode.isEmpty)
                        Text(store.hubResult).font(.system(size: 13)).foregroundStyle(Ice.secondary).lineLimit(3)
                    }
                }
            }
            .padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 110)
        }
        .iceScreen()
        .navigationBarBackButtonHidden(true)
        .sheet(item: Binding(get: { sheet.map { SheetID(id: $0) } }, set: { sheet = $0?.id })) { s in
            switch s.id {
            case "next": NextMoveSheet()
            case "job": LogSheet(title: "Job & Money", storageKey: "jobEntries",
                                 noteBinding: Binding(get: { store.moneyNote }, set: { store.moneyNote = $0 }))
            case "car": LogSheet(title: "Car · Cruze", storageKey: "carEntries",
                                 noteBinding: Binding(get: { store.cruzeNote }, set: { store.cruzeNote = $0 }))
            default:
                NavigationStack {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Brief & Today").font(.system(size: 22, weight: .bold))
                        Text("Next Move: \(store.nextMove)").font(.system(size: 15))
                        Text("Pushups Today: \(store.pushupsToday) Of \(store.pushupGoal)").font(.system(size: 15))
                        Text(store.hubResult).font(.system(size: 15)).foregroundStyle(Ice.secondary)
                        Spacer()
                    }.padding(20).navigationTitle("Brief & Today")
                }.presentationDetents([.medium])
            }
        }
    }
}

struct SheetID: Identifiable { var id: String }

struct CapturePage: View {
    @Environment(PanelStore.self) var store
    @Environment(\.dismiss) var dismiss
    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                IceHeader(title: "Last Capture", subtitle: "PC Screen", backTitle: "Devices") { dismiss() }
                HubPill()
                IceCard {
                    VStack(alignment: .leading, spacing: 12) {
                        if let data = store.hubImageData, let img = UIImage(data: data) {
                            Image(uiImage: img).resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 14))
                        } else {
                            Text("No Capture Yet").font(.system(size: 16, weight: .semibold)).foregroundStyle(Ice.secondary)
                        }
                        Button(store.hubBusy ? "Capturing..." : "Capture Now") {
                            store.hubAction("pc_screenshot", label: "PC Screenshot")
                        }
                        .font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 13)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Ice.blue))
                        .disabled(store.hubBusy)
                        Text(store.hubResult).font(.system(size: 13)).foregroundStyle(Ice.secondary)
                    }
                }
            }.padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 110)
        }.iceScreen().navigationBarBackButtonHidden(true)
    }
}

struct NodesPage: View {
    @Environment(PanelStore.self) var store
    @Environment(\.dismiss) var dismiss
    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                IceHeader(title: "Nodes", subtitle: "Live Checks", backTitle: "Devices") { dismiss() }
                HubPill()
                IceCard {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(Array(store.devices.enumerated()), id: \.offset) { i, device in
                            if i > 0 { Divider() }
                            Button { store.check(device) } label: {
                                HStack(spacing: 14) {
                                    Image(systemName: device.icon).font(.system(size: 19)).foregroundStyle(Ice.blue).frame(width: 26)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(device.name).font(.system(size: 16, weight: .semibold)).foregroundStyle(Ice.ink)
                                        Text(device.detail).font(.system(size: 13)).foregroundStyle(Ice.secondary).lineLimit(1)
                                    }
                                    Spacer()
                                    Text(store.state(for: device).label).font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(store.state(for: device) == .online ? Ice.green : Ice.secondary)
                                }.contentShape(Rectangle())
                            }.buttonStyle(.plain)
                        }
                    }
                }
                Button("Check All") { store.checkAll() }
                    .font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(RoundedRectangle(cornerRadius: 16).fill(Ice.blue))
            }.padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 110)
        }.iceScreen().navigationBarBackButtonHidden(true)
    }
}
