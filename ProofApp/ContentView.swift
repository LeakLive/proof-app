import SwiftUI
import UIKit

// Axis Home v6: editorial, spine-led, no card grid.
// Huge type, one black band, devices on the axis line, big numbers.
struct HomeView: View {
    @Environment(ThemeStore.self) var themes
    @Environment(PanelStore.self) var store
    @State private var editingNextMove = false
    @State private var draftNextMove = ""
    var theme: PanelTheme { themes.theme }

    var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 12 { return "Good morning" }
        if hour < 18 { return "Good afternoon" }
        return "Good evening"
    }

    var onlineCount: Int {
        store.devices.filter { store.state(for: $0) == .online }.count
    }

    var body: some View {
        ZStack {
            PanelBackground(theme: theme)
            ScrollView {
                VStack(alignment: .leading, spacing: AxisTokens.space24) {
                    masthead
                    nextMoveBand
                    numbers
                    lightsRadar
                    deviceSpine
                    lifeRows
                    Color.clear.frame(height: 140)
                }
                .padding(.horizontal, AxisTokens.space20)
                .padding(.top, 18)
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

    var masthead: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("A X I S")
                    .font(AxisTokens.monoFont(11, weight: .semibold))
                    .foregroundStyle(theme.secondary)
                Spacer()
                Text(Date(), style: .date)
                    .font(AxisTokens.monoFont(11))
                    .foregroundStyle(theme.secondary)
            }
            Text(greeting)
                .font(AxisTokens.serifFont(40, weight: .semibold))
                .tracking(-1)
                .foregroundStyle(theme.text)
            Text("Kayden")
                .font(AxisTokens.serifFont(40, weight: .light))
                .tracking(-1)
                .foregroundStyle(theme.secondary)
        }
    }

    var nextMoveBand: some View {
        Button {
            draftNextMove = store.nextMove
            editingNextMove = true
        } label: {
            HStack(spacing: 14) {
                Rectangle().fill(AxisTokens.terracotta).frame(width: 3)
                VStack(alignment: .leading, spacing: 4) {
                    Text("NEXT MOVE")
                        .font(AxisTokens.uiFont(10, weight: .semibold))
                        .tracking(2)
                        .foregroundStyle(.white.opacity(0.7))
                    Text(store.nextMove)
                        .font(AxisTokens.serifFont(19, weight: .semibold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.8))
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AxisTokens.charcoal)
            .clipShape(RoundedRectangle(cornerRadius: AxisTokens.cardRadius))
        }
        .buttonStyle(.axisPress)
        .accessibilityLabel("Next move: \(store.nextMove). Tap to edit.")
    }

    var numbers: some View {
        HStack(alignment: .top, spacing: 0) {
            numberBlock(value: "\(store.pushupsToday)", label: "PUSHUPS TODAY")
            Rectangle().fill(theme.line).frame(width: 1, height: 64)
            numberBlock(value: "\(onlineCount)/\(store.devices.count)", label: "DEVICES ONLINE")
            Rectangle().fill(theme.line).frame(width: 1, height: 64)
            numberBlock(value: "\(store.pushupGoal)", label: "DAILY GOAL")
        }
    }

    func numberBlock(value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(AxisTokens.uiFont(34, weight: .semibold))
                .tracking(-0.5)
                .foregroundStyle(theme.accent)
                .contentTransition(.numericText())
            Text(label)
                .font(AxisTokens.uiFont(9, weight: .semibold))
                .tracking(1.5)
                .foregroundStyle(theme.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.leading, label == "PUSHUPS TODAY" ? 0 : 14)
    }

    var miniPCState: String {
        guard let pc = store.devices.first(where: { $0.name == "Mini PC" }) else { return "Not checked" }
        return store.state(for: pc).label
    }

    // Info only, real labels: last confirmed light setting, live Mini PC probe.
    var lightsRadar: some View {
        HStack(alignment: .top, spacing: AxisTokens.space12) {
            infoCard(icon: "lightbulb.fill", title: "Lights",
                     detail: "Deep red, ambient paused",
                     mono: "160, 2, 0 · brightness 55",
                     swatch: AxisTokens.deepRed)
            infoCard(icon: "dot.radiowaves.left.and.right", title: "Radar",
                     detail: "Ward Radar on mini PC",
                     mono: "Mini PC: \(miniPCState)",
                     swatch: theme.accent)
        }
    }

    func infoCard(icon: String, title: String, detail: String, mono: String, swatch: Color) -> some View {
        VStack(alignment: .leading, spacing: AxisTokens.space8) {
            HStack(spacing: AxisTokens.space8) {
                Circle().fill(swatch).frame(width: 8, height: 8)
                Image(systemName: icon)
                    .font(AxisTokens.uiFont(14, weight: .medium))
                    .foregroundStyle(theme.text)
                Text(title)
                    .font(AxisTokens.uiFont(15, weight: .semibold))
                    .foregroundStyle(theme.text)
            }
            Text(detail)
                .font(AxisTokens.uiFont(12))
                .foregroundStyle(theme.secondary)
            Text(mono)
                .font(AxisTokens.monoFont(11))
                .foregroundStyle(theme.secondary)
            Button("Check live") {
                themes.tapSound()
                store.checkAll()
            }
            .font(AxisTokens.uiFont(12, weight: .semibold))
            .foregroundStyle(theme.accent)
            .buttonStyle(.axisPress)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(AxisTokens.space16)
        .panelCard(theme)
    }

    var deviceSpine: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("DEVICES")
                    .font(AxisTokens.uiFont(11, weight: .semibold))
                    .tracking(2)
                    .foregroundStyle(theme.secondary)
                Spacer()
                Button("Check all") {
                    themes.tapSound()
                    store.checkAll()
                }
                .font(AxisTokens.uiFont(12, weight: .semibold))
                .foregroundStyle(theme.accent)
            }
            .padding(.bottom, 8)
            ForEach(store.devices) { device in
                let state = store.state(for: device)
                Button {
                    themes.tapSound()
                    store.check(device)
                } label: {
                    HStack(spacing: 14) {
                        VStack(spacing: 0) {
                            Circle().fill(state.color).frame(width: 8, height: 8)
                            Rectangle().fill(theme.line).frame(width: 1, height: 34)
                                .opacity(device.id == store.devices.last?.id ? 0 : 1)
                        }
                        Image(systemName: device.icon)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(theme.text)
                            .frame(width: 24)
                        Text(device.name)
                            .font(AxisTokens.uiFont(16, weight: .medium))
                            .foregroundStyle(theme.text)
                        Spacer()
                        Text(state.label)
                            .font(AxisTokens.uiFont(13, weight: .medium))
                            .foregroundStyle(state.color)
                    }
                    .padding(.vertical, 7)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .contextMenu {
                    Button("Check again", systemImage: "arrow.clockwise") { store.check(device) }
                    if let host = device.host {
                        Button("Copy address", systemImage: "doc.on.doc") {
                            UIPasteboard.general.string = host
                        }
                    }
                }
                .accessibilityLabel("\(device.name), \(state.label). Tap to check again.")
            }
        }
    }

    var lifeRows: some View {
        VStack(alignment: .leading, spacing: 0) {
            lifeRow(icon: "briefcase.fill", title: "Money and Jobs",
                    detail: store.moneyNote.isEmpty ? "No note yet. Add one in Life." : store.moneyNote)
            Divider().overlay(theme.line)
            lifeRow(icon: "car.fill", title: "Cruze",
                    detail: store.cruzeNote.isEmpty ? "No note yet. Add one in Life." : store.cruzeNote)
            Divider().overlay(theme.line)
            HStack(spacing: 14) {
                Image(systemName: "figure.strengthtraining.traditional")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(theme.text)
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
                .background(theme.accent)
                .clipShape(Capsule())
            }
            .padding(.vertical, 14)
        }
    }

    func lifeRow(icon: String, title: String, detail: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(theme.text)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(AxisTokens.uiFont(16, weight: .medium))
                    .foregroundStyle(theme.text)
                Text(detail)
                    .font(AxisTokens.uiFont(12))
                    .foregroundStyle(theme.secondary)
                    .lineLimit(1)
            }
            Spacer()
        }
        .padding(.vertical, 14)
    }
}
