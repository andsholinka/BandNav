import SwiftUI

struct SearchSheetView: View {
    @EnvironmentObject private var engine: NavigationEngine
    @Binding var isPresented: Bool
    let onSelect: (SearchResultItem) -> Void

    @FocusState private var isSearchFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Cari alamat, mall, kantor...", text: $engine.searchQuery)
                        .textInputAutocapitalization(.words)
                        .submitLabel(.search)
                        .focused($isSearchFocused)
                        .onSubmit {
                            Task { await engine.searchPlaces() }
                        }

                    if !engine.searchQuery.isEmpty {
                        Button {
                            engine.searchQuery = ""
                            engine.searchResults = []
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(12)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
                .padding()

                if engine.isSearching {
                    ProgressView("Mencari lokasi...")
                        .padding(.top, 32)
                    Spacer()
                } else if engine.searchResults.isEmpty {
                    ContentUnavailableView(
                        "Cari Tujuan",
                        systemImage: "map",
                        description: Text("Ketik nama tempat lalu tekan Search di keyboard.")
                    )
                } else {
                    List(engine.searchResults) { item in
                        Button {
                            isPresented = false
                            onSelect(item)
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.name)
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                if !item.subtitle.isEmpty {
                                    Text(item.subtitle)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Pilih Tujuan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Tutup") { isPresented = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Cari") {
                        Task { await engine.searchPlaces() }
                    }
                    .disabled(engine.searchQuery.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                isSearchFocused = true
            }
        }
    }
}

struct StepsListSheetView: View {
    @EnvironmentObject private var engine: NavigationEngine
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(engine.steps) { step in
                HStack(spacing: 12) {
                    Text(step.maneuver.emoji)
                        .font(.title2)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(step.instructions)
                            .font(.subheadline.weight(.medium))
                        if step.distance > 0 {
                            Text(NavFormatter.distance(step.distance))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.vertical, 4)
            }
            .navigationTitle("Daftar Belokan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Selesai") { dismiss() }
                }
            }
        }
    }
}
