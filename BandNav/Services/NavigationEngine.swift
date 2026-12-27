import Foundation
import MapKit
import CoreLocation
import Combine

@MainActor
final class NavigationEngine: ObservableObject {
    @Published var searchQuery: String = ""
    @Published var searchResults: [SearchResultItem] = []
    @Published var isSearching: Bool = false

    @Published var selectedDestination: SearchResultItem?
    @Published var transportMode: TransportMode = .driving
    @Published var activeRoute: MKRoute?
    @Published var steps: [NavStep] = []
    @Published var isCalculatingRoute: Bool = false

    @Published var isNavigating: Bool = false
    @Published var currentStepIndex: Int = 0
    @Published var distanceToNextManeuver: CLLocationDistance = 0
    @Published var remainingDistance: CLLocationDistance = 0
    @Published var remainingTime: TimeInterval = 0
    @Published var isOffRoute: Bool = false
    @Published var errorMessage: String?

    @Published var settings: BandAlertSettings = BandAlertSettings.load() {
        didSet { settings.save() }
    }

    let locationManager: LocationManager
    let notifier: BandNotifier

    private var sentThresholdsForStep: Set<String> = []
    private var lastRerouteDate: Date = .distantPast
    private var routeSpeedEstimate: Double = 8.0 // m/s fallback

    init(locationManager: LocationManager, notifier: BandNotifier) {
        self.locationManager = locationManager
        self.notifier = notifier

        self.locationManager.onLocationUpdate = { [weak self] location in
            Task { @MainActor in
                self?.handleLocationUpdate(location)
            }
        }
    }

    var upcomingStep: NavStep? {
        guard !steps.isEmpty, currentStepIndex < steps.count else { return nil }
        return steps[currentStepIndex]
    }

    func searchPlaces() async {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else {
            searchResults = []
            return
        }

        isSearching = true
        errorMessage = nil

        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        if let loc = locationManager.currentLocation {
            request.region = MKCoordinateRegion(
                center: loc.coordinate,
                latitudinalMeters: 30_000,
                longitudinalMeters: 30_000
            )
        }

        do {
            let search = MKLocalSearch(request: request)
            let response = try await search.start()
            searchResults = response.mapItems.map { item in
                let placemark = item.placemark
                let addressParts = [placemark.thoroughfare, placemark.subLocality, placemark.locality]
                    .compactMap { $0 }
                    .filter { !$0.isEmpty }
                let subtitle = addressParts.isEmpty ? (placemark.title ?? "") : addressParts.joined(separator: ", ")
                return SearchResultItem(
                    name: item.name ?? "Lokasi Tanpa Nama",
                    subtitle: subtitle,
                    coordinate: placemark.coordinate,
                    mapItem: item
                )
            }
        } catch {
            errorMessage = "Pencarian gagal: \(error.localizedDescription)"
            searchResults = []
        }

        isSearching = false
    }

    func selectDestination(_ item: SearchResultItem) async {
        selectedDestination = item
        await calculateRoute(to: item)
    }

