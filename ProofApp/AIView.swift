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
            PanelBackground(theme: theme)
            VStack(spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Panel AI")
                            .font(.system(size: 22, weight: .semibold, design: .rounded))
                            .foregroundStyle(theme.text)
                        Text(status)
                            .font(.system(size: 12, design: .rounded))
                            .foregroundStyle(theme.secondary)
                    }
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
                                    Text(message.text)
                                        .font(.system(size: 14, design: .rounded))
                                        .foregroundStyle(message.role == "user" ? .white : theme.text)
                                        .padding(12)
                                        .background(message.role == "user" ? theme.accent : theme.card)
                                        .clipShape(RoundedRectangle(cornerRadius: theme.radius))
                                        .overlay(RoundedRectangle(cornerRadius: theme.radius).stroke(theme.line, lineWidth: 1))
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

                HStack(spacing: 10) {
                    TextField("Ask your panel", text: $input, axis: .vertical)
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
                            .foregroundStyle(theme.accent)
                    }
                    .disabled(busy || input.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 10)
            }
        }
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
        busy = true

        guard let url = URL(string: "http://\(store.pcAddress):11434/api/chat") else {
            busy = false
            messages.append(ChatMessage(role: "assistant", text: "Bad PC address. Fix it in Devices, then try again."))
            return
        }
        let system = "You are Kayden's panel AI inside his own control panel app. Be plain, short, and direct. Help with his devices, money and jobs, body and pushups, and his Cruze. Never claim a device is online unless told. Ask before anything that spends money, deletes, or cannot be undone."
        let payload: [String: Any] = [
            "model": store.ollamaModel,
            "stream": false,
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

        URLSession.shared.dataTask(with: request) { data, _, error in
            DispatchQueue.main.async {
                busy = false
                if let error = error {
                    messages.append(ChatMessage(role: "assistant", text: "I could not reach Ollama on your mini PC. \(error.localizedDescription) Check the PC is on, Ollama is running, and it listens on the network."))
                    status = "Not connected"
                    return
                }
                guard let data = data,
                      let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                      let message = json["message"] as? [String: Any],
                      let content = message["content"] as? String else {
                    messages.append(ChatMessage(role: "assistant", text: "Ollama answered, but I could not read it. The model name in Settings may be wrong. Current model: \(store.ollamaModel)"))
                    return
                }
                status = "Connected. Model: \(store.ollamaModel)"
                messages.append(ChatMessage(role: "assistant", text: content))
            }
        }.resume()
    }
}
