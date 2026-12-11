import SwiftUI

struct DevicesView: View {
    @EnvironmentObject var themes: ThemeStore
    @EnvironmentObject var store: PanelStore
    var theme: PanelTheme { themes.theme }

    var body: some View {
        ZStack {
            theme.bg.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: theme.density.spacing) {
                    Text("Devices")
                        .font(.system(size: 24, weight: .semibold, design: .rounded))
                        .foregroundStyle(theme.text)
                    Text("Tap a device to check it. No fake status, only what answers.")
                        .font(.system(size: 13, design: .rounded))
                        .foregroundStyle(theme.secondary)

                    ForEach(store.devices) { device in
                        let state = store.state(for: device)
                        Button {
                            store.check(device)
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: device.icon)
                                    .font(.system(size: 20))
                                    .foregroundStyle(theme.text)
                                    .frame(width: 34)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(device.name)
                                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                                        .foregroundStyle(theme.text)
                                    Text(device.detail)
                                        .font(.system(size: 12, design: .rounded))
                                        .foregroundStyle(theme.secondary)
                                }
                                Spacer()
                                Circle().fill(state.color).frame(width: 9, height: 9)
                                Text(state.label)
                                    .font(.system(size: 12, weight: .medium, design: .rounded))
                                    .foregroundStyle(theme.secondary)
                            }
                            .padding(theme.density.pad)
                            .panelCard(theme)
                        }
                        .buttonStyle(.plain)
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Addresses")
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundStyle(theme.text)
                        labeledField("Mini PC", text: $store.pcAddress)
                        labeledField("TV", text: $store.tvAddress)
                        Text("Mini PC check uses Ollama on port 11434. If it says No answer, Ollama may be off or only listening on the PC itself. The AI tab explains the fix.")
                            .font(.system(size: 12, design: .rounded))
                            .foregroundStyle(theme.secondary)
                    }
                    .padding(theme.density.pad)
                    .panelCard(theme)
                }
                .padding(16)
            }
        }
    }

    func labeledField(_ label: String, text: Binding<String>) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 14, design: .rounded))
                .foregroundStyle(theme.text)
                .frame(width: 80, alignment: .leading)
            TextField(label, text: text)
                .font(.system(size: 14, design: .rounded))
                .foregroundStyle(theme.text)
                .keyboardType(.numbersAndPunctuation)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
        }
    }
}
