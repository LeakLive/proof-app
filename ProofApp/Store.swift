import SwiftUI
import UIKit
import Observation
import Network

struct DeviceItem: Identifiable {
    var id: String { name }
    var name: String
    var icon: String
    var detail: String
    var host: String?
    var port: UInt16?
}

enum CheckState: Equatable {
    case unknown
    case checking
    case online
    case offline
    var label: String {
        switch self {
        case .unknown: return "Not checked"
        case .checking: return "Checking"
        case .online: return "Online"
        case .offline: return "No answer"
        }
    }
    var color: Color {
        switch self {
        case .online: return Color(red: 0.18, green: 0.45, blue: 0.28)
        case .checking: return AxisTokens.terracotta
        case .offline: return AxisTokens.deepRed
        case .unknown: return .gray
        }
    }
}

@Observable
final class PanelStore {
    var pcAddress: String { didSet { save("pcAddress", pcAddress) } }
    var tvAddress: String { didSet { save("tvAddress", tvAddress) } }
    var a16Address: String { didSet { save("a16Address", a16Address) } }
    var ps4Address: String { didSet { save("ps4Address", ps4Address) } }
    var ollamaModel: String { didSet { save("ollamaModel", ollamaModel) } }
    var nextMove: String { didSet { save("nextMove", nextMove) } }
    var moneyNote: String { didSet { save("moneyNote", moneyNote) } }
    var cruzeNote: String { didSet { save("cruzeNote", cruzeNote) } }
    var pushupsToday: Int { didSet { UserDefaults.standard.set(pushupsToday, forKey: "pushupsToday") } }
    var pushupGoal: Int { didSet { UserDefaults.standard.set(pushupGoal, forKey: "pushupGoal") } }
    var checks: [String: CheckState] = [:]
    var lastChecked: Date?
    var hubCode: String { didSet { save("hubCode", hubCode) } }
    var hubResult: String = "Hub not checked yet. Your mini PC runs the hub, Axis sends it safe actions."
    var hubBusy = false
    var availableModels: [String] = []

    init() {
        let d = UserDefaults.standard
        pcAddress = d.string(forKey: "pcAddress") ?? "10.0.0.65"
        tvAddress = d.string(forKey: "tvAddress") ?? "10.0.0.10"
        a16Address = d.string(forKey: "a16Address") ?? "10.0.0.89"
        ps4Address = d.string(forKey: "ps4Address") ?? "10.0.0.160"
        ollamaModel = d.string(forKey: "ollamaModel") ?? "axis-brain"
        nextMove = d.string(forKey: "nextMove") ?? "Tap to set your next move"
        moneyNote = d.string(forKey: "moneyNote") ?? ""
        cruzeNote = d.string(forKey: "cruzeNote") ?? ""
        pushupsToday = d.integer(forKey: "pushupsToday")
        pushupGoal = d.object(forKey: "pushupGoal") as? Int ?? 50
        hubCode = d.string(forKey: "hubCode") ?? ""
        // Instant open: last known status shows immediately, fresh checks run behind it.
        if let saved = d.dictionary(forKey: "cachedChecks") as? [String: String] {
            for (name, raw) in saved {
                checks[name] = raw == "online" ? .online : .offline
            }
        }
        rollPushupDay()
    }

    private func save(_ key: String, _ value: String) {
        UserDefaults.standard.set(value, forKey: key)
    }

    var devices: [DeviceItem] {
        [
            DeviceItem(name: "Mini PC", icon: "desktopcomputer", detail: "WacOS, Relay, Ollama", host: pcAddress, port: 11434),
            DeviceItem(name: "A16", icon: "cpu", detail: a16Address.isEmpty ? "Kayden Home, add address in Devices" : "Kayden Home", host: a16Address.isEmpty ? nil : a16Address, port: 5555),
            DeviceItem(name: "iPhone", icon: "iphone", detail: batteryText, host: nil, port: nil),
            DeviceItem(name: "PS4", icon: "gamecontroller", detail: ps4Address.isEmpty ? "nexHEN, add address in Devices" : "nexHEN", host: ps4Address.isEmpty ? nil : ps4Address, port: 2121),
            DeviceItem(name: "TV", icon: "tv", detail: "CleanFrame", host: tvAddress, port: 80),
            DeviceItem(name: "Network", icon: "wifi", detail: "Ward HQ", host: pcAddress, port: 445),
        ]
    }

    var batteryText: String {
        UIDevice.current.isBatteryMonitoringEnabled = true
        let level = UIDevice.current.batteryLevel
        if level < 0 { return "This phone" }
        let pct = Int(level * 100)
        let charging = UIDevice.current.batteryState == .charging || UIDevice.current.batteryState == .full
        return charging ? "Charging \(pct)%" : "Battery \(pct)%"
    }

