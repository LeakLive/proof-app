import SwiftUI

struct LifeView: View {
    @Environment(ThemeStore.self) var themes
    @Environment(PanelStore.self) var store
    var theme: PanelTheme { themes.theme }

    var body: some View {
        ZStack {
            PanelBackground(theme: theme)
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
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
                .padding(.bottom, 84)
            }
        }
    }

    var pushupHero: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("\(store.pushupsToday)")
                    .font(.system(size: 56, weight: .semibold, design: .rounded))
                    .tracking(-1)
                    .foregroundStyle(theme.text)
                    .contentTransition(.numericText())
                VStack(alignment: .leading, spacing: 2) {
                    Text("pushups today")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.text)
                    Text("Goal \(store.pushupGoal)")
                        .font(.system(size: 12, design: .rounded))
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
            .animation(.spring(duration: 0.5), value: store.pushupsToday)
            HStack(spacing: 10) {
                ForEach([1, 5, 10, 25], id: \.self) { amount in
                    Button("+\(amount)") {
                        themes.tapSound()
                        store.pushupsToday += amount
                    }
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.accent)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(theme.accent.opacity(0.12))
                    .clipShape(Capsule())
                }
            }
            HStack {
                Text("Daily goal")
                    .font(.system(size: 13, design: .rounded))
                    .foregroundStyle(theme.secondary)
                Spacer()
                Stepper("\(store.pushupGoal)", value: Binding(
                    get: { store.pushupGoal },
                    set: { store.pushupGoal = $0 }), in: 10...300, step: 10)
                    .font(.system(size: 13, design: .rounded))
                    .foregroundStyle(theme.text)
                    .fixedSize()
            }
        }
        .padding(18)
        .panelCard(theme)
        .shadow(color: .black.opacity(theme.family.isDark ? 0 : 0.05), radius: 12, y: 5)
    }

    var weekBars: some View {
        let history = Array(store.pushupHistory.reversed())
        let days: [(label: String, count: Int)] = history.map { (String($0.0.suffix(5)), $0.1) } + [("Today", store.pushupsToday)]
        let peak = max(days.map(\.count).max() ?? 1, 1)
        return VStack(alignment: .leading, spacing: 12) {
            Text("LAST 7 DAYS")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .tracking(2)
                .foregroundStyle(theme.secondary)
            if history.isEmpty {
                Text("Your week builds here as you log pushups.")
                    .font(.system(size: 12, design: .rounded))
                    .foregroundStyle(theme.secondary)
            }
            HStack(alignment: .bottom, spacing: 10) {
                ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                    VStack(spacing: 6) {
                        Text("\(day.count)")
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundStyle(theme.secondary)
                        RoundedRectangle(cornerRadius: 5)
                            .fill(day.count > 0 ? theme.accent : theme.line)
                            .frame(height: max(6, 64 * Double(day.count) / Double(peak)))
                        Text(day.label)
                            .font(.system(size: 11, design: .rounded))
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
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(theme.text)
            TextField(hint, text: text, axis: .vertical)
                .font(.system(size: 14, design: .rounded))
                .foregroundStyle(theme.text)
                .lineLimit(2...4)
                .padding(11)
                .background(theme.family.isDark ? Color.white.opacity(0.07) : Color.black.opacity(0.04))
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .padding(16)
        .panelCard(theme)
    }
}
