import SwiftUI

@main
struct BandNavApp: App {
    @StateObject private var locationManager: LocationManager
    @StateObject private var notifier: BandNotifier
    @StateObject private var voiceGuide: VoiceGuide
    @StateObject private var engine: NavigationEngine

    init() {
        let loc = LocationManager()
        let notif = BandNotifier()
        let voice = VoiceGuide()
        _locationManager = StateObject(wrappedValue: loc)
        _notifier = StateObject(wrappedValue: notif)
        _voiceGuide = StateObject(wrappedValue: voice)
        _engine = StateObject(wrappedValue: NavigationEngine(locationManager: loc, notifier: notif, voiceGuide: voice))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(locationManager)
                .environmentObject(notifier)
                .environmentObject(voiceGuide)
                .environmentObject(engine)
                .onAppear {
                    locationManager.requestPermission()
                    notifier.requestPermission()
                }
        }
    }
}
