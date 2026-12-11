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
        case .online: return .green
        case .checking: return .orange
        case .offline: return .red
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
    var availableModels: [String] = []

    init() {
        let d = UserDefaults.standard
        pcAddress = d.string(forKey: "pcAddress") ?? "10.0.0.65"
        tvAddress = d.string(forKey: "tvAddress") ?? "10.0.0.10"
        a16Address = d.string(forKey: "a16Address") ?? ""
        ps4Address = d.string(forKey: "ps4Address") ?? ""
        ollamaModel = d.string(forKey: "ollamaModel") ?? "qwen2.5:1.5b"
        nextMove = d.string(forKey: "nextMove") ?? "Tap to set your next move"
        moneyNote = d.string(forKey: "moneyNote") ?? ""
        cruzeNote = d.string(forKey: "cruzeNote") ?? ""
        pushupsToday = d.integer(forKey: "pushupsToday")
        pushupGoal = d.object(forKey: "pushupGoal") as? Int ?? 50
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

    func check(_ device: DeviceItem) {
        guard let host = device.host, !host.isEmpty, let port = device.port,
              let nwPort = NWEndpoint.Port(rawValue: port) else {
            checks[device.name] = .unknown
            return
        }
        checks[device.name] = .checking
        let connection = NWConnection(host: NWEndpoint.Host(host), port: nwPort, using: .tcp)
        var finished = false
        let finish: (CheckState) -> Void = { [weak self] state in
            guard !finished else { return }
            finished = true
            DispatchQueue.main.async {
                self?.checks[device.name] = state
                self?.lastChecked = Date()
            }
            connection.cancel()
        }
        connection.stateUpdateHandler = { state in
            switch state {
            case .ready: finish(.online)
            case .failed, .cancelled: finish(.offline)
            default: break
            }
        }
        connection.start(queue: .global(qos: .utility))
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 4) {
            finish(.offline)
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
