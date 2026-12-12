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
        ChatMessage(role: "assistant", text: "I am your panel AI. I run on Ollama on your mini PC first, free and local. Ask me anything, or tap Check connection.")
    ]
    @State private var input = ""
    @State private var busy = false
    @State private var status = "Not checked yet"
    @State private var cache: [String: String] = [:]
    @State private var route = "Ready"
    @State private var showModels = false
    @State private var models: [String] = []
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
                    ScreenHeader(title: "AI", subtitle: status, theme: theme)
                    Spacer()
                    Button("Clear") {
                        cache.removeAll()
                        route = "Ready"
                        messages = [ChatMessage(role: "assistant", text: "Cleared, cache too. Ask me anything.")]
                    }
                    .font(AxisTokens.uiFont(13, weight: .semibold))
                    .foregroundStyle(theme.secondary)
                    Button("Check connection") { checkConnection() }
                        .font(AxisTokens.uiFont(13, weight: .semibold))
                        .foregroundStyle(theme.accent)
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)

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
                                    if message.role != "user" { Spacer() }
                                }
                                .id(message.id)
                            }
                            if messages.count == 1 && !busy {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("TRY").font(AxisTokens.monoFont(11)).foregroundStyle(theme.secondary)
                                    ForEach(["What devices are online?", "What is my next move?", "What is 12 * 8?"], id: \.self) { prompt in
                                        Button { input = prompt; send() } label: {
                                            HStack { Text(prompt).font(AxisTokens.uiFont(15)); Spacer(); Image(systemName: "arrow.up.right").font(.system(size: 11, weight: .semibold)) }
                                                .foregroundStyle(ink).padding(14)
                                                .background(pillBg).clipShape(RoundedRectangle(cornerRadius: AxisTokens.cardRadius))
                                                .overlay(RoundedRectangle(cornerRadius: AxisTokens.cardRadius).stroke(theme.line, lineWidth: 1))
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
                                    Text("├─ Route  ").foregroundStyle(theme.secondary) + Text("+ \(route)").foregroundStyle(accent)
                                    Text("├─ Model  \(store.ollamaModel) on mini PC")
                                    Text("└─ Stream words as they land")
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
                        .padding(.horizontal, 16)
                    }
                    .onChange(of: messages.count) { _ in
                        if let last = messages.last {
                            withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                        }
                    }
                }

                HStack(spacing: AxisTokens.space12) {
                    Button { loadModels(); showModels = true } label: {
                        HStack(spacing: 5) {
                            Text(store.ollamaModel)
                            Image(systemName: "chevron.down").font(.system(size: 9, weight: .bold))
                        }
                        .font(AxisTokens.codeFont)
                        .foregroundStyle(AxisTokens.parchment)
                    }
                    .buttonStyle(.axisPress)
                    Rectangle().fill(AxisTokens.parchment.opacity(0.18)).frame(width: 1, height: 16)
                    Text(busy ? "Thinking" : route)
                        .font(AxisTokens.codeFont)
                        .foregroundStyle(AxisTokens.terracotta)
                    Spacer()
                    Text(status)
                        .font(AxisTokens.monoFont(11))
                        .foregroundStyle(AxisTokens.parchment.opacity(0.62))
                        .lineLimit(1)
                }
                .padding(.horizontal, AxisTokens.space16)
                .padding(.vertical, AxisTokens.space12)
                .background(AxisTokens.code)
                .clipShape(RoundedRectangle(cornerRadius: AxisTokens.controlRadius))
                .padding(.horizontal, 16)
                HStack(spacing: AxisTokens.space8) {
                    TextField("Ask Axis...", text: $input, axis: .vertical)
                        .font(AxisTokens.uiFont(15))
                        .foregroundStyle(ink)
                        .lineLimit(1...4)
                        .padding(.vertical, AxisTokens.space8)
                    Button {
                        send()
                    } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 32))
                            .foregroundStyle(accent)
                    }
                    .buttonStyle(.axisPress)
                    .disabled(busy || input.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .padding(.horizontal, AxisTokens.space16)
                .padding(.vertical, AxisTokens.space8)
                .background(pillBg)
                .clipShape(RoundedRectangle(cornerRadius: AxisTokens.composerRadius))
                .overlay(RoundedRectangle(cornerRadius: AxisTokens.composerRadius).stroke(theme.line, lineWidth: 1))
                .shadow(color: AxisTokens.charcoal.opacity(dark ? 0 : 0.08), radius: 16, y: 6)
                .padding(.horizontal, 16)
                .padding(.bottom, 96)
            }
        }
        .onAppear {
            prewarm()
            if AxisAudit.state == 5 { loadModels(); showModels = true }
            if AxisAudit.state == 7 {
                route = "PC · short"; busy = true; status = "Audit sample"
                messages = [ChatMessage(role: "user", text: "Audit sample: show the thinking state."),
                            ChatMessage(role: "assistant", text: "")]
            }
        }
        .sheet(isPresented: $showModels) {
            VStack(alignment: .leading, spacing: 14) {
                Text("Model").font(AxisTokens.serifFont(20, weight: .semibold))
                Text("Real models on your mini PC. axis-brain is the fast default.")
                    .font(.system(size: 13)).foregroundStyle(.secondary)
                if models.isEmpty {
                    Text("No answer from the PC yet. Check connection first.")
                        .font(.system(size: 13, design: .monospaced)).foregroundStyle(.secondary)
                }
                ForEach(models, id: \.self) { name in
                    Button {
                        store.ollamaModel = name
                        showModels = false
                        prewarm()
                    } label: {
                        HStack {
                            Text(name).font(.system(size: 14, design: .monospaced)).foregroundStyle(ink)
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
                    status = "Connected to Ollama on your mini PC. Model: \(store.ollamaModel)"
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
            route = "Cache · instant"
            messages.append(ChatMessage(role: "assistant", text: hit))
            return
        }
        if let math = mathAnswer(text) {
            route = "Phone · instant"
            messages.append(ChatMessage(role: "assistant", text: math))
            return
        }
        if lower.contains("pushup") {
            messages.append(ChatMessage(role: "assistant", text: "Pushups today: \(store.pushupsToday) of \(store.pushupGoal)."))
            return
        }
        if lower.contains("time") || lower.contains("what day") {
            let f = DateFormatter(); f.dateStyle = .full; f.timeStyle = .short
            messages.append(ChatMessage(role: "assistant", text: f.string(from: Date())))
            return
        }
        if lower.contains("devices") || lower.contains("online") {
            let online = store.devices.filter { store.state(for: $0) == .online }.map { $0.name }
            messages.append(ChatMessage(role: "assistant", text: online.isEmpty ? "No devices online in the last check. Tap Check all on Home." : "Online: \(online.joined(separator: ", "))."))
            return
        }
        if lower.contains("next move") {
            messages.append(ChatMessage(role: "assistant", text: "Next move: \(store.nextMove)"))
            return
        }
        busy = true
        route = text.count < 80 ? "PC · short" : "PC · deep"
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
        Task {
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
                        status = "Connected. Model: \(store.ollamaModel)"
                    }
                }
                let finalText = full
                await MainActor.run {
                    busy = false
                    if !finalText.isEmpty { cache[lower] = finalText }
                }
            } catch {
                await MainActor.run {
                    busy = false
                    if let index = messages.firstIndex(where: { $0.id == replyID }), messages[index].text.isEmpty {
                        messages[index].text = "I could not reach axis-brain on your mini PC. Check the PC is on and Ollama is running."
                    }
                    status = "Not connected"
                }
            }
        }
    }
}