    func state(for device: DeviceItem) -> CheckState {
        if device.name == "iPhone" { return .online }
        return checks[device.name] ?? .unknown
    }

    // Real connection check: try every port the device actually listens on.
    // Online if any one answers. One closed port never means the device is off.
    func ports(for device: DeviceItem) -> [UInt16] {
        switch device.name {
        case "Mini PC": return [11434, 445, 3389]
        case "A16": return [5555, 8022]
        case "PS4": return [2121, 9020, 9090]
        case "TV": return [7345, 8008, 80, 443]
        case "Network": return [80, 443]
        default: return device.port.map { [$0] } ?? []
        }
    }

    func check(_ device: DeviceItem) {
        let host = device.name == "Network" ? "10.0.0.1" : device.host
        guard let host, !host.isEmpty else {
            checks[device.name] = .unknown
            return
        }
        checks[device.name] = .checking
        let ports = ports(for: device)
        var remaining = ports.count
        var finished = false
        let finish: (CheckState) -> Void = { [weak self] state in
            guard !finished else { return }
            finished = true
            DispatchQueue.main.async {
                self?.checks[device.name] = state
                self?.lastChecked = Date()
                var saved = UserDefaults.standard.dictionary(forKey: "cachedChecks") as? [String: String] ?? [:]
                saved[device.name] = state == .online ? "online" : "offline"
                UserDefaults.standard.set(saved, forKey: "cachedChecks")
            }
        }
        for port in ports {
            guard let nwPort = NWEndpoint.Port(rawValue: port) else { continue }
            let connection = NWConnection(host: NWEndpoint.Host(host), port: nwPort, using: .tcp)
            var settled = false
            connection.stateUpdateHandler = { state in
                guard !settled else { return }
                switch state {
                case .ready:
                    settled = true
                    finish(.online)
                    connection.cancel()
                case .failed, .cancelled:
                    settled = true
                    remaining -= 1
                    if remaining <= 0 { finish(.offline) }
                default:
                    break
                }
            }
            connection.start(queue: .global(qos: .utility))
            DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 1.5) {
                guard !settled else { return }
                settled = true
                remaining -= 1
                if remaining <= 0 { finish(.offline) }
                connection.cancel()
            }
        }
    }

    func checkAll() {
        for device in devices { check(device) }
        rollPushupDay()
        fetchModels()
    }

    func fetchModels() {
        guard let url = URL(string: "http://\(pcAddress):11434/api/tags") else { return }
        var request = URLRequest(url: url)
        request.timeoutInterval = 5
        URLSession.shared.dataTask(with: request) { [weak self] data, _, error in
            guard error == nil, let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let models = json["models"] as? [[String: Any]] else { return }
            let names = models.compactMap { $0["name"] as? String }
            DispatchQueue.main.async { self?.availableModels = names }
        }.resume()
    }

    func rollPushupDay() {
        let d = UserDefaults.standard
        let today = Self.dayKey()
        let savedDay = d.string(forKey: "pushupsDay") ?? ""
        if savedDay != today {
            if !savedDay.isEmpty {
                var history = d.dictionary(forKey: "pushupHistory") as? [String: Int] ?? [:]
                history[savedDay] = pushupsToday
                d.set(history, forKey: "pushupHistory")
            }
            d.set(today, forKey: "pushupsDay")
            pushupsToday = 0
        }
    }

    var pushupHistory: [(String, Int)] {
        let history = UserDefaults.standard.dictionary(forKey: "pushupHistory") as? [String: Int] ?? [:]
        return history.sorted { $0.key > $1.key }.prefix(7).map { ($0.key, $0.value) }
    }

    static func dayKey() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }
}

extension PanelStore {
    // Direct input and output: Axis sends one safe action to the hub on the mini PC.
    // The hub does the work on the real device and answers with what happened.
    func hubAction(_ action: String, label: String) {
        hubBusy = true
        hubResult = "Sending: \(label)..."
        guard let url = URL(string: "http://\(pcAddress):8766/action") else {
            hubBusy = false
            hubResult = "Bad PC address. Fix it in Devices."
            return
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 8
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if !hubCode.isEmpty { request.setValue(hubCode, forHTTPHeaderField: "X-Axis-Code") }
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["action": action])
        URLSession.shared.dataTask(with: request) { [weak self] data, _, error in
            DispatchQueue.main.async {
                self?.hubBusy = false
                if error != nil {
                    self?.hubResult = "Hub did not answer at \(self?.pcAddress ?? ""):8766. The hub program on your mini PC is not running yet. Elena sets it up with you, then these buttons control your devices for real."
                    return
                }
                if let data = data,
                   let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let message = json["message"] as? String {
                    self?.hubResult = message
                } else {
                    self?.hubResult = "Hub answered. \(label) sent."
                }
            }
        }.resume()
    }
}
