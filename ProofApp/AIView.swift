import SwiftUI
import UIKit

struct ChatMessage: Identifiable {
    var id = UUID()
    var role: String
    var text: String
}

struct AIView: View {
    @Environment(ThemeStore.self) var themes
    @Environment(PanelStore.self) var store
    @State private var messages: [ChatMessage] = [
        ChatMessage(role: "assistant", text: "I run on your mini PC first, free and local. Ask me anything, or tap a starter.")
    ]
    @State private var input = ""
    @State private var busy = false
    @State private var status = "Not checked"
    @State private var cache: [String: String] = [:]
    @State private var route = "Ready"
    @State private var showModels = false
    @State private var models: [String] = []
    @State private var streamTask: Task<Void, Never>? = nil
    @Environment(\.colorScheme) var scheme
    var theme: PanelTheme { themes.theme }
    var dark: Bool { scheme == .dark }
    var canvas: Color { dark ? AxisTokens.charcoal : AxisTokens.parchment }
    var ink: Color { dark ? AxisTokens.parchment : AxisTokens.charcoal }
    var bubble: Color { dark ? AxisTokens.elevated : AxisTokens.subtle }
    var pillBg: Color { dark ? AxisTokens.elevated : AxisTokens.surface }
    var accent: Color { theme.accent }

