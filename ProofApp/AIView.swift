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
    var theme: PanelTheme { themes.theme }

    var body: some View {
        ZStack {
            Color(red: 0.976, green: 0.973, blue: 0.965).ignoresSafeArea()
            VStack(spacing: 10) {
                HStack {
                    ScreenHeader(title: "AI", subtitle: status, theme: theme)
                    Spacer()
                    Button("Clear") {
                        messages = [ChatMessage(role: "assistant", text: "Cleared. Ask me anything.")]
                    }
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.secondary)
                    Button("Check connection") { checkConnection() }
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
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
                                        .font(message.role == "user" ? .system(size: 16) : .system(size: 17, design: .serif))
                                        .foregroundStyle(Color(red: 0.12, green: 0.12, blue: 0.11))
                                        .lineSpacing(5)
                                        .padding(message.role == "user" ? 12 : 2)
                                        .background(message.role == "user" ? Color(red: 0.945, green: 0.937, blue: 0.918) : Color.clear)
                                        .clipShape(RoundedRectangle(cornerRadius: 20))
                                        .contextMenu {
                                            Button("Copy", systemImage: "doc.on.doc") {
                                                UIPasteboard.general.string = message.text
                                            }
                                        }
                                    if message.role != "user" { Spacer() }
                                }
                                .id(message.id)
                            }
                            if busy {
                                Text("Thinking on your mini PC...")
                                    .font(.system(size: 13, design: .rounded))
                                    .foregroundStyle(theme.secondary)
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

                HStack {
                    Text(store.ollamaModel)
                        .font(.system(size: 13, weight: .medium, design: .monospaced))
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(Color.white)
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(Color.black.opacity(0.08), lineWidth: 0.5))
                    Spacer()
                    Text(busy ? "Thinking" : "Ready")
                        .font(.system(size: 13, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 16)
                HStack(spacing: 10) {
                    TextField("Ask Axis...", text: $input, axis: .vertical)
                        .font(.system(size: 15, design: .rounded))
                        .foregroundStyle(theme.text)
                        .lineLimit(1...4)
                        .padding(12)
                        .panelCard(theme)
                    Button {
                        send()
                    } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 32))
                            .foregroundStyle(Color(red: 0.85, green: 0.47, blue: 0.34))
                    }
                    .disabled(busy || input.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 96)
            }
        }
        .onAppear { prewarm() }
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
                await MainActor.run { busy = false }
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
