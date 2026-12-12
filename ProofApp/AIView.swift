import SwiftUI
import UIKit

struct ChatMessage: Identifiable {
    var id = UUID()
    var role: String
    var text: String
}

struct AIView: View {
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
    @State private var showChecklist = false
    @State private var showPinned = false

    var body: some View {
        VStack(spacing: 12) {
            IceHeader(title: "AI", subtitle: "Axis Brain")
                .padding(.horizontal, 16).padding(.top, 12)
            Button { checkConnection() } label: {
                HStack(spacing: 8) {
                    Circle().fill(status == "Connected" ? Ice.green : Ice.secondary).frame(width: 9, height: 9)
                    Text(status == "Connected" ? "Connected · Ollama · Local Ready" : status == "Not checked" ? "Checking Axis Brain..." : "Not Connected · Tap To Check")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(status == "Connected" ? Ice.green : Ice.secondary)
                    Spacer()
                    Text(route).font(.system(size: 13, weight: .medium)).foregroundStyle(Ice.secondary)
                }
                .padding(.horizontal, 16).padding(.vertical, 13)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(status == "Connected" ? Ice.green.opacity(0.10) : Ice.card)
                    .stroke(status == "Connected" ? Ice.green.opacity(0.45) : Ice.ink.opacity(0.08), lineWidth: 1))
            }.buttonStyle(.plain).padding(.horizontal, 16)

            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 12) {
                        if messages.count == 1 && !busy {
                            IceCard {
                                VStack(alignment: .leading, spacing: 10) {
                                    HStack(alignment: .top) {
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text("Ask Axis").font(.system(size: 19, weight: .bold)).foregroundStyle(Ice.ink)
                                            Text("Voice Or Text Prompt").font(.system(size: 13)).foregroundStyle(Ice.secondary)
                                        }
                                        Spacer()
                                        Image(systemName: "sparkles").font(.system(size: 20, weight: .semibold)).foregroundStyle(Ice.blue)
                                    }
                                    HStack(spacing: 8) {
                                        IceChip(title: "Check Hub") { input = "Check hub"; send() }
                                        IceChip(title: "Daily Brief") { input = "Give me my daily brief"; send() }
                                    }
                                }
                            }
                            HStack(spacing: 12) {
                                Button { loadModels(); showModels = true } label: {
                                    IceCard {
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text("Model").font(.system(size: 17, weight: .bold)).foregroundStyle(Ice.ink)
                                            Text(store.ollamaModel == "axis-brain" ? "Axis Brain · Local" : store.ollamaModel)
                                                .font(.system(size: 13)).foregroundStyle(Ice.secondary).lineLimit(1)
                                        }
                                    }
                                }.buttonStyle(.plain)
                                IceCard {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("Context").font(.system(size: 17, weight: .bold)).foregroundStyle(Ice.ink)
                                        Text("Hub + Life · Synced").font(.system(size: 13)).foregroundStyle(Ice.secondary)
                                    }
                                }
                            }
                            IceCard {
                                VStack(alignment: .leading, spacing: 12) {
                                    Text("Quick Actions").font(.system(size: 17, weight: .bold)).foregroundStyle(Ice.ink)
                                    IceRow(icon: "doc.text", title: "Summarize Logs", subtitle: "Tap To Run") {
                                        input = "Summarize my recent activity"; send()
                                    }
                                    Divider()
                                    IceRow(icon: "macbook.and.iphone", title: "Check Devices", subtitle: "Tap To Run") {
                                        input = "What devices are online?"; send()
                                    }
                                    Divider()
                                    IceRow(icon: "calendar", title: "Plan Next Move", subtitle: "Tap To Run") {
                                        input = "What is my next move?"; send()
                                    }
                                }
                            }
                            IceCard {
                                VStack(alignment: .leading, spacing: 12) {
                                    IceRow(icon: "pin", title: "Pinned Notes", subtitle: "Money, Jobs, Cruze") { showPinned = true }
                                    Divider()
                                    IceRow(icon: "checklist", title: "Tidy Checklist", subtitle: "Today · Tap To Open") { showChecklist = true }
                                    Divider()
                                    IceRow(icon: "clock.arrow.circlepath", title: "Recent Replies", subtitle: store.hubOnline == true ? "Hub Health · Verified" : store.hubReason) {
                                        input = "Check hub"; send()
                                    }
                                }
                            }
                        }
                        ForEach(messages) { message in
                            HStack {
                                if message.role == "user" { Spacer() }
                                Text(message.text.isEmpty ? "Thinking..." : message.text)
                                    .font(.system(size: 16)).foregroundStyle(message.role == "user" ? .white : Ice.ink)
                                    .lineSpacing(4)
                                    .padding(message.role == "user" ? 12 : 2)
                                    .background(message.role == "user" ? Ice.blue : Color.clear)
                                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                                    .contextMenu {
                                        Button("Copy Block", systemImage: "doc.on.doc") { UIPasteboard.general.string = message.text }
                                    }
                                if message.role != "user" { Spacer() }
                            }.id(message.id)
                        }
                        if busy {
                            HStack(spacing: 8) {
                                Circle().fill(Ice.blue).frame(width: 7, height: 7)
                                Text("Thinking · Route: \(route) · Axis Brain")
                                    .font(.system(size: 13, weight: .semibold)).foregroundStyle(Ice.secondary)
                                Spacer()
                            }
                        }
                    }
                    .padding(.horizontal, 16).padding(.bottom, 8)
                }
                .onChange(of: messages.count) { _ in
                    if let last = messages.last { withAnimation { proxy.scrollTo(last.id, anchor: .bottom) } }
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    IceChip(title: "Go") { send() }
                    IceChip(title: "Copy Block") { UIPasteboard.general.string = messages.last?.text }
                    IceChip(title: "Next Step") { input = "What is my next move?"; send() }
                    IceChip(title: "Pinned Notes") { showPinned = true }
                    IceChip(title: "Tidy Checklist") { showChecklist = true }
                }.padding(.horizontal, 16)
            }
            HStack(spacing: 8) {
                TextField("Message Axis...", text: $input, axis: .vertical)
                    .font(.system(size: 16)).foregroundStyle(Ice.ink).lineLimit(1...4).padding(.vertical, 8)
                Button {
                    if busy { streamTask?.cancel(); busy = false; route = "Stopped" } else { send() }
                } label: {
                    Image(systemName: busy ? "stop.fill" : "arrow.up")
                        .font(.system(size: 17, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 42, height: 42).background(Ice.blue).clipShape(Circle())
                }.buttonStyle(.plain)
                .disabled(!busy && input.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(.leading, 20).padding(.trailing, 8).padding(.vertical, 7)
            .background(Ice.card).clipShape(Capsule())
            .overlay(Capsule().stroke(Ice.ink.opacity(0.10), lineWidth: 1))
            .padding(.horizontal, 16).padding(.bottom, 104)
        }
        .iceScreen()
        .onAppear {
            if cache.isEmpty, let saved = UserDefaults.standard.dictionary(forKey: "axisAnswerCache") as? [String: String] { cache = saved }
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
                Text("Model").font(.system(size: 20, weight: .bold))
                Text("Axis Brain Is The Fast Default.").font(.system(size: 13)).foregroundStyle(Ice.secondary)
                if models.isEmpty {
                    Text("No Answer From The PC Yet. Check Connection First.").font(.system(size: 14)).foregroundStyle(Ice.secondary)
                }
                ForEach(models, id: \.self) { name in
                    Button { store.ollamaModel = name; showModels = false; prewarm() } label: {
                        HStack {
                            Text(name == "axis-brain" ? "Axis Brain" : name).font(.system(size: 15, weight: .medium)).foregroundStyle(Ice.ink)
                            Spacer()
                            if name == store.ollamaModel { Image(systemName: "checkmark").foregroundStyle(Ice.blue) }
                        }.padding(12).background(Ice.canvas).clipShape(RoundedRectangle(cornerRadius: 16))
                    }.buttonStyle(.plain)
                }
                Spacer()
            }.padding(20).background(Ice.canvas).presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showPinned) {
            NavigationStack {
                Form {
                    Section("Money And Jobs") { TextEditor(text: Binding(get: { store.moneyNote }, set: { store.moneyNote = $0 })).frame(minHeight: 110) }
                    Section("Cruze") { TextEditor(text: Binding(get: { store.cruzeNote }, set: { store.cruzeNote = $0 })).frame(minHeight: 110) }
                }.navigationTitle("Pinned Notes")
            }
        }
        .sheet(isPresented: $showChecklist) { ChecklistSheet() }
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