    var body: some View {
        ZStack {
            canvas.ignoresSafeArea()
            VStack(spacing: 10) {
                HStack {
                    ScreenHeader(title: "AI", subtitle: "", theme: theme)
                    Spacer()
                    Button("Clear") {
                        cache.removeAll()
                        UserDefaults.standard.removeObject(forKey: "axisAnswerCache")
                        route = "Ready"
                        messages = [ChatMessage(role: "assistant", text: "Cleared. Ask me anything.")]
                    }
                    .font(AxisTokens.uiFont(13, weight: .semibold))
                    .foregroundStyle(theme.secondary)
                }
                .padding(.horizontal, 20)
                .padding(.top, 14)

                Button { checkConnection() } label: {
                    HStack(spacing: 12) {
                        Circle().fill(status == "Connected" ? AxisTokens.liveGreen : theme.secondary.opacity(0.4)).frame(width: 10, height: 10)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Axis Brain · on your mini PC")
                                .font(AxisTokens.uiFont(16, weight: .semibold))
                                .foregroundStyle(ink)
                            Text(status == "Connected" ? "Axis Brain connected · Local first · Route: \(route)" : status == "Not checked" ? "Checking Axis Brain..." : status)
                                .font(AxisTokens.uiFont(14))
                                .foregroundStyle(theme.secondary)
                                .lineLimit(2)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(pillBg)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    .overlay(RoundedRectangle(cornerRadius: 24).stroke(theme.line, lineWidth: 1))
                }
                .buttonStyle(.axisPress)
                .padding(.horizontal, 20)

                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: 10) {
                            ForEach(messages) { message in
                                HStack {
                                    if message.role == "user" { Spacer() }
                                    Text(message.text.isEmpty ? "Thinking..." : message.text)
                                        .font(message.role == "user" ? AxisTokens.uiFont(16) : AxisTokens.assistantFont)
                                        .foregroundStyle(ink)
                                        .lineSpacing(5)
                                        .padding(message.role == "user" ? 12 : 2)
                                        .background(message.role == "user" ? bubble : Color.clear)
                                        .clipShape(RoundedRectangle(cornerRadius: AxisTokens.bubbleRadius))
                                        .contextMenu {
                                            Button("Copy", systemImage: "doc.on.doc") {
                                                UIPasteboard.general.string = message.text
                                            }
                                        }
                                        .contextMenu {
                                            Button("Copy", systemImage: "doc.on.doc") {
                                                UIPasteboard.general.string = message.text
                                            }
                                        }
                                    if message.role != "user" { Spacer() }
                                }
                                .id(message.id)
                            }
                            if messages.count == 1 && !busy {
                                VStack(alignment: .leading, spacing: 8) {
                                    ForEach(["What devices are online?", "Set lights to calm", "What is my next move?", "Check hub", "Who is awake?", "Lights status"], id: \.self) { prompt in
                                        Button { input = prompt; send() } label: {
                                            HStack { Text(prompt).font(AxisTokens.uiFont(15)); Spacer(); Image(systemName: "chevron.right").font(.system(size: 11, weight: .semibold)) }
                                                .foregroundStyle(ink).padding(.horizontal, 20).padding(.vertical, 17)
                                                .background(pillBg).clipShape(Capsule())
                                                .overlay(Capsule().stroke(theme.line, lineWidth: 1))
                                        }.buttonStyle(.axisPress)
                                    }
                                }.padding(.top, 18)
                            }
                            if busy {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(spacing: 8) {
                                        Circle().fill(accent).frame(width: 7, height: 7)
                                        Text("Thinking")
                                            .font(.system(size: 13, weight: .semibold, design: .monospaced))
                                            .foregroundStyle(ink)
                                    }
                                    Text("Route: \(route)")
                                    Text("Model: Axis Brain")
                                    Text("Words stream in as they land")
                                }
                                .font(.system(size: 12.5, design: .monospaced))
                                .foregroundStyle(theme.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(12)
                                .background(pillBg)
                                .clipShape(RoundedRectangle(cornerRadius: AxisTokens.cardRadius))
                                .overlay(RoundedRectangle(cornerRadius: AxisTokens.cardRadius).stroke(theme.line, lineWidth: 1))
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                    .onChange(of: messages.count) { _ in
                        if let last = messages.last {
                            withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                        }
                    }
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        Button("Go") { send() }
                        Button("Copy Block") { UIPasteboard.general.string = messages.last?.text }
                        Button("Next Step") { input = "What is my next move?"; send() }
                        Button("Pinned Notes") { input = store.notes.isEmpty ? "No pinned notes yet" : store.notes; }
                        Button("Tidy Checklist") { input = "Make a tidy checklist for today"; send() }
                        Button("Favorite Rules") { input = "Use my favorite rules"; }
                    }
                    .font(AxisTokens.uiFont(13, weight: .bold)).foregroundStyle(AxisTokens.blue)
                    .padding(.horizontal, 20)
                }
                HStack(spacing: AxisTokens.space8) {
                    TextField("Message Axis...", text: $input, axis: .vertical)
                        .font(AxisTokens.uiFont(16))
                        .foregroundStyle(ink)
                        .lineLimit(1...4)
                        .padding(.vertical, AxisTokens.space8)
                    Button {
                        if busy {
                            streamTask?.cancel()
                            busy = false
                            route = "Stopped"
                        } else {
                            send()
                        }
                    } label: {
                        Image(systemName: busy ? "stop.fill" : "arrow.up")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 42, height: 42)
                            .background(AxisTokens.blue)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.axisPress)
                    .disabled(!busy && input.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .padding(.leading, 20)
                .padding(.trailing, 8)
                .padding(.vertical, 7)
                .background(pillBg)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(theme.line, lineWidth: 1))
                .padding(.horizontal, 20)

                HStack(spacing: 10) {
                    Button { loadModels(); showModels = true } label: {
                        HStack(spacing: 6) {
                            Text(store.ollamaModel == "axis-brain" ? "Axis Brain" : store.ollamaModel)
                            Image(systemName: "chevron.down").font(.system(size: 10, weight: .bold))
                        }
                        .font(AxisTokens.uiFont(15, weight: .semibold))
                        .foregroundStyle(AxisTokens.blue)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 9)
                        .background(AxisTokens.blue.opacity(0.10))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.axisPress)
                    Spacer()
                    Text(busy ? "Thinking" : route)
                        .font(AxisTokens.uiFont(15, weight: .medium))
                        .foregroundStyle(theme.secondary)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 88)
            }
        }
        .onAppear {
            if cache.isEmpty,
               let saved = UserDefaults.standard.dictionary(forKey: "axisAnswerCache") as? [String: String] {
                cache = saved
            }
            prewarm()
            if AxisAudit.state != 7 { checkConnection() }
            if AxisAudit.state == 5 { loadModels(); showModels = true }
            if AxisAudit.state == 7 {
                route = "Mini PC"; busy = true; status = "Thinking"
                messages = [ChatMessage(role: "user", text: "Audit sample: show the thinking state."),
                            ChatMessage(role: "assistant", text: "")]
            }
        }
        .sheet(isPresented: $showModels) {
            VStack(alignment: .leading, spacing: 14) {
                Text("Model").font(AxisTokens.serifFont(20, weight: .semibold))
                Text("Axis Brain is the fast default.")
                    .font(.system(size: 13)).foregroundStyle(.secondary)
                if models.isEmpty {
                    Text("No answer from the PC yet. Check connection first.")
                        .font(AxisTokens.uiFont(14)).foregroundStyle(.secondary)
                }
                ForEach(models, id: \.self) { name in
                    Button {
                        store.ollamaModel = name
                        showModels = false
                        prewarm()
                    } label: {
                        HStack {
                            Text(name == "axis-brain" ? "Axis Brain" : name)
                                .font(AxisTokens.uiFont(15, weight: .medium)).foregroundStyle(ink)
                            Spacer()
                            if name == store.ollamaModel {
                                Image(systemName: "checkmark").foregroundStyle(accent)
                            }
                        }
                        .padding(12)
                        .background(bubble)
                        .clipShape(RoundedRectangle(cornerRadius: AxisTokens.cardRadius))
                    }
                }
                Spacer()
            }
            .padding(20)
            .background(canvas)
            .presentationDetents([.medium, .large])
        }
    }

    func loadModels() {
        guard let url = URL(string: "http://\(store.pcAddress):11434/api/tags") else { return }
        var request = URLRequest(url: url)
        request.timeoutInterval = 5
        URLSession.shared.dataTask(with: request) { data, _, _ in
            guard let data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let list = json["models"] as? [[String: Any]] else { return }
            let names = list.compactMap { $0["name"] as? String }
            DispatchQueue.main.async { models = names }
        }.resume()
    }

    func mathAnswer(_ text: String) -> String? {
        let cleaned = text.lowercased()
            .replacingOccurrences(of: "what is", with: "")
            .replacingOccurrences(of: "?", with: "")
            .trimmingCharacters(in: .whitespaces)
        let parts = cleaned.split(separator: " ").map(String.init)
        guard parts.count == 3, let a = Double(parts[0]), let b = Double(parts[2]) else { return nil }
        let value: Double
        switch parts[1] {
        case "+", "plus": value = a + b
        case "-", "minus": value = a - b
        case "*", "x", "times": value = a * b
        case "/", "divided": guard b != 0 else { return nil }; value = a / b
        default: return nil
        }
        return value == value.rounded() ? String(Int(value)) : String(value)
    }

    func prewarm() {
        guard let url = URL(string: "http://\(store.pcAddress):11434/api/generate") else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: [
            "model": store.ollamaModel, "prompt": "", "stream": false, "keep_alive": -1,
        ])
        URLSession.shared.dataTask(with: request).resume()
    }

    func checkConnection() {
        status = "Checking \(store.pcAddress):11434..."
        guard let url = URL(string: "http://\(store.pcAddress):11434/api/tags") else {
            status = "Bad PC address. Fix it in Devices."
            return
        }
        var request = URLRequest(url: url)
        request.timeoutInterval = 5
        URLSession.shared.dataTask(with: request) { data, response, error in
            DispatchQueue.main.async {
                if error == nil, response != nil, data != nil {
                    status = "Connected"
                } else {
                    status = "No answer from Ollama. On the PC, Ollama must be running and listening on the network, not only localhost."
                }
            }
        }.resume()
    }

    func send() {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        input = ""
        messages.append(ChatMessage(role: "user", text: text))
        // Instant on the phone: simple answers never wait on the PC.
        let lower = text.lowercased()
        if let hit = cache[lower] {
            route = "Cache"
            messages.append(ChatMessage(role: "assistant", text: hit))
            return
        }
        if let math = mathAnswer(text) {
            route = "Phone"
            messages.append(ChatMessage(role: "assistant", text: math))
            return
        }
        if lower.contains("pushup") {
            route = "Phone"
            messages.append(ChatMessage(role: "assistant", text: "Pushups today: \(store.pushupsToday) of \(store.pushupGoal)."))
            return
        }
        if lower.contains("time") || lower.contains("what day") {
            let f = DateFormatter(); f.dateStyle = .full; f.timeStyle = .short
            messages.append(ChatMessage(role: "assistant", text: f.string(from: Date())))
            return
        }
        if lower.contains("devices") || lower.contains("online") {
            route = "Phone"
            let online = store.devices.filter { store.state(for: $0) == .online }.map { $0.name }
            messages.append(ChatMessage(role: "assistant", text: online.isEmpty ? "No devices online in the last check. Tap Check all on Home." : "Online: \(online.joined(separator: ", "))."))
            return
        }
        if lower.contains("light") {
            let scene = lower.contains("calm") ? "calm"
                : lower.contains("focus") ? "focus"
                : lower.contains("ambient") ? "ambient"
                : lower.contains("off") ? "off" : ""
            if scene.isEmpty {
                store.hubAction("lights_status", label: "Lights")
                messages.append(ChatMessage(role: "assistant", text: "Checking the lights through your mini PC. The result shows in Devices, Lights."))
            } else {
                store.hubAction("lights_scene", label: scene.capitalized,
                                params: ["scene": scene])
                messages.append(ChatMessage(role: "assistant", text: "Sent to your lights: \(scene.capitalized)."))
            }
            route = "Hub"
            return
        }
        if lower.contains("radar") || lower.contains("who is awake") {
            store.hubAction("radar_status", label: "Radar")
            messages.append(ChatMessage(role: "assistant", text: "Checking radar through your mini PC. The result shows in Devices, Radar."))
            route = "Hub"
            return
        }
        if lower.contains("next move") {
            messages.append(ChatMessage(role: "assistant", text: "Next move: \(store.nextMove)"))
            return
        }
        busy = true
        route = text.count < 80 ? "Mini PC" : "Mini PC"
        let replyID = UUID()
        messages.append(ChatMessage(id: replyID, role: "assistant", text: ""))
        guard let url = URL(string: "http://\(store.pcAddress):11434/api/chat") else {
            busy = false
            return
        }
        let system = "You are Kaydens Axis AI, architect type responses. Lead with the answer. Plan first in plain words: structure, files, edge cases. Then clean steps, then proof. Short, scannable, no filler. Ask before anything that spends money, deletes, sends, or cannot be undone."
        let payload: [String: Any] = [
            "model": store.ollamaModel,
            "stream": true,
            "keep_alive": -1,
            "options": ["num_predict": text.count < 80 ? 160 : 512],
            "messages": [
                ["role": "system", "content": system],
                ["role": "user", "content": text],
            ],
        ]
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 90
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: payload)
        streamTask = Task {
            do {
                let (bytes, _) = try await URLSession.shared.bytes(for: request)
                var full = ""
                for try await line in bytes.lines {
                    guard let data = line.data(using: .utf8),
                          let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                          let message = json["message"] as? [String: Any],
                          let chunk = message["content"] as? String else { continue }
                    full += chunk
                    let snapshot = full
                    await MainActor.run {
                        if let index = messages.firstIndex(where: { $0.id == replyID }) {
                            messages[index].text = snapshot
                        }
                        status = "Connected"
                    }
                }
                let finalText = full
                await MainActor.run {
                    busy = false
                    if !finalText.isEmpty {
                        cache[lower] = finalText
                        UserDefaults.standard.set(cache, forKey: "axisAnswerCache")
                    }
                }
            } catch {
                await MainActor.run {
                    busy = false
                    if let index = messages.firstIndex(where: { $0.id == replyID }), messages[index].text.isEmpty {
                        messages[index].text = "Could not reach Axis Brain. Check that your Mini PC and Ollama are running."
                    }
                    status = "Not connected"
                }
            }
        }
    }
}
