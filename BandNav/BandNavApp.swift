import SwiftUI

@main
struct BandNavApp: App {
    @StateObject private var locationManager: LocationManager
    @StateObject private var notifier: BandNotifier
    @StateObject private var engine: NavigationEngine

    init() {
        let loc = LocationManager()
        let notif = BandNotifier()
        _locationManager = StateObject(wrappedValue: loc)
        _notifier = StateObject(wrappedValue: notif)
        _engine = StateObject(wrappedValue: NavigationEngine(locationManager: loc, notifier: notif))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(locationManager)
                .environmentObject(notifier)
                .environmentObject(engine)
                .onAppear {
                    locationManager.requestPermission()
                    notifier.requestPermission()
                }
        }
    }
}
