import SwiftUI
import UIKit

// Axis Home, Clean Ice mockup layout: AXIS + date, two-line greeting,
// bento focal card with Lights/Radar, blue Next Move band, three stat
// cards, grouped Devices card, slim dock.
struct HomeView: View {
    @Environment(ThemeStore.self) var themes
    @Environment(PanelStore.self) var store
    @Binding var tab: Int
    @Binding var devicesAnchor: String
    @State private var editingNextMove = false
    @State private var draftNextMove = ""
    @State private var activityFilter = "All"
    @State private var selectedActivity: String?
    var theme: PanelTheme { themes.theme }

    var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 12 { return "Good morning," }
        if hour < 18 { return "Good afternoon," }
        return "Good evening,"
    }

    var dateText: String {
        let f = DateFormatter()
        f.dateFormat = "EEE, MMM d"
        return f.string(from: Date())
    }

    var body: some View {
        ZStack {
            PanelBackground(theme: theme)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    masthead
                    liveBar
                    bento
                    nextMoveBand
                    statCards
                    devicesCard
                    activityCard
                    lifeRows
                    Color.clear.frame(height: 84)
                }
                .padding(.horizontal, 20)
                .padding(.top, 14)
            }
            .refreshable { store.checkAll() }
        }
        .onAppear { if AxisAudit.state == 6 { draftNextMove = store.nextMove; editingNextMove = true } }
        .sheet(isPresented: $editingNextMove) {
            NavigationStack {
                Form {
                    Section("Next Move") {
                        TextField("One clear move", text: $draftNextMove)
                    }
                }
                .navigationTitle("Next Move")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { editingNextMove = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            store.nextMove = draftNextMove
                            Haptics.success()
                            editingNextMove = false
                        }
                    }
                }
            }
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
    }

    var liveBar: some View {
        HStack(spacing: 8) {
            Circle().fill(store.hubOnline == true ? AxisTokens.liveGreen : theme.secondary)
                .frame(width: 9, height: 9)
            Text(store.hubCode.isEmpty ? "Add your hub code in Control to connect everything" :
                 store.hubOnline == true ? "Live. Hub answered in \(store.hubLatencyMs ?? 0) ms." : store.hubReason + ". Checking again soon.")
                .font(AxisTokens.uiFont(13, weight: .semibold))
                .foregroundStyle(theme.text)
            Spacer()
            if store.hubOnline != true {
                Button(store.hubCode.isEmpty ? "Add code" : "Retry") {
                    if store.hubCode.isEmpty {
                        devicesAnchor = "control"; tab = 1
                    } else {
                        store.checkAll()
                    }
                }
                .font(AxisTokens.uiFont(12, weight: .bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 12).padding(.vertical, 7)
                .background(AxisTokens.blue).clipShape(Capsule())
            }
            Text(store.updatedText)
                .font(AxisTokens.uiFont(12))
                .foregroundStyle(theme.secondary)
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .panelCard(theme)
    }

    var activityCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Activity")
                .font(AxisTokens.uiFont(17, weight: .bold))
                .foregroundStyle(theme.text)
            HStack(spacing: 8) {
                ForEach(["All", "Lights", "Radar", "Hub"], id: \.self) { f in
                    Button(f) { activityFilter = f }
                        .font(AxisTokens.uiFont(12, weight: .bold))
                        .foregroundStyle(activityFilter == f ? .white : theme.secondary)
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(activityFilter == f ? AxisTokens.blue : theme.subtle)
                        .clipShape(Capsule())
                }
            }
            let shown = store.activity.filter { activityFilter == "All" || $0.localizedCaseInsensitiveContains(activityFilter) || (activityFilter == "Hub" && $0.localizedCaseInsensitiveContains("Mini PC")) }
            if shown.isEmpty {
                Text("Tap Lights, Radar, or Control. What happens shows here.")
                    .font(AxisTokens.uiFont(14)).foregroundStyle(theme.secondary)
            } else {
                ForEach(Array(shown.prefix(4).enumerated()), id: \.offset) { _, line in
                    Button { selectedActivity = line } label: {
                        HStack {
                            Text(line).font(AxisTokens.uiFont(13)).foregroundStyle(theme.secondary)
                                .lineLimit(2).multilineTextAlignment(.leading)
                            Spacer()
                            Image(systemName: "chevron.right").font(.system(size: 11, weight: .bold))
                                .foregroundStyle(theme.secondary)
                        }
                    }
                    .buttonStyle(.axisPress)
                }
            }
        }
        .padding(18).frame(maxWidth: .infinity, alignment: .leading).panelCard(theme)
        .sheet(item: Binding(get: { selectedActivity.map { ActivityItem(text: $0) } },
                             set: { selectedActivity = $0?.text })) { item in
            VStack(alignment: .leading, spacing: 12) {
                Text("Activity").font(AxisTokens.uiFont(22, weight: .bold))
                Text(item.text).font(AxisTokens.uiFont(16)).foregroundStyle(theme.secondary)
                Spacer()
            }
            .padding(24).frame(maxWidth: .infinity, alignment: .leading)
            .presentationDetents([.medium])
        }
    }

    var masthead: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("AXIS")
                    .font(AxisTokens.uiFont(13, weight: .semibold))
                    .tracking(1)
                    .foregroundStyle(theme.secondary)
                Spacer()
                Text(dateText)
                    .font(AxisTokens.uiFont(14))
                    .foregroundStyle(theme.secondary)
            }
            VStack(alignment: .leading, spacing: 0) {
                Text(greeting)
                    .font(AxisTokens.uiFont(38, weight: .bold))
                    .tracking(-0.5)
                    .foregroundStyle(theme.text)
                Text("Kayden")
                    .font(AxisTokens.uiFont(38, weight: .bold))
                    .tracking(-0.5)
                    .foregroundStyle(AxisTokens.blue)
            }
        }
    }

    var pcOnline: Bool {
        guard let pc = store.devices.first(where: { $0.name == "Mini PC" }) else { return false }
        return store.state(for: pc) == .online
    }

    var bento: some View {
        HStack(alignment: .top, spacing: 12) {
            Button {
                themes.tapSound()
                Haptics.select()
                withAnimation(AxisTokens.spring) { tab = 2 }
            } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 7) {
                    Circle().fill(pcOnline ? AxisTokens.liveGreen : theme.secondary.opacity(0.4))
                        .frame(width: 9, height: 9)
                    Text("AXIS BRAIN")
                        .font(AxisTokens.uiFont(12, weight: .semibold))
                        .tracking(0.5)
                        .foregroundStyle(theme.secondary)
                }
                Text(pcOnline ? "Ready on your mini PC" : "Tap to ask Axis")
                    .font(AxisTokens.uiFont(26, weight: .bold))
                    .tracking(-0.3)
                    .foregroundStyle(theme.text)
                Text(pcOnline ? "Local and private" : "Checks your mini PC live")
                    .font(AxisTokens.uiFont(15, weight: .semibold))
                    .foregroundStyle(AxisTokens.blue)
            }
            .frame(maxWidth: .infinity, minHeight: 164, alignment: .topLeading)
            .padding(18)
            .panelCard(theme)
            }
            .buttonStyle(.axisPress)
            .accessibilityLabel("Axis Brain. Tap to open AI.")

            VStack(spacing: 12) {
                Button {
                    themes.tapSound()
                    Haptics.select()
                    devicesAnchor = "lights"
                    withAnimation(AxisTokens.spring) { tab = 1 }
                    store.hubAction("lights_status", label: "Lights")
                } label: {
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 8) {
                            Image(systemName: "lightbulb")
                                .font(.system(size: 19, weight: .medium))
                                .foregroundStyle(Color(red: 1, green: 0.8, blue: 0))
                            Text("Lights")
                                .font(AxisTokens.uiFont(18, weight: .bold))
                                .foregroundStyle(.white)
                        }
                        Text(store.lightsConnected == true ? "Connected" : "Tap to control")
                            .font(AxisTokens.uiFont(13))
                            .foregroundStyle(.white.opacity(0.65))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(AxisTokens.charcoal)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                }
                .buttonStyle(.axisPress)

                Button {
                    themes.tapSound()
                    Haptics.select()
                    devicesAnchor = "control"
                    withAnimation(AxisTokens.spring) { tab = 1 }
                    store.hubAction("pc_screenshot", label: "PC screenshot")
                } label: {
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 8) {
                            Image(systemName: "desktopcomputer")
                                .font(.system(size: 18, weight: .medium))
                                .foregroundStyle(AxisTokens.indigo)
                            Text("PC")
                                .font(AxisTokens.uiFont(18, weight: .bold))
                                .foregroundStyle(theme.text)
                        }
                        Text("Screenshot · Live")
                            .font(AxisTokens.uiFont(13))
                            .foregroundStyle(theme.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .panelCard(theme)
                }
                .buttonStyle(.axisPress)
            }
            .frame(width: 132)
        }
    }

    var nextMoveBand: some View {
        Button {
            draftNextMove = store.nextMove
            editingNextMove = true
        } label: {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("NEXT MOVE")
                        .font(AxisTokens.uiFont(12, weight: .semibold))
                        .tracking(0.5)
                        .foregroundStyle(.white.opacity(0.8))
                    Text(store.nextMove)
                        .font(AxisTokens.uiFont(20, weight: .bold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AxisTokens.blue)
            .clipShape(RoundedRectangle(cornerRadius: 24))
        }
        .buttonStyle(.axisPress)
        .accessibilityLabel("Next move: \(store.nextMove). Tap to edit.")
    }

    var statCards: some View {
        HStack(spacing: 12) {
            Button { store.pushupsToday += 10; Haptics.tap() } label: {
                statCard(value: "\(store.pushupsToday)", label: "Pushups · Log +10")
            }
            .buttonStyle(.axisPress)
            statCard(value: "\(store.pushupGoal)", label: "Daily goal")
            statCard(value: "Hub", label: store.hubOnline == true ? "Online" : store.hubOnline == false ? "No answer" : "Tap Check all")
        }
    }

    func statCard(value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(AxisTokens.uiFont(30, weight: .bold))
                .tracking(-0.5)
                .foregroundStyle(theme.text)
                .contentTransition(.numericText())
            Text(label)
                .font(AxisTokens.uiFont(13))
                .foregroundStyle(theme.secondary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 72, alignment: .topLeading)
        .padding(16)
        .panelCard(theme)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(value)")
    }

    // Mockup order and subtitles, honest live status on the right.
    var homeDevices: [(String, String, String)] {
        [
            ("Mini PC", "desktopcomputer", "Hub + Ollama"),
            ("iPhone", "iphone", "This phone"),
            ("TV", "tv", "Vizio"),
            ("A16", "square.grid.2x2.fill", "Kayden Home"),
        ]
    }

    var devicesCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Devices")
                    .font(AxisTokens.uiFont(22, weight: .bold))
                    .foregroundStyle(theme.text)
                Spacer()
                Button("Check all") {
                    themes.tapSound()
                    store.checkAll()
                }
                .font(AxisTokens.uiFont(14, weight: .semibold))
                .foregroundStyle(AxisTokens.blue)
            }
            .padding(.bottom, 12)

            VStack(spacing: 0) {
                ForEach(Array(homeDevices.enumerated()), id: \.offset) { index, item in
                    let device = store.devices.first(where: { $0.name == item.0 })
                    let state = device.map { store.state(for: $0) } ?? .unknown
                    Button {
                        themes.tapSound()
                        if let device { store.check(device) }
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: item.1)
                                .font(.system(size: 22, weight: .regular))
                                .foregroundStyle(AxisTokens.blue)
                                .frame(width: 34)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.0)
                                    .font(AxisTokens.uiFont(17, weight: .semibold))
                                    .foregroundStyle(theme.text)
                                Text(item.2)
                                    .font(AxisTokens.uiFont(13))
                                    .foregroundStyle(theme.secondary)
                            }
                            Spacer()
                            Text(state == .unknown ? "Check" : state.label)
                                .font(AxisTokens.uiFont(14, weight: .medium))
                                .foregroundStyle(state == .online ? AxisTokens.liveGreen : theme.secondary)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 13)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(item.0), \(state.label). Tap to check.")
                    if index < homeDevices.count - 1 {
                        Divider().overlay(theme.line).padding(.leading, 64)
                    }
                }
            }
            .panelCard(theme)
        }
    }

    var lifeRows: some View {
        VStack(alignment: .leading, spacing: 0) {
            lifeRow(icon: "briefcase", title: "Money and Jobs",
                    detail: store.moneyNote.isEmpty ? "No note yet. Add one in Life." : store.moneyNote)
            Divider().overlay(theme.line)
            lifeRow(icon: "car", title: "Cruze",
                    detail: store.cruzeNote.isEmpty ? "No note yet. Add one in Life." : store.cruzeNote)
            Divider().overlay(theme.line)
            HStack(spacing: 14) {
                Image(systemName: "figure.strengthtraining.traditional")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(AxisTokens.blue)
                    .frame(width: 24)
                Text("Pushups")
                    .font(AxisTokens.uiFont(16, weight: .medium))
                    .foregroundStyle(theme.text)
                Spacer()
                Button("+10") {
                    themes.tapSound()
                    Haptics.tap()
                    withAnimation(AxisTokens.spring) { store.pushupsToday += 10 }
                }
                .font(AxisTokens.uiFont(14, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(AxisTokens.blue)
                .clipShape(Capsule())
            }
            .padding(.vertical, 14)
        }
    }

    func lifeRow(icon: String, title: String, detail: String) -> some View {
        Button {
            themes.tapSound()
            withAnimation(AxisTokens.spring) { tab = 3 }
        } label: {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(AxisTokens.blue)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(AxisTokens.uiFont(16, weight: .medium))
                    .foregroundStyle(theme.text)
                Text(detail)
                    .font(AxisTokens.uiFont(13))
                    .foregroundStyle(theme.secondary)
                    .lineLimit(1)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(theme.secondary)
        }
        .padding(.vertical, 14)
        .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct ActivityItem: Identifiable { let text: String; var id: String { text } }
