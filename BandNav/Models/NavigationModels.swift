import Foundation
import MapKit
import CoreLocation

enum TransportMode: String, CaseIterable, Identifiable {
    case driving
    case walking

    var id: String { rawValue }

    var title: String {
        switch self {
        case .driving: return "Kendaraan"
        case .walking: return "Jalan Kaki"
        }
    }

    var icon: String {
        switch self {
        case .driving: return "car.fill"
        case .walking: return "figure.walk"
        }
    }

    var mkTransportType: MKDirectionsTransportType {
        switch self {
        case .driving: return .automobile
        case .walking: return .walking
        }
    }
}

struct DirectionManeuver: Equatable {
    let emoji: String
    let sfSymbol: String
    let shortLabel: String
    let bandTag: String

    static func parse(from instructions: String) -> DirectionManeuver {
        let text = instructions.lowercased()

        if text.contains("arrive") || text.contains("destination") || text.contains("tiba") || text.contains("tujuan") {
            return DirectionManeuver(emoji: "🏁", sfSymbol: "flag.checkered", shortLabel: "Tiba di Tujuan", bandTag: "TIBA")
        }
        if text.contains("u-turn") || text.contains("uturn") || text.contains("putar balik") {
            return DirectionManeuver(emoji: "↪️", sfSymbol: "arrow.uturn.down", shortLabel: "Putar Balik", bandTag: "PUTAR BALIK")
        }
        if text.contains("roundabout") || text.contains("rotary") || text.contains("bundaran") {
            return DirectionManeuver(emoji: "🔄", sfSymbol: "arrow.triangle.2.circlepath", shortLabel: "Bundaran", bandTag: "BUNDARAN")
        }
        if text.contains("slight right") || text.contains("keep right") || text.contains("serong kanan") || text.contains("tetap di kanan") {
            return DirectionManeuver(emoji: "↗️", sfSymbol: "arrow.up.right", shortLabel: "Serong Kanan", bandTag: "SERONG KANAN")
        }
        if text.contains("slight left") || text.contains("keep left") || text.contains("serong kiri") || text.contains("tetap di kiri") {
            return DirectionManeuver(emoji: "↖️", sfSymbol: "arrow.up.left", shortLabel: "Serong Kiri", bandTag: "SERONG KIRI")
        }
        if text.contains("right") || text.contains("kanan") {
            return DirectionManeuver(emoji: "➡️", sfSymbol: "arrow.turn.up.right", shortLabel: "Belok Kanan", bandTag: "KANAN")
        }
        if text.contains("left") || text.contains("kiri") {
            return DirectionManeuver(emoji: "⬅️", sfSymbol: "arrow.turn.up.left", shortLabel: "Belok Kiri", bandTag: "KIRI")
        }
        if text.contains("exit") || text.contains("keluar") {
            return DirectionManeuver(emoji: "↗️", sfSymbol: "arrow.up.right.square", shortLabel: "Keluar", bandTag: "KELUAR")
        }
        if text.contains("merge") || text.contains("gabung") {
            return DirectionManeuver(emoji: "🔀", sfSymbol: "arrow.merge", shortLabel: "Gabung Jalur", bandTag: "GABUNG")
        }
        return DirectionManeuver(emoji: "⬆️", sfSymbol: "arrow.up", shortLabel: "Lurus", bandTag: "LURUS")
    }

    static func cleanRoadName(from instructions: String) -> String {
        let trimmed = instructions.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }

        let prefixes = [
            "Turn slight right onto ", "Turn slight left onto ",
            "Turn sharp right onto ", "Turn sharp left onto ",
            "Turn right onto ", "Turn left onto ",
            "Keep right onto ", "Keep left onto ",
            "Continue onto ", "Head onto ", "Merge onto ",
            "Belok kanan ke ", "Belok kiri ke ",
            "Serong kanan ke ", "Serong kiri ke ",
            "Tetap di kanan ke ", "Tetap di kiri ke ",
            "Lanjutkan ke ", "Masuk ke "
        ]

        for prefix in prefixes {
            if trimmed.lowercased().hasPrefix(prefix.lowercased()) {
                let road = String(trimmed.dropFirst(prefix.count)).trimmingCharacters(in: .whitespacesAndNewlines)
                if !road.isEmpty { return road }
            }
        }
        return trimmed
    }
}

struct NavStep: Identifiable {
    let id: Int
    let instructions: String
    let distance: CLLocationDistance
    let maneuverCoordinate: CLLocationCoordinate2D
    let maneuver: DirectionManeuver
}

struct SearchResultItem: Identifiable {
    let id = UUID()
    let name: String
    let subtitle: String
    let coordinate: CLLocationCoordinate2D
    let mapItem: MKMapItem
}

struct BandAlertSettings: Codable, Equatable {
    var farThresholdMeters: Double = 500
    var midThresholdMeters: Double = 150
    var nearThresholdMeters: Double = 50
    var nowThresholdMeters: Double = 20
    var soundEnabled: Bool = true
    var voiceEnabled: Bool = true
    var autoReroute: Bool = true

    private static let storageKey = "BandNav.BandAlertSettings.v2"

    static func load() -> BandAlertSettings {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode(BandAlertSettings.self, from: data) else {
            return BandAlertSettings()
        }
        return decoded
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        }
    }
}

enum NavFormatter {
    static func distance(_ meters: CLLocationDistance) -> String {
        let clamped = max(0, meters)
        if clamped < 1000 {
            let rounded = Int((clamped / 10.0).rounded() * 10)
            return "\(max(10, rounded)) m"
        } else {
            let km = clamped / 1000.0
            return String(format: "%.1f km", km)
        }
    }

    static func compactDistance(_ meters: CLLocationDistance) -> String {
        let clamped = max(0, meters)
        if clamped < 1000 {
            let rounded = Int((clamped / 10.0).rounded() * 10)
            return "\(max(10, rounded))m"
        } else {
            let km = clamped / 1000.0
            return String(format: "%.1fkm", km)
        }
    }

    static func duration(_ seconds: TimeInterval) -> String {
        let mins = max(1, Int((seconds / 60.0).rounded()))
        if mins < 60 {
            return "\(mins) mnt"
        }
        let hours = mins / 60
        let remMins = mins % 60
        return remMins == 0 ? "\(hours) jam" : "\(hours) jam \(remMins) mnt"
    }

    static func eta(_ remainingSeconds: TimeInterval) -> String {
        let date = Date().addingTimeInterval(max(0, remainingSeconds))
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
}
