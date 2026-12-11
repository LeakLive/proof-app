import SwiftUI

struct HomeView: View {
    @Environment(ThemeStore.self) var themes
    @Environment(PanelStore.self) var store
    @State private var editingNextMove = false
    @State private var draftNextMove = ""

    var theme: PanelTheme { themes.theme }

    var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 12 { return "Good morning, Kayden" }
        if hour < 18 { return "Good afternoon, Kayden" }
        return "Good evening, Kayden"
    }

    var onlineCount: Int {
        store.devices.filter { store.state(for: $0) == .online }.count
    }

    // Subtle, professional muted palette. Color as a whisper, never a shout.
    func mutedTint(_ name: String) -> Color {
        switch name {
        case "Mini PC": return Color(red: 0.62, green: 0.70, blue: 0.80)
        case "A16": return Color(red: 0.70, green: 0.76, blue: 0.68)
        case "iPhone": return Color(red: 0.78, green: 0.72, blue: 0.82)
        case "PS4": return Color(red: 0.66, green: 0.72, blue: 0.78)
        case "TV": return Color(red: 0.68, green: 0.78, blue: 0.76)
        default: return Color(red: 0.74, green: 0.70, blue: 0.80)
        }
    }

    var body: some View {
        ZStack {
            PanelBackground(theme: theme)
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    header
                    nextMoveHero
                    bentoDevices
                    pushupTile
                    HStack(spacing: 12) {
                        lifeTile(icon: "briefcase.fill", title: "Money and Jobs",
                                 detail: store.moneyNote.isEmpty ? "Add a note in Life" : store.moneyNote,
                                 tint: Color(red: 0.82, green: 0.76, blue: 0.60))
                        lifeTile(icon: "car.fill", title: "Cruze",
                                 detail: store.cruzeNote.isEmpty ? "Add a note in Life" : store.cruzeNote,
                                 tint: Color(red: 0.80, green: 0.68, blue: 0.66))
                    }
                    Button {
                        themes.tapSound()
                        store.checkAll()
                    } label: {
                        Label("Check devices again", systemImage: "arrow.clockwise")
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundStyle(theme.accent)
                            .frame(maxWidth: .infinity)
                            .padding(14)
                            .panelCard(theme)
                    }
                    .buttonStyle(.plain)
                }
                .padding(16)
            }
            .refreshable { store.checkAll() }
        }
        .alert("Next Move", isPresented: $editingNextMove) {
            TextField("One clear move", text: $draftNextMove)
            Button("Save") { store.nextMove = draftNextMove }
            Button("Cancel", role: .cancel) { }
        }
    }

    var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 3) {
                Text("AXIS")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .tracking(3)
                    .foregroundStyle(theme.secondary)
                Text(greeting)
                    .font(.system(size: 24, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.text)
                Text(Date(), style: .date)
                    .font(.system(size: 13, design: .rounded))
                    .foregroundStyle(theme.secondary)
            }
            Spacer()
            VStack(spacing: 2) {
                Text("\(onlineCount)/\(store.devices.count)")
                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.text)
                    .contentTransition(.numericText())
                Text("online")
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(theme.secondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .panelCard(theme)
            .accessibilityLabel("\(onlineCount) of \(store.devices.count) devices online")
        }
    }

    var nextMoveHero: some View {
        Button {
            draftNextMove = store.nextMove
            editingNextMove = true
        } label: {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("NEXT MOVE")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .tracking(2)
                        .foregroundStyle(.white.opacity(0.85))
                    Text(store.nextMove)
                        .font(.system(size: 19, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "arrow.right.circle.fill")
                    .font(.system(size: 30))
                    .foregroundStyle(.white.opacity(0.9))
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: max(theme.radius, 22))
                    .fill(LinearGradient(
                        colors: [theme.accent, theme.accent.opacity(0.72)],
                        startPoint: .topLeading, endPoint: .bottomTrailing))
                    .shadow(color: theme.accent.opacity(0.35), radius: 16, y: 8)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Next move: \(store.nextMove). Tap to edit.")
    }

    var bentoDevices: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("DEVICES")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .tracking(2)
                .foregroundStyle(theme.secondary)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(store.devices) { device in
                    deviceTile(device)
                }
            }
        }
    }

    func deviceTile(_ device: DeviceItem) -> some View {
        let state = store.state(for: device)
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: device.icon)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(theme.family.isDark ? .white : .black.opacity(0.75))
                    .frame(width: 34, height: 34)
                    .background(mutedTint(device.name).opacity(theme.family.isDark ? 0.35 : 0.45))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                Spacer()
                Circle().fill(state.color).frame(width: 8, height: 8)
            }
            Text(device.name)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(theme.text)
            Text("\(state.label) - \(device.detail)")
                .font(.system(size: 11, design: .rounded))
                .foregroundStyle(theme.secondary)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .panelCard(theme)
        .shadow(color: .black.opacity(theme.family.isDark ? 0 : 0.05), radius: 10, y: 4)
        .onTapGesture { themes.tapSound(); store.check(device) }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(device.name), \(state.label), \(device.detail). Tap to check again.")
    }

    var pushupTile: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(theme.line, lineWidth: 7)
                Circle()
                    .trim(from: 0, to: min(Double(store.pushupsToday) / Double(max(store.pushupGoal, 1)), 1))
                    .stroke(theme.accent, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(duration: 0.5), value: store.pushupsToday)
                Text("\(store.pushupsToday)")
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.text)
                    .contentTransition(.numericText())
            }
            .frame(width: 62, height: 62)
            VStack(alignment: .leading, spacing: 3) {
                Text("Body and Pushups")
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.text)
                Text("Today \(store.pushupsToday) of \(store.pushupGoal)")
                    .font(.system(size: 13, design: .rounded))
                    .foregroundStyle(theme.secondary)
            }
            Spacer()
            Button("+10") {
                themes.tapSound()
                store.pushupsToday += 10
            }
            .font(.system(size: 14, weight: .semibold, design: .rounded))
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .background(theme.accent)
            .clipShape(Capsule())
        }
        .padding(16)
        .panelCard(theme)
        .shadow(color: .black.opacity(theme.family.isDark ? 0 : 0.05), radius: 10, y: 4)
    }

    func lifeTile(icon: String, title: String, detail: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(theme.family.isDark ? .white : .black.opacity(0.75))
                .frame(width: 34, height: 34)
                .background(tint.opacity(theme.family.isDark ? 0.35 : 0.45))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            Text(title)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(theme.text)
            Text(detail)
                .font(.system(size: 11, design: .rounded))
                .foregroundStyle(theme.secondary)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .panelCard(theme)
        .shadow(color: .black.opacity(theme.family.isDark ? 0 : 0.05), radius: 10, y: 4)
    }
}
