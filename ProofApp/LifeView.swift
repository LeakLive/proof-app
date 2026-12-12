import SwiftUI

struct LifeView: View {
    @Environment(ThemeStore.self) var themes
    @Environment(PanelStore.self) var store
    var theme: PanelTheme { themes.theme }

    var body: some View {
        ZStack {
            PanelBackground(theme: theme)
            ScrollView {
                VStack(alignment: .leading, spacing: AxisTokens.space20) {
                    ScreenHeader(title: "Life",
                                 subtitle: "Body, money, Cruze, and the next move.",
                                 theme: theme)
                    pushupHero
                    weekBars
                    noteCard(icon: "briefcase.fill", title: "Money and Jobs",
                             text: Binding(get: { store.moneyNote }, set: { store.moneyNote = $0 }),
                             hint: "Applications, replies, money notes")
                    noteCard(icon: "car.fill", title: "Cruze",
                             text: Binding(get: { store.cruzeNote }, set: { store.cruzeNote = $0 }),
                             hint: "Oil, coolant, parts, next fix")
                }
                .padding(16)
                .padding(.bottom, 140)
            }
        }
    }

    var pushupHero: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("\(store.pushupsToday)")
                    .font(AxisTokens.serifFont(56, weight: .semibold))
                    .tracking(-1)
                    .foregroundStyle(theme.text)
                    .contentTransition(.numericText())
                VStack(alignment: .leading, spacing: 2) {
                    Text("pushups today")
                        .font(AxisTokens.uiFont(14, weight: .medium))
                        .foregroundStyle(theme.text)
                    Text("Goal \(store.pushupGoal)")
                        .font(AxisTokens.uiFont(12))
                        .foregroundStyle(theme.secondary)
                }
                Spacer()
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(theme.line)
                    Capsule().fill(theme.accent)
                        .frame(width: geo.size.width * min(Double(store.pushupsToday) / Double(max(store.pushupGoal, 1)), 1))
                }
            }
            .frame(height: 6)
            .animation(AxisTokens.spring, value: store.pushupsToday)
            HStack(spacing: 10) {
                ForEach([1, 5, 10, 25], id: \.self) { amount in
                    Button("+\(amount)") {
                        themes.tapSound()
                        store.pushupsToday += amount
                    }
                    .font(AxisTokens.uiFont(14, weight: .semibold))
                    .foregroundStyle(theme.accent)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(theme.subtle)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(theme.line, lineWidth: 1))
                }
            }
            HStack {
                Text("Daily goal")
                    .font(AxisTokens.uiFont(13))
                    .foregroundStyle(theme.secondary)
                Spacer()
                Stepper("\(store.pushupGoal)", value: Binding(
                    get: { store.pushupGoal },
                    set: { store.pushupGoal = $0 }), in: 10...300, step: 10)
                    .font(AxisTokens.uiFont(13))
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
            Text("LAST 7 DAYS")
                .font(AxisTokens.uiFont(11, weight: .semibold))
                .tracking(2)
                .foregroundStyle(theme.secondary)
            if history.isEmpty {
                Text("Your week builds here as you log pushups.")
                    .font(AxisTokens.uiFont(12))
                    .foregroundStyle(theme.secondary)
            }
            HStack(alignment: .bottom, spacing: 10) {
                ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                    VStack(spacing: 6) {
                        Text("\(day.count)")
                            .font(AxisTokens.uiFont(11, weight: .medium))
                            .foregroundStyle(theme.secondary)
                        RoundedRectangle(cornerRadius: 5)
                            .fill(day.count > 0 ? theme.accent : theme.line)
                            .frame(height: max(6, 64 * Double(day.count) / Double(peak)))
                        Text(day.label)
                            .font(AxisTokens.uiFont(11))
                            .foregroundStyle(theme.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 104, alignment: .bottom)
        }
        .padding(16)
        .panelCard(theme)
    }

    func noteCard(icon: String, title: String, text: Binding<String>, hint: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: icon)
                .font(AxisTokens.uiFont(15, weight: .semibold))
                .foregroundStyle(theme.text)
            TextField(hint, text: text, axis: .vertical)
                .font(AxisTokens.uiFont(14))
                .foregroundStyle(theme.text)
                .lineLimit(2...4)
                .padding(11)
                .background(theme.subtle)
                .clipShape(RoundedRectangle(cornerRadius: AxisTokens.controlRadius))
                .overlay(RoundedRectangle(cornerRadius: AxisTokens.controlRadius).stroke(theme.line, lineWidth: 1))
        }
        .padding(16)
        .panelCard(theme)
    }
}