    func calculateRoute(to destination: SearchResultItem) async {
        guard let userLocation = locationManager.currentLocation else {
            errorMessage = "Menunggu sinyal GPS iPhone..."
            return
        }

        isCalculatingRoute = true
        errorMessage = nil

        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: userLocation.coordinate))
        request.destination = destination.mapItem
        request.transportType = transportMode.mkTransportType
        request.requestsAlternateRoutes = false

        do {
            let directions = MKDirections(request: request)
            let response = try await directions.calculate()
            guard let route = response.routes.first else {
                errorMessage = "Rute tidak ditemukan."
                isCalculatingRoute = false
                return
            }

            applyRoute(route, destination: destination)
        } catch {
            errorMessage = "Gagal menghitung rute: \(error.localizedDescription)"
        }

        isCalculatingRoute = false
    }

    private func applyRoute(_ route: MKRoute, destination: SearchResultItem) {
        activeRoute = route
        remainingDistance = route.distance
        remainingTime = route.expectedTravelTime
        routeSpeedEstimate = max(1.4, route.distance / max(1.0, route.expectedTravelTime))

        // Build actionable steps: skip empty initial step 0 if there are subsequent steps
        var parsedSteps: [NavStep] = []
        for (idx, step) in route.steps.enumerated() {
            let text = step.instructions.trimmingCharacters(in: .whitespacesAndNewlines)
            if idx == 0 && text.isEmpty && route.steps.count > 1 {
                continue
            }
            let coord = firstCoordinate(of: step.polyline) ?? destination.coordinate
            let instructionText = text.isEmpty ? "Ikuti rute" : text
            parsedSteps.append(
                NavStep(
                    id: parsedSteps.count,
                    instructions: instructionText,
                    distance: step.distance,
                    maneuverCoordinate: coord,
                    maneuver: DirectionManeuver.parse(from: instructionText)
                )
            )
        }

        // Ensure final arrival step exists
        if let last = parsedSteps.last, last.maneuver.shortLabel != "Tiba di Tujuan" {
            parsedSteps.append(
                NavStep(
                    id: parsedSteps.count,
                    instructions: "Tiba di \(destination.name)",
                    distance: 0,
                    maneuverCoordinate: destination.coordinate,
                    maneuver: DirectionManeuver(emoji: "🏁", sfSymbol: "flag.checkered", shortLabel: "Tiba di Tujuan", bandTag: "TIBA")
                )
            )
        }

        steps = parsedSteps
        currentStepIndex = 0
        sentThresholdsForStep.removeAll()
        isOffRoute = false

        if let userLoc = locationManager.currentLocation, let first = upcomingStep {
            distanceToNextManeuver = userLoc.distance(from: CLLocation(latitude: first.maneuverCoordinate.latitude, longitude: first.maneuverCoordinate.longitude))
        }
    }

    func startNavigation() {
        guard let destination = selectedDestination, activeRoute != nil, !steps.isEmpty else { return }
        isNavigating = true
        currentStepIndex = 0
        sentThresholdsForStep.removeAll()
        locationManager.setNavigationMode(true)
        notifier.requestPermission()

        notifier.sendStatusAlert(
            title: "🧭 Navigasi Dimulai",
            body: "Tujuan: \(destination.name) • \(NavFormatter.distance(remainingDistance)) (\(NavFormatter.duration(remainingTime)))",
            soundEnabled: settings.soundEnabled
        )

        if let loc = locationManager.currentLocation {
            handleLocationUpdate(loc)
        }
    }

    func stopNavigation() {
        isNavigating = false
        isOffRoute = false
        locationManager.setNavigationMode(false)
        notifier.clearNotifications()
    }

    func clearRoute() {
        stopNavigation()
        activeRoute = nil
        selectedDestination = nil
        steps = []
        currentStepIndex = 0
        distanceToNextManeuver = 0
        remainingDistance = 0
        remainingTime = 0
    }

    private func handleLocationUpdate(_ location: CLLocation) {
        guard isNavigating, let destination = selectedDestination, let route = activeRoute, !steps.isEmpty else {
            return
        }

        // 1. Check arrival at destination
        let destLoc = CLLocation(latitude: destination.coordinate.latitude, longitude: destination.coordinate.longitude)
        let distToDestination = location.distance(from: destLoc)
        if distToDestination <= 30 {
            notifier.sendStatusAlert(
                title: "🏁 Tiba di Tujuan",
                body: destination.name,
                soundEnabled: settings.soundEnabled
            )
            stopNavigation()
            return
        }

        // 2. Advance step if we reached the current maneuver point
        while currentStepIndex < steps.count - 1 {
            let step = steps[currentStepIndex]
            let stepLoc = CLLocation(latitude: step.maneuverCoordinate.latitude, longitude: step.maneuverCoordinate.longitude)
            let dist = location.distance(from: stepLoc)
            if dist <= 25 {
                currentStepIndex += 1
                sentThresholdsForStep.removeAll()
            } else {
                break
            }
        }

        guard let nextStep = upcomingStep else { return }
        let maneuverLoc = CLLocation(latitude: nextStep.maneuverCoordinate.latitude, longitude: nextStep.maneuverCoordinate.longitude)
        let distToManeuver = location.distance(from: maneuverLoc)
        distanceToNextManeuver = distToManeuver

        // Estimate remaining distance & time
        let trailingStepsDistance = steps.dropFirst(min(currentStepIndex + 1, steps.count)).reduce(0.0) { $0 + $1.distance }
        remainingDistance = distToManeuver + trailingStepsDistance
        let currentSpeed = location.speed > 1.5 ? location.speed : routeSpeedEstimate
        remainingTime = remainingDistance / max(1.4, currentSpeed)

        // 3. Fire smart threshold notifications to Huawei Band 11
        evaluateBandAlerts(for: nextStep, distance: distToManeuver)

        // 4. Off-route check & auto-reroute
        if settings.autoReroute {
            let distToPolyline = minimumDistance(from: location, to: route.polyline)
            isOffRoute = distToPolyline > 65
            if isOffRoute && Date().timeIntervalSince(lastRerouteDate) > 15 {
                lastRerouteDate = Date()
                Task {
                    await reroute(to: destination)
                }
            }
        }
    }

    private func evaluateBandAlerts(for step: NavStep, distance: CLLocationDistance) {
        let thresholds: [(key: String, meters: Double)] = [
            ("near", settings.nearThresholdMeters),
            ("mid", settings.midThresholdMeters),
            ("far", settings.farThresholdMeters)
        ]

        // Trigger the tightest threshold currently met that hasn't been sent yet for this step
        for threshold in thresholds {
            let token = "\(step.id)_\(threshold.key)"
            if distance <= threshold.meters && !sentThresholdsForStep.contains(token) {
                // Mark this and larger thresholds as sent so we never fire backwards
                for t in thresholds where t.meters >= threshold.meters {
                    sentThresholdsForStep.insert("\(step.id)_\(t.key)")
                }
                notifier.sendTurnAlert(
                    maneuver: step.maneuver,
                    distanceToManeuver: distance,
                    instruction: step.instructions,
                    remainingDistance: remainingDistance,
                    remainingTime: remainingTime,
                    soundEnabled: settings.soundEnabled
                )
                return
            }
        }

        // Also send initial alert once when entering a new step if farther than farThreshold
        let initialToken = "\(step.id)_init"
        if !sentThresholdsForStep.contains(initialToken) && distance > settings.farThresholdMeters {
            sentThresholdsForStep.insert(initialToken)
            notifier.sendTurnAlert(
                maneuver: step.maneuver,
                distanceToManeuver: distance,
                instruction: step.instructions,
                remainingDistance: remainingDistance,
                remainingTime: remainingTime,
                soundEnabled: settings.soundEnabled
            )
        }
    }

    private func reroute(to destination: SearchResultItem) async {
        await calculateRoute(to: destination)
        if activeRoute != nil {
            notifier.sendStatusAlert(
                title: "🔄 Rute Diperbarui",
                body: "Mengikuti jalur baru ke \(destination.name)",
                soundEnabled: settings.soundEnabled
            )
        }
    }

    private func firstCoordinate(of polyline: MKPolyline) -> CLLocationCoordinate2D? {
        guard polyline.pointCount > 0 else { return nil }
        return polyline.points()[0].coordinate
    }

    private func minimumDistance(from location: CLLocation, to polyline: MKPolyline) -> CLLocationDistance {
        let count = polyline.pointCount
        guard count > 0 else { return 0 }
        let points = polyline.points()
        let userPoint = MKMapPoint(location.coordinate)
        var minDist = CLLocationDistance.greatestFiniteMagnitude
        // Sample points (step by 1 for short polylines, or stride for very long ones)
        let strideStep = max(1, count / 400)
        var i = 0
        while i < count {
            let d = userPoint.distance(to: points[i])
            if d < minDist { minDist = d }
            i += strideStep
        }
        return minDist
    }
}
