import SwiftUI
import CoreLocation

struct SettingsView: View {
    @EnvironmentObject private var engine: NavigationEngine
    @EnvironmentObject private var locationManager: LocationManager
    @EnvironmentObject private var notifier: BandNotifier
    @EnvironmentObject private var voiceGuide: VoiceGuide
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Status Izin iPhone") {
                    HStack {
                        Label("Lokasi (GPS)", systemImage: "location.fill")
                        Spacer()
                        Text(locationStatusText)
                            .foregroundStyle(locationStatusColor)
                            .font(.subheadline.weight(.semibold))
                    }

                    HStack {
                        Label("Notifikasi (Band)", systemImage: "bell.fill")
                        Spacer()
                        Text(notifier.isAuthorized ? "Aktif" : "Belum Aktif")
                            .foregroundStyle(notifier.isAuthorized ? .green : .orange)
                            .font(.subheadline.weight(.semibold))
                    }

                    Button("Minta Ulang Izin GPS & Notifikasi") {
                        locationManager.requestPermission()
                        notifier.requestPermission()
                    }
                }

                Section("Tes Koneksi Huawei Band 11") {
                    Button {
                        notifier.sendTestNotification(delaySeconds: 1)
                    } label: {
                        Label("Tes Notifikasi Sekarang", systemImage: "paperplane.fill")
                    }

                    Button {
                        notifier.sendTestNotification(delaySeconds: 5)
                    } label: {
                        Label("Tes 5 Detik (Lalu Kunci Layar iPhone)", systemImage: "lock.fill")
                    }

                    Button {
                        voiceGuide.speakTest()
                    } label: {
                        Label("Tes Suara Navigasi (Indonesia)", systemImage: "speaker.wave.2.fill")
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Notifikasi Terakhir:")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(notifier.lastSentSummary)
                            .font(.caption2)
                            .foregroundStyle(.primary)
                    }
                }

                Section("Jarak Peringatan ke Band") {
                    Stepper("Peringatan Jauh: \(Int(engine.settings.farThresholdMeters)) m",
                            value: $engine.settings.farThresholdMeters,
                            in: 250...1000,
                            step: 50)

                    Stepper("Peringatan Sedang: \(Int(engine.settings.midThresholdMeters)) m",
                            value: $engine.settings.midThresholdMeters,
                            in: 80...300,
                            step: 10)

                    Stepper("Peringatan Dekat: \(Int(engine.settings.nearThresholdMeters)) m",
                            value: $engine.settings.nearThresholdMeters,
                            in: 30...100,
                            step: 10)

                    Stepper("Belok Sekarang: \(Int(engine.settings.nowThresholdMeters)) m",
                            value: $engine.settings.nowThresholdMeters,
                            in: 10...35,
                            step: 5)

                    Toggle("Panduan Suara (Indonesia)", isOn: $engine.settings.voiceEnabled)
                    Toggle("Suara Notifikasi", isOn: $engine.settings.soundEnabled)
                    Toggle("Hitung Ulang Rute Otomatis", isOn: $engine.settings.autoReroute)
                }

                Section("Cara Hubungkan ke Huawei Band 11") {
                    Text("1. Di iPhone: Settings → Notifications → BandNav → aktifkan Allow Notifications & Show Previews = Always.")
                        .font(.caption)
                    Text("2. Di Huawei Health: Devices → Huawei Band 11 → Notifications → aktifkan toggle BandNav (atau Other).")
                        .font(.caption)
                    Text("3. Saat navigasi dimulai, kunci layar iPhone 15 agar iOS meneruskan setiap belokan ke Huawei Band 11.")
                        .font(.caption)
                }
            }
            .navigationTitle("Pengaturan BandNav")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Selesai") { dismiss() }
                }
            }
            .onAppear {
                notifier.refreshAuthorizationStatus()
            }
        }
    }

    private var locationStatusText: String {
        switch locationManager.authorizationStatus {
        case .authorizedAlways: return "Selalu (Optimal)"
        case .authorizedWhenInUse: return "Saat Dipakai"
        case .denied, .restricted: return "Ditolak"
        case .notDetermined: return "Belum Diminta"
        @unknown default: return "Tidak Diketahui"
        }
    }

    private var locationStatusColor: Color {
        switch locationManager.authorizationStatus {
        case .authorizedAlways: return .green
        case .authorizedWhenInUse: return .blue
        default: return .orange
        }
    }
}
