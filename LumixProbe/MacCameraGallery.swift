#if os(macOS)
import AppKit
import SwiftUI

/// Save the resources supplied by the camera without invoking PhotoKit or rewriting metadata.
struct MacDownloadsImporter: CameraMediaImporting {
    var directory: URL? = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first

    func save(_ media: DownloadedCameraMedia, geotag: GeotagMatch?) async throws {
        var copies: [URL] = []
        do {
            for resource in media.resources {
                try Task.checkCancellation()
                let url = try await MacOriginalExporter.copy(
                    fileURL: resource.fileURL, originalFilename: resource.originalFilename, to: directory
                )
                copies.append(url)
            }
            try Task.checkCancellation()
        } catch {
            // Roll back just this item, preserving earlier downloads and pre-existing files.
            for url in copies { try? FileManager.default.removeItem(at: url) }
            throw error
        }
    }
}

struct MacCameraGallery: View {
    @StateObject private var store: CameraGalleryStore
    @Binding var downloadTask: Task<Void, Never>?
    let checkingConnection: Bool
    private var downloading: Bool { downloadTask != nil || store.isImporting }
    @State private var mode = CameraPhotoImportMode.jpeg
    @State private var preview: LumixPhoto?

    init(client: @autoclosure @escaping @MainActor () -> any CameraGalleryClient,
         downloadTask: Binding<Task<Void, Never>?>, checkingConnection: Bool) {
        _downloadTask = downloadTask
        self.checkingConnection = checkingConnection
        _store = StateObject(wrappedValue: CameraGalleryStore(
            client: client(),
            importer: MacDownloadsImporter(),
            importHistoryStore: InMemoryCameraImportHistoryStore(),
            locationOverrideStore: InMemoryCameraLocationOverrideStore()
        ))
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Label("Camera roll", systemImage: "camera.fill").font(.headline)
                if store.phase == .loaded {
                    Text("\(store.photos.count) of \(store.totalCount)").foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    Task { await store.loadInitial() }
                } label: {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
                .keyboardShortcut("r")
                .disabled(store.phase == .loading || store.isLoadingNextPage || downloading)
            }
            .padding()
            Divider()
            switch store.phase {
            case .idle, .loading:
                ProgressView("Reading the memory card…").frame(maxWidth: .infinity, maxHeight: .infinity)
            case .failed(let message):
                ContentUnavailableView("Can’t read the card", systemImage: "wifi.exclamationmark",
                                       description: Text(message))
            case .empty:
                ContentUnavailableView("No photos on this card", systemImage: "photo.on.rectangle")
            case .loaded:
                gallery
                Divider()
                downloadBar
            }
        }
        .cameraDeletionStatus(store)
        .task { if store.phase == .idle || store.consumeReloadRequest() { await store.loadInitial() } }
        .onDisappear {
            store.cancelLoading()
            downloadTask?.cancel()
            downloadTask = nil
        }
        .sheet(item: $preview) { photo in
            VStack {
                MacCameraImage(store: store, resource: photo.previewResource)
                    .frame(width: 560, height: 360)
                HStack {
                    Text(photo.displayFilename)
                    Spacer()
                    Button("Done") { preview = nil }.keyboardShortcut(.cancelAction)
                }
            }
            .padding()
        }
    }

    private var gallery: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 155), spacing: 16)], spacing: 18) {
                ForEach(store.photos) { photo in
                    let selected = store.selectedPhotoIDs.contains(photo.id)
                    let available = store.canImport(photo, using: mode)
                    VStack(alignment: .leading, spacing: 6) {
                        Button { preview = photo } label: {
                            MacCameraImage(store: store, resource: photo.thumbnailResource)
                                .frame(maxWidth: .infinity)
                                .frame(height: 118)
                                .background(.quaternary, in: RoundedRectangle(cornerRadius: 9))
                                .overlay {
                                    if selected {
                                        RoundedRectangle(cornerRadius: 9).stroke(Color.accentColor, lineWidth: 3)
                                    }
                                }
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Preview \(photo.displayFilename)")
                        .disabled(photo.previewResource == nil)
                        Toggle(photo.displayFilename, isOn: Binding(
                            get: { store.selectedPhotoIDs.contains(photo.id) },
                            set: { checked in
                                if checked {
                                    store.selectedPhotoIDs.insert(photo.id)
                                } else {
                                    store.selectedPhotoIDs.remove(photo.id)
                                }
                            }
                        ))
                        .toggleStyle(.checkbox)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .disabled(!available || downloading)
                        status(for: photo, available: available)
                            .font(.caption)
                    }
                }
            }
            .padding()
            if let error = store.paginationError { Text(error).foregroundStyle(.red) }
            if store.isLoadingNextPage {
                ProgressView().controlSize(.small).padding()
            } else if store.canLoadMore {
                Button(store.paginationError == nil ? "Load older items" : "Try again") {
                    Task { await store.loadNextPage() }
                }
                .disabled(downloading)
                .padding(.bottom)
            }
        }
    }

    @ViewBuilder
    private func status(for photo: LumixPhoto, available: Bool) -> some View {
        switch store.importStates[photo.id] {
        case .saved:
            Label("Downloaded", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
        case .failed(let failure):
            Text(failure.message).foregroundStyle(.red).textSelection(.enabled)
        case .saving, .downloading:
            Text("Downloading…")
        case nil:
            if photo.kind == .video {
                Text(available ? "Video" : "Video unavailable over Wi-Fi").foregroundStyle(.secondary)
            } else {
                let formats = [photo.originalJPEGResource == nil ? nil : "JPEG", photo.rawResource == nil ? nil : "RAW"]
                    .compactMap { $0 }.joined(separator: " + ")
                Text(formats.isEmpty ? "Preview only" : formats)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var downloadBar: some View {
        VStack(spacing: 10) {
            if let progress = store.batchProgress {
                if downloading {
                    HStack {
                        ProgressView(value: progress.fractionCompleted)
                        Button("Cancel") { store.cancelImport() }
                    }
                }
                Text("\(progress.saved) of \(progress.total) downloaded · \(progress.failed) failed")
                    .font(.callout)
            }
            HStack {
                Picker("Photos", selection: $mode) {
                    ForEach(CameraPhotoImportMode.allCases) { Text($0.title).tag($0) }
                }
                .fixedSize()
                .onChange(of: mode) { _, newMode in
                    store.selectedPhotoIDs = Set(store.selectedPhotos.filter {
                        store.canImport($0, using: newMode)
                    }.map(\.id))
                }
                Button("Select loaded") {
                    store.selectedPhotoIDs = Set(store.photos.filter { store.canImport($0, using: mode) }.map(\.id))
                }
                if !checkingConnection {
                    CameraDeletionButton(store: store).labelStyle(.iconOnly)
                        .help("Delete the selected items from the camera card")
                }
                Button("Clear") { store.clearSelection() }.disabled(store.selectedPhotoIDs.isEmpty)
                Spacer()
                Button("Download (\(store.selectedPhotoIDs.count))") {
                    downloadTask = Task {
                        guard !Task.isCancelled else { return }
                        await store.importSelected(photoMode: mode, samples: [], cameraClockOffset: 0)
                        // A dismissed gallery no longer owns the window's download task.
                        if !Task.isCancelled { downloadTask = nil }
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(checkingConnection || !store.canImportSelected(using: mode) || store.isLoadingNextPage)
            }
            .disabled(downloading)
            HStack {
                Text("Original files are copied to Downloads without changing their metadata.")
                    .font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button("Open Downloads") {
                    if let url = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first {
                        NSWorkspace.shared.open(url)
                    }
                }.buttonStyle(.link)
            }
        }
        .padding()
    }
}

private struct MacCameraImage: View {
    let store: CameraGalleryStore
    let resource: LumixResource?
    @State private var image: NSImage?
    @State private var loading = true

    var body: some View {
        Group {
            if let image {
                Image(nsImage: image).resizable().scaledToFit()
            } else if loading {
                ProgressView().controlSize(.small)
            } else {
                Image(systemName: "photo").font(.largeTitle).foregroundStyle(.secondary)
            }
        }
        .task(id: resource) {
            image = nil
            loading = true
            let data: Data?
            if let resource { data = try? await store.mediaData(for: resource) }
            else { data = nil }
            guard !Task.isCancelled else { return }
            image = data.flatMap(NSImage.init(data:))
            loading = false
        }
    }
}
#endif
