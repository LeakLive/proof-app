import SwiftUI

struct LifeView: View {
    @Environment(ThemeStore.self) var themes
    @Environment(PanelStore.self) var store
    var theme: PanelTheme { themes.theme }

    var body: some View {
        @Bindable var store = store
        @Bindable var themes = themes
        ZStack {
            PanelBackground(theme: theme)
            ScrollView {
                VStack(alignment: .leading, spacing: theme.density.spacing) {
                    Text("Life")
                        .font(.system(size: 24, weight: .semibold, design: .rounded))
                        .foregroundStyle(theme.text)

                    VStack(alignment: .leading, spacing: 10) {
                        Label("Body and Pushups", systemImage: "heart.fill")
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundStyle(theme.text)
                        Text("Today: \(store.pushupsToday) of \(store.pushupGoal)")
                            .font(.system(size: 28, weight: .semibold, design: .rounded))
                            .foregroundStyle(theme.text)
                            .contentTransition(.numericText())
                            .animation(.spring(duration: 0.35), value: store.pushupsToday)
                        ProgressView(value: Double(min(store.pushupsToday, store.pushupGoal)), total: Double(max(store.pushupGoal, 1)))
                            .tint(theme.accent)
                        Stepper("Daily goal: \(store.pushupGoal)", value: $store.pushupGoal, in: 10...300, step: 10)
                            .font(.system(size: 14, design: .rounded))
                            .foregroundStyle(theme.text)
                        if !store.pushupHistory.isEmpty {
                            Text("Last days: " + store.pushupHistory.map { "\($0.1)" }.joined(separator: ", "))
                                .font(.system(size: 12, design: .rounded))
                                .foregroundStyle(theme.secondary)
                        }
                        HStack(spacing: 10) {
                            countButton("+1") { store.pushupsToday += 1 }
                            countButton("+5") { store.pushupsToday += 5 }
                            countButton("+10") { store.pushupsToday += 10 }
                            countButton("Reset") { store.pushupsToday = 0 }
                        }
                    }
                    .padding(theme.density.pad)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .panelCard(theme)

                    noteCard(icon: "briefcase.fill", title: "Money and Jobs", placeholder: "Next money move, job to check, anything", text: $store.moneyNote)
                    noteCard(icon: "car.fill", title: "Cruze", placeholder: "What the Cruze needs next", text: $store.cruzeNote)
                    noteCard(icon: "target", title: "Next Move", placeholder: "One clear move", text: $store.nextMove)
                }
                .padding(16)
            }
        }
        .onAppear { store.rollPushupDay() }
    }

    func countButton(_ label: String, action: @escaping () -> Void) -> some View {
        Button(label) { themes.tapSound(); action() }
            .font(.system(size: 14, weight: .semibold, design: .rounded))
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(theme.accent)
            .clipShape(Capsule())
    }

    func noteCard(icon: String, title: String, placeholder: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: icon)
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundStyle(theme.text)
            TextField(placeholder, text: text, axis: .vertical)
                .font(.system(size: 14, design: .rounded))
                .foregroundStyle(theme.text)
                .lineLimit(2...4)
        }
        .padding(theme.density.pad)
        .frame(maxWidth: .infinity, alignment: .leading)
        .panelCard(theme)
    }
}
