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

    var body: some View {
        ZStack {
            PanelBackground(theme: theme)
            ScrollView {
                VStack(alignment: .leading, spacing: theme.density.spacing) {
                    Text(greeting)
                        .font(.system(size: 22, weight: .semibold, design: .rounded))
                        .foregroundStyle(theme.text)
                    Text(Date(), style: .date)
                        .font(.system(size: 13, design: .rounded))
                        .foregroundStyle(theme.secondary)

                    Button {
                        draftNextMove = store.nextMove
                        editingNextMove = true
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "target")
                                .foregroundStyle(theme.accent)
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Next Move")
                                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                                    .foregroundStyle(theme.text)
                                Text(store.nextMove)
                                    .font(.system(size: 13, design: .rounded))
                                    .foregroundStyle(theme.secondary)
                                    .multilineTextAlignment(.leading)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(theme.secondary)
                        }
                        .padding(theme.density.pad)
                        .panelCard(theme)
                    }
                    .buttonStyle(.plain)

                    sectionTitle("DEVICES")
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: theme.density.spacing) {
                        ForEach(store.devices) { device in
                            deviceCard(device)
                        }
                    }

                    sectionTitle("TODAY")
                    lifeRow(icon: "briefcase.fill", title: "Money and Jobs", detail: store.moneyNote.isEmpty ? "Tap Life to add a note" : store.moneyNote)
                    lifeRow(icon: "heart.fill", title: "Body and Pushups", detail: "Today \(store.pushupsToday) pushups")
                    lifeRow(icon: "car.fill", title: "Cruze", detail: store.cruzeNote.isEmpty ? "Tap Life to add a note" : store.cruzeNote)

                    Button {
                        store.checkAll()
                    } label: {
                        Label("Check devices again", systemImage: "arrow.clockwise")
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundStyle(theme.accent)
                            .frame(maxWidth: .infinity)
                            .padding(theme.density.pad)
                            .panelCard(theme)
                    }
                    .buttonStyle(.plain)
                }
                .padding(16)
            }
        }
        .alert("Next Move", isPresented: $editingNextMove) {
            TextField("One clear move", text: $draftNextMove)
            Button("Save") { store.nextMove = draftNextMove }
            Button("Cancel", role: .cancel) { }
        }
    }

    func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold, design: .rounded))
            .tracking(1.5)
            .foregroundStyle(theme.secondary)
            .padding(.top, 6)
    }

    func deviceCard(_ device: DeviceItem) -> some View {
        let state = store.state(for: device)
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: device.icon)
                    .font(.system(size: 18))
                    .foregroundStyle(theme.text)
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
        .padding(theme.density.pad)
        .panelCard(theme)
        .onTapGesture { store.check(device) }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(device.name), \(state.label), \(device.detail). Tap to check again.")
    }

    func lifeRow(icon: String, title: String, detail: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).foregroundStyle(theme.accent)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.text)
                Text(detail)
                    .font(.system(size: 12, design: .rounded))
                    .foregroundStyle(theme.secondary)
            }
            Spacer()
        }
        .padding(theme.density.pad)
        .panelCard(theme)
    }
}
