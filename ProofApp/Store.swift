import SwiftUI
import UIKit

struct DeviceItem: Identifiable {
    var id: String { name }
    var name: String
    var icon: String
    var detail: String
    var checkURL: String?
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

final class PanelStore: ObservableObject {
    @AppStorage("pcAddress") var pcAddress = "10.0.0.65"
    @AppStorage("tvAddress") var tvAddress = "10.0.0.10"
    @AppStorage("ollamaModel") var ollamaModel = "qwen2.5:1.5b"
    @AppStorage("nextMove") var nextMove = "Tap to set your next move"
    @AppStorage("pushupsToday") var pushupsToday = 0
    @AppStorage("pushupsDay") var pushupsDay = ""
    @AppStorage("moneyNote") var moneyNote = ""
    @AppStorage("cruzeNote") var cruzeNote = ""
    @Published var checks: [String: CheckState] = [:]

    var devices: [DeviceItem] {
        [
            DeviceItem(name: "Mini PC", icon: "desktopcomputer", detail: "WacOS, Relay, Ollama", checkURL: "http://\(pcAddress):11434/api/tags"),
            DeviceItem(name: "A16", icon: "cpu", detail: "Kayden Home", checkURL: nil),
            DeviceItem(name: "iPhone", icon: "iphone", detail: batteryText, checkURL: nil),
            DeviceItem(name: "PS4", icon: "gamecontroller", detail: "nexHEN", checkURL: nil),
            DeviceItem(name: "TV", icon: "tv", detail: "CleanFrame", checkURL: "http://\(tvAddress)"),
            DeviceItem(name: "Network", icon: "wifi", detail: "Ward HQ", checkURL: "http://\(pcAddress)"),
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
        guard let raw = device.checkURL, let url = URL(string: raw) else {
            checks[device.name] = .unknown
            return
        }
        checks[device.name] = .checking
        var request = URLRequest(url: url)
        request.timeoutInterval = 4
        URLSession.shared.dataTask(with: request) { [weak self] _, response, error in
            DispatchQueue.main.async {
                if error == nil, response != nil {
                    self?.checks[device.name] = .online
                } else {
                    self?.checks[device.name] = .offline
                }
            }
        }.resume()
    }

    func checkAll() {
        for device in devices { check(device) }
        rollPushupDay()
    }

    func rollPushupDay() {
        let today = Self.dayKey()
        if pushupsDay != today {
            pushupsDay = today
            pushupsToday = 0
        }
    }

    static func dayKey() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }
}
