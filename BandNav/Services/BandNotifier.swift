import Foundation
import UserNotifications
import CoreLocation

final class BandNotifier: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    @Published var isAuthorized: Bool = false
    @Published var lastSentSummary: String = "Belum ada notifikasi terkirim"

    private let center = UNUserNotificationCenter.current()
    private let activeTurnNotificationId = "bandnav.active.turn"
    private let statusNotificationId = "bandnav.status"

    override init() {
        super.init()
        center.delegate = self
        refreshAuthorizationStatus()
    }

    func requestPermission() {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { [weak self] granted, _ in
            DispatchQueue.main.async {
                self?.isAuthorized = granted
            }
        }
    }

    func refreshAuthorizationStatus() {
        center.getNotificationSettings { [weak self] settings in
            DispatchQueue.main.async {
                self?.isAuthorized = (settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional)
            }
        }
    }

    func sendTurnAlert(
        maneuver: DirectionManeuver,
        distanceToManeuver: CLLocationDistance,
        instruction: String,
        remainingDistance: CLLocationDistance,
        remainingTime: TimeInterval,
        soundEnabled: Bool,
        isTurnNow: Bool = false
    ) {
        let distCompact = NavFormatter.compactDistance(distanceToManeuver)
        let title: String
        if maneuver.bandTag == "TIBA" {
            title = "\(maneuver.emoji) TIBA DI TUJUAN"
        } else if isTurnNow {
            title = "\(maneuver.emoji) \(maneuver.bandTag) SEKARANG!"
        } else {
            title = "\(maneuver.emoji) \(distCompact) \(maneuver.bandTag)"
        }

        let road = DirectionManeuver.cleanRoadName(from: instruction)
        let remDist = NavFormatter.distance(remainingDistance)
        let remDur = NavFormatter.duration(remainingTime)
        let etaText = NavFormatter.eta(remainingTime)

        var lines: [String] = []
        if !road.isEmpty {
            lines.append("📍 \(road)")
        }
        lines.append("🛣️ \(remDist) • \(remDur)")
        lines.append("⏱️ Tiba \(etaText)")

        deliverNotification(
            identifier: activeTurnNotificationId,
            title: title,
            body: lines.joined(separator: "\n"),
            soundEnabled: soundEnabled,
            delay: 0.1
        )
    }

    func sendStatusAlert(title: String, body: String, soundEnabled: Bool) {
        deliverNotification(
            identifier: statusNotificationId,
            title: title,
            body: body,
            soundEnabled: soundEnabled,
            delay: 0.1
        )
    }

    func sendTestNotification(delaySeconds: TimeInterval) {
        let title = "➡️ 150m KANAN"
        let body = "📍 Jl. Sudirman\n🛣️ 2.4 km • 8 mnt\n⏱️ Tiba \(NavFormatter.eta(480))"
        deliverNotification(
            identifier: "bandnav.test.\(Int(Date().timeIntervalSince1970))",
            title: title,
            body: body,
            soundEnabled: true,
            delay: max(0.5, delaySeconds)
        )
    }

    func clearNotifications() {
        center.removeAllDeliveredNotifications()
        center.removeAllPendingNotificationRequests()
    }

    private func deliverNotification(
        identifier: String,
        title: String,
        body: String,
        soundEnabled: Bool,
        delay: TimeInterval
    ) {
        // Remove previous delivered notification with same ID so iOS ANCS pushes a fresh alert to Huawei Band 11
        center.removeDeliveredNotifications(withIdentifiers: [identifier])

        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.interruptionLevel = .active
        if soundEnabled {
            content.sound = .default
        }

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(0.1, delay), repeats: false)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)

        center.add(request) { [weak self] error in
            DispatchQueue.main.async {
                if let error = error {
                    self?.lastSentSummary = "Gagal kirim: \(error.localizedDescription)"
                } else {
                    self?.lastSentSummary = "\(title) — \(body.replacingOccurrences(of: "\n", with: " | "))"
                }
            }
        }
    }

    // Show banner even while app is open in foreground (useful for previewing alerts)
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound, .list])
    }
}
