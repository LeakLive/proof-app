import SwiftUI

struct LifeView: View {
    @EnvironmentObject var themes: ThemeStore
    @EnvironmentObject var store: PanelStore
    var theme: PanelTheme { themes.theme }

    var body: some View {
        ZStack {
            theme.bg.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: theme.density.spacing) {
                    Text("Life")
                        .font(.system(size: 24, weight: .semibold, design: .rounded))
                        .foregroundStyle(theme.text)

                    VStack(alignment: .leading, spacing: 10) {
                        Label("Body and Pushups", systemImage: "heart.fill")
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundStyle(theme.text)
                        Text("Today: \(store.pushupsToday)")
                            .font(.system(size: 28, weight: .semibold, design: .rounded))
                            .foregroundStyle(theme.text)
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
        Button(label, action: action)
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
