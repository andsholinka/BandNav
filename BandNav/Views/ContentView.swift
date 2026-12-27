import SwiftUI
import MapKit

struct ContentView: View {
    @EnvironmentObject private var locationManager: LocationManager
    @EnvironmentObject private var notifier: BandNotifier
    @EnvironmentObject private var engine: NavigationEngine

    @State private var cameraPosition: MapCameraPosition = .userLocation(fallback: .automatic)
    @State private var showSearchSheet = false
    @State private var showSettingsSheet = false
    @State private var showStepsSheet = false
    @State private var testFeedbackMessage: String?

    var body: some View {
        ZStack {
            mapLayer

            VStack(spacing: 12) {
                topOverlay
                Spacer()
                bottomCard
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .sheet(isPresented: $showSearchSheet) {
            SearchSheetView(isPresented: $showSearchSheet) { item in
                Task {
                    await engine.selectDestination(item)
                    focusOnRoute()
                }
            }
        }
        .sheet(isPresented: $showSettingsSheet) {
            SettingsView()
        }
        .sheet(isPresented: $showStepsSheet) {
            StepsListSheetView()
        }
        .alert("Info", isPresented: Binding(
            get: { testFeedbackMessage != nil },
            set: { if !$0 { testFeedbackMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(testFeedbackMessage ?? "")
        }
    }

    private var mapLayer: some View {
        Map(position: $cameraPosition) {
            UserAnnotation()

            if let destination = engine.selectedDestination {
                Marker(destination.name, coordinate: destination.coordinate)
                    .tint(.red)
            }

            if let route = engine.activeRoute {
                MapPolyline(route.polyline)
                    .stroke(.blue, style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
            }
        }
        .mapControls {
            MapUserLocationButton()
            MapCompass()
            MapScaleView()
        }
        .ignoresSafeArea(edges: .bottom)
    }

    @ViewBuilder
    private var topOverlay: some View {
        if engine.isNavigating, let step = engine.upcomingStep {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 14) {
                    Image(systemName: step.maneuver.sfSymbol)
                        .font(.system(size: 32, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 52, height: 52)
                        .background(Color.blue)
                        .clipShape(RoundedRectangle(cornerRadius: 14))

                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(NavFormatter.distance(engine.distanceToNextManeuver)) • \(step.maneuver.shortLabel)")
                            .font(.headline)
                            .foregroundStyle(.primary)

                        Text(step.instructions)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }

                    Spacer()
                }

                if engine.isOffRoute {
                    Label("Keluar jalur — menghitung ulang rute...", systemImage: "arrow.triangle.2.circlepath")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.orange)
                }
            }
            .padding(14)
            .background(.ultraThickMaterial, in: RoundedRectangle(cornerRadius: 18))
            .shadow(radius: 6)
        } else {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("BandNav")
                        .font(.title3.bold())
                    Text("Navigasi Huawei Band 11")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button {
                    showSettingsSheet = true
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 18))
                        .padding(10)
                        .background(.ultraThickMaterial, in: Circle())
                }
                .accessibilityLabel("Pengaturan")
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(.ultraThickMaterial, in: RoundedRectangle(cornerRadius: 16))
            .shadow(radius: 4)
        }
    }

    private var bottomCard: some View {
        VStack(spacing: 12) {
            if let error = engine.errorMessage ?? locationManager.locationError {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.primary)
                    Spacer()
                }
                .padding(10)
                .background(Color.orange.opacity(0.15), in: RoundedRectangle(cornerRadius: 10))
            }

            if engine.isNavigating {
                activeNavigationControls
            } else if let destination = engine.selectedDestination, let route = engine.activeRoute {
                routePreviewControls(destination: destination, route: route)
            } else {
                idleControls
            }
        }
        .padding(16)
        .background(.ultraThickMaterial, in: RoundedRectangle(cornerRadius: 22))
        .shadow(radius: 8)
    }

    private var idleControls: some View {
        VStack(spacing: 12) {
            Button {
                showSearchSheet = true
            } label: {
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.blue)
                    Text("Mau pergi ke mana?")
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .padding(14)
                .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 14))
            }

            Picker("Mode", selection: $engine.transportMode) {
                ForEach(TransportMode.allCases) { mode in
                    Label(mode.title, systemImage: mode.icon).tag(mode)
                }
            }
            .pickerStyle(.segmented)

            HStack(spacing: 10) {
                Button {
                    notifier.sendTestNotification(delaySeconds: 5)
                    testFeedbackMessage = "Notifikasi tes akan dikirim dalam 5 detik. Segera kunci layar iPhone 15 kamu agar muncul di Huawei Band 11!"
                } label: {
                    Label("Tes Band (5 dtk)", systemImage: "applewatch.radiowaves.left.and.right")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.bordered)
                .tint(.blue)

                Button {
                    cameraPosition = .userLocation(fallback: .automatic)
                } label: {
                    Image(systemName: "location.fill")
                        .padding(.vertical, 10)
                        .padding(.horizontal, 14)
                }
                .buttonStyle(.bordered)
            }
        }
    }

    private func routePreviewControls(destination: SearchResultItem, route: MKRoute) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(destination.name)
                        .font(.headline)
                        .lineLimit(1)
                    Text("\(NavFormatter.distance(route.distance)) • \(NavFormatter.duration(route.expectedTravelTime)) • ETA \(NavFormatter.eta(route.expectedTravelTime))")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    engine.clearRoute()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
            }

            Picker("Mode", selection: $engine.transportMode) {
                ForEach(TransportMode.allCases) { mode in
                    Label(mode.title, systemImage: mode.icon).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: engine.transportMode) { _, _ in
                Task {
                    await engine.calculateRoute(to: destination)
                    focusOnRoute()
                }
            }

            HStack(spacing: 10) {
                Button {
                    showStepsSheet = true
                } label: {
                    Label("Langkah", systemImage: "list.bullet")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.bordered)

                Button {
                    engine.startNavigation()
                    cameraPosition = .userLocation(followsHeading: true, fallback: .automatic)
                } label: {
                    if engine.isCalculatingRoute {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    } else {
                        Label("Mulai Navigasi", systemImage: "location.north.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(engine.isCalculatingRoute)
            }
        }
    }

    private var activeNavigationControls: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(NavFormatter.duration(engine.remainingTime)) (\(NavFormatter.distance(engine.remainingDistance)))")
                        .font(.headline)
                    Text("ETA \(NavFormatter.eta(engine.remainingTime)) • Kunci layar iPhone agar masuk ke Band")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

            HStack(spacing: 10) {
                Button {
                    if let step = engine.upcomingStep {
                        notifier.sendTurnAlert(
                            maneuver: step.maneuver,
                            distanceToManeuver: engine.distanceToNextManeuver,
                            instruction: step.instructions,
                            remainingDistance: engine.remainingDistance,
                            remainingTime: engine.remainingTime,
                            soundEnabled: engine.settings.soundEnabled
                        )
                    }
                } label: {
                    Label("Kirim ke Band", systemImage: "bell.badge.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                }
                .buttonStyle(.bordered)
                .tint(.blue)

                Button(role: .destructive) {
                    engine.stopNavigation()
                } label: {
                    Label("Stop", systemImage: "stop.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }

    private func focusOnRoute() {
        guard let route = engine.activeRoute else { return }
        let rect = route.polyline.boundingMapRect
        let padded = rect.insetBy(dx: -rect.size.width * 0.25, dy: -rect.size.height * 0.25)
        cameraPosition = .rect(padded)
    }
}
