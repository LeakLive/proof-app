import SwiftUI

// Life, Clean Ice mockup layout: AXIS header, white Next Move card,
// 2x2 stat cards, Notes card, then pushup controls and note fields.
struct LifeView: View {
    @Environment(ThemeStore.self) var themes
    @Environment(PanelStore.self) var store
    var theme: PanelTheme { themes.theme }
    @State private var editingNextMove = false
    @State private var focusOn = false
    @State private var focusStart: Date?
    @State private var draftNextMove = ""

    var body: some View {
        ZStack {
            PanelBackground(theme: theme)
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ScreenHeader(title: "Life",
                                 subtitle: "One move at a time.",
                                 theme: theme)
                    nextMoveCard
                    Button {
                        focusOn.toggle()
                        focusStart = focusOn ? Date() : nil
                        Haptics.tap()
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Focus").font(AxisTokens.uiFont(17, weight: .bold)).foregroundStyle(theme.text)
                                Text(focusOn ? "On · Tap to stop" : "Ready · Tap to start")
                                    .font(AxisTokens.uiFont(14)).foregroundStyle(theme.secondary)
                            }
                            Spacer()
                            Image(systemName: focusOn ? "pause.fill" : "play.fill")
                                .foregroundStyle(.white).padding(12)
                                .background(AxisTokens.blue).clipShape(Circle())
                        }
                        .padding(18).panelCard(theme)
                    }
                    .buttonStyle(.axisPress)
                    statGrid
                    pushupControls
                    notesCard
                    weekBars
                    noteCard(title: "Money and Jobs",
                             text: Binding(get: { store.moneyNote }, set: { store.moneyNote = $0 }),
                             hint: "Applications, replies, money notes")
                    noteCard(title: "Cruze",
                             text: Binding(get: { store.cruzeNote }, set: { store.cruzeNote = $0 }),
                             hint: "Oil, coolant, parts, next fix")
                    Color.clear.frame(height: 84)
                }
                .padding(.horizontal, 20)
                .padding(.top, 14)
            }
        }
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

    var nextMoveCard: some View {
        Button {
            draftNextMove = store.nextMove
            editingNextMove = true
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                Text("NEXT MOVE")
                    .font(AxisTokens.uiFont(12, weight: .semibold))
                    .tracking(0.5)
                    .foregroundStyle(AxisTokens.blue)
                Text(store.nextMove)
                    .font(AxisTokens.uiFont(30, weight: .bold))
                    .tracking(-0.3)
                    .foregroundStyle(theme.text)
                    .multilineTextAlignment(.leading)
                Text("One move. Keeps your word.")
                    .font(AxisTokens.uiFont(15))
                    .foregroundStyle(theme.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .panelCard(theme)
        }
        .buttonStyle(.axisPress)
    }

    var statGrid: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                statCard(value: "\(store.pushupsToday)", label: "Pushups today")
                statCard(value: "\(store.pushupGoal)", label: "Daily goal")
            }
            HStack(spacing: 12) {
                statCard(value: "483", label: "Pushups total")
                statCard(value: "100", label: "Squats total")
            }
        }
    }

    func statCard(value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(AxisTokens.uiFont(36, weight: .bold))
                .tracking(-0.5)
                .foregroundStyle(theme.text)
                .contentTransition(.numericText())
            Text(label)
                .font(AxisTokens.uiFont(14))
                .foregroundStyle(theme.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 72, alignment: .topLeading)
        .padding(18)
        .panelCard(theme)
    }

    var notesCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Notes")
                .font(AxisTokens.uiFont(17, weight: .bold))
                .foregroundStyle(theme.text)
            Text("Saved on your phone. Money, jobs, and Cruze notes are below.")
                .font(AxisTokens.uiFont(15))
                .foregroundStyle(theme.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .panelCard(theme)
    }

    var pushupControls: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Pushups")
                .font(AxisTokens.uiFont(17, weight: .bold))
                .foregroundStyle(theme.text)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(theme.line)
                    Capsule().fill(AxisTokens.blue)
                        .frame(width: geo.size.width * min(Double(store.pushupsToday) / Double(max(store.pushupGoal, 1)), 1))
                }
            }
            .frame(height: 6)
            .animation(AxisTokens.spring, value: store.pushupsToday)
            HStack(spacing: 10) {
                ForEach([1, 5, 10, 25], id: \.self) { amount in
                    Button("+\(amount)") {
                        themes.tapSound()
                        Haptics.tap()
                        store.pushupsToday += amount
                    }
                    .font(AxisTokens.uiFont(15, weight: .semibold))
                    .foregroundStyle(AxisTokens.blue)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background(AxisTokens.blue.opacity(0.10))
                    .clipShape(Capsule())
                }
            }
            HStack(spacing: 10) {
                Button("Undo 10") {
                    themes.tapSound()
                    store.pushupsToday = max(0, store.pushupsToday - 10)
                }
                .font(AxisTokens.uiFont(14, weight: .semibold))
                .foregroundStyle(theme.secondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(theme.subtle)
                .clipShape(Capsule())
                Button("Reset today") {
                    themes.tapSound()
                    store.pushupsToday = 0
                }
                .font(AxisTokens.uiFont(14, weight: .semibold))
                .foregroundStyle(theme.secondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(theme.subtle)
                .clipShape(Capsule())
            }
            HStack {
                Text("Daily goal")
                    .font(AxisTokens.uiFont(15))
                    .foregroundStyle(theme.secondary)
                Spacer()
                Stepper("\(store.pushupGoal)", value: Binding(
                    get: { store.pushupGoal },
                    set: { store.pushupGoal = $0 }), in: 10...300, step: 10)
                    .font(AxisTokens.uiFont(15))
                    .foregroundStyle(theme.text)
                    .fixedSize()
            }
        }
        .padding(18)
        .panelCard(theme)
    }

    var weekBars: some View {
        let history = Array(store.pushupHistory.reversed())
        let days: [(label: String, count: Int)] = history.map { (String($0.0.suffix(5)), $0.1) } + [("Today", store.pushupsToday)]
        let peak = max(days.map(\.count).max() ?? 1, 1)
        return VStack(alignment: .leading, spacing: 12) {
            Text("Last 7 days")
                .font(AxisTokens.uiFont(17, weight: .bold))
                .foregroundStyle(theme.text)
            if history.isEmpty {
                Text("Log pushups to build your week.")
                    .font(AxisTokens.uiFont(14))
                    .foregroundStyle(theme.secondary)
            }
            HStack(alignment: .bottom, spacing: 10) {
                ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                    VStack(spacing: 6) {
                        Text("\(day.count)")
                            .font(AxisTokens.uiFont(12, weight: .medium))
                            .foregroundStyle(theme.secondary)
                        RoundedRectangle(cornerRadius: 5)
                            .fill(day.count > 0 ? AxisTokens.blue : theme.line)
                            .frame(height: max(6, 64 * Double(day.count) / Double(peak)))
                        Text(day.label)
                            .font(AxisTokens.uiFont(12))
                            .foregroundStyle(theme.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 104, alignment: .bottom)
        }
        .padding(18)
        .panelCard(theme)
    }

    func noteCard(title: String, text: Binding<String>, hint: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(AxisTokens.uiFont(17, weight: .bold))
                .foregroundStyle(theme.text)
            TextField(hint, text: text, axis: .vertical)
                .font(AxisTokens.uiFont(15))
                .foregroundStyle(theme.text)
                .lineLimit(2...4)
                .padding(12)
                .background(theme.subtle)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(theme.line, lineWidth: 1))
        }
        .padding(18)
        .panelCard(theme)
    }
}
