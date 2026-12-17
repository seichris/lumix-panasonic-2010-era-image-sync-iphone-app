#if os(macOS)
import AppKit
import SwiftUI

/// Save the resources supplied by the camera without invoking PhotoKit or rewriting metadata.
struct MacDownloadsImporter: CameraMediaImporting {
    // An explicit download always makes a fresh copy, even after a push transfer.
    var canReuseTransferForGalleryImport: Bool { false }
    var directory: URL? = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first

    func save(_ media: DownloadedCameraMedia, geotag: GeotagMatch?) async throws {
        _ = try await copyOriginals(media)
    }

    func saveReceivedJPEG(_ media: DownloadedCameraMedia, geotag: GeotagMatch?) async throws -> String? {
        try await copyOriginals(media).first?.lastPathComponent
    }

    func hasSavedCopy(of record: CameraPushTransferRecord) async -> Bool {
        guard let directory, let name = record.downloadName,
              !name.isEmpty, name != ".", name != "..", !name.contains("/") else { return false }
        let url = directory.appendingPathComponent(name)
        return await Task.detached(priority: .userInitiated) {
            guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
                  attributes[.type] as? FileAttributeType == .typeRegular,
                  (attributes[.size] as? NSNumber)?.int64Value == record.byteCount else { return false }
            return (try? PushReceivedFile.sha256(of: url)) == record.sha256
        }.value
    }

    private func copyOriginals(_ media: DownloadedCameraMedia) async throws -> [URL] {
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
            return copies
        } catch {
            // Roll back just this item, preserving earlier downloads and pre-existing files.
            for url in copies { try? FileManager.default.removeItem(at: url) }
            throw error
        }
    }
}

/// The Mac's camera card browser: a resizable grid, checkbox selection, batch downloads
/// of originals to Downloads, card deletion, and the camera tools.
struct MacCameraGallery: View {
    @ObservedObject var store: CameraGalleryStore
    @ObservedObject var modeCoordinator: CameraModeCoordinator
    let geotagEnvironment: CameraGeotagEnvironment
    let checkingConnection: Bool
    let toolPresentationChanged: (Bool) -> Void
    var openPushTransfer: () -> Void = {}
    /// A camera tool to open once the gallery appears, for example from the home screen.
    var pendingTool: Binding<CameraTool?> = .constant(nil)
    @State private var visit = UUID()
    @State private var downloadTask: Task<Void, Never>?
    @State private var mode = CameraPhotoImportMode.jpeg
    @State private var preview: LumixPhoto?
    @State private var isShowingLocationWriter = false
    @State private var isShowingClockSync = false
    private var downloading: Bool { downloadTask != nil || store.isImporting }
    /// Tools take the camera to themselves, so not while it is busy with the card.
    private var toolsUnavailable: Bool {
        downloading || store.isDeleting || modeCoordinator.exclusiveActivity != nil
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            switch store.phase {
            case .idle, .loading:
                ProgressView("Reading the memory card…").frame(maxWidth: .infinity, maxHeight: .infinity)
            case .failed(let message):
                ContentUnavailableView {
                    Label("Can’t read the card", systemImage: "wifi.exclamationmark")
                } description: {
                    Text(message)
                } actions: {
                    Button("Try Again") { Task { await store.loadInitial() } }
                        .buttonStyle(.borderedProminent)
                        .accessibilityIdentifier("retry-camera-gallery")
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .empty:
                ContentUnavailableView("No photos on this card", systemImage: "photo.on.rectangle",
                                       description: Text("Take a photo or video, or check that the SD card is inserted, then refresh."))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .loaded:
                gallery
                Divider()
                downloadBar
            }
        }
        .navigationTitle("Camera Media")
        .toolbar { toolbar }
        .cameraDeletionStatus(store)
        .task {
            guard !Task.isCancelled else { return }
            store.beginGalleryVisit(visit)
            openPendingTool()
            _ = store.consumeReloadRequest()
            await store.loadInitial()
        }
        .onDisappear {
            if store.endGalleryVisit(visit) { toolPresentationChanged(false) }
            downloadTask?.cancel()
            downloadTask = nil
        }
        .onChange(of: modeCoordinator.completedExclusiveActivities) { _, _ in
            // Remote shooting or a camera tool changed the camera's mode and probably its card.
            store.markNeedsReloadAfterCameraModeChange()
        }
        .onChange(of: isShowingLocationWriter || isShowingClockSync) { _, isShowingTool in
            guard store.galleryVisit == visit else { return }
            toolPresentationChanged(isShowingTool)
            // The gallery stays on screen under a tool, so read the card again once it closes.
            guard !isShowingTool, !downloading, !store.isDeleting, store.consumeReloadRequest() else { return }
            Task { await store.loadInitial() }
        }
        .sheet(item: $preview) { photo in
            MacCameraPreview(store: store, initial: photo, photos: store.photos)
        }
        .sheet(isPresented: $isShowingLocationWriter) {
            CameraGeotagWriteView(store: store, coordinator: modeCoordinator, environment: geotagEnvironment)
                .macSheetFrame(minWidth: 560, idealWidth: 640, minHeight: 560, idealHeight: 720)
        }
        .sheet(isPresented: $isShowingClockSync) {
            CameraClockSyncView(coordinator: modeCoordinator, environment: geotagEnvironment)
                .macSheetFrame()
        }
    }

    private var header: some View {
        HStack {
            Label("Camera roll", systemImage: "camera.fill").font(.headline)
            if store.phase == .loaded {
                Text("\(store.photos.count) of \(store.totalCount)").foregroundStyle(.secondary)
                    .accessibilityIdentifier("camera-gallery-count")
            }
            Spacer()
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            Button {
                Task { await store.loadInitial() }
            } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
            }
            .keyboardShortcut("r")
            .help("Read the card again (⌘R)")
            .disabled(store.phase == .loading || store.isLoadingNextPage || downloading || store.isDeleting)
            .accessibilityIdentifier("refresh-camera-gallery")

            Menu {
                Button("Receive photos while shooting…", action: openPushTransfer)
                    .disabled(toolsUnavailable)
                Divider()
                Button {
                    isShowingLocationWriter = true
                } label: {
                    Label("Write locations to camera photos…", systemImage: "mappin.and.ellipse")
                }
                .keyboardShortcut("l", modifiers: [.command, .shift])
                .disabled(toolsUnavailable)
                .accessibilityIdentifier("open-location-writer")
                Button {
                    isShowingClockSync = true
                } label: {
                    Label("Set camera clock…", systemImage: "clock.arrow.2.circlepath")
                }
                .keyboardShortcut("t", modifiers: [.command, .shift])
                .disabled(toolsUnavailable)
                .accessibilityIdentifier("open-camera-clock")
            } label: {
                Label("Camera tools", systemImage: "ellipsis.circle")
            }
            .help("Receive photos, write locations, or set the camera clock")
            .accessibilityIdentifier("gallery-actions")
        }
    }

    private func openPendingTool() {
        guard let tool = pendingTool.wrappedValue else { return }
        pendingTool.wrappedValue = nil
        switch tool {
        case .writeLocations: isShowingLocationWriter = true
        case .setClock: isShowingClockSync = true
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
                        .help("Preview \(photo.displayFilename)")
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

    /// Failed items that can be downloaded again in the current format.
    private var retryablePhotos: [LumixPhoto] {
        store.failedPhotos.filter { store.canImport($0, using: mode) }
    }

    private var downloadBar: some View {
        VStack(spacing: 10) {
            if let progress = store.batchProgress {
                if downloading {
                    HStack {
                        ProgressView(value: progress.fractionCompleted)
                        Button("Cancel") { store.cancelImport() }
                            .keyboardShortcut(.cancelAction)
                            .accessibilityIdentifier("cancel-camera-download")
                    }
                }
                Text("\(progress.saved) of \(progress.total) downloaded · \(progress.failed) failed")
                    .font(.callout)
                    .accessibilityIdentifier("camera-download-progress")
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
                .keyboardShortcut("a")
                .help("Select every loaded item that can be downloaded (⌘A)")
                if !checkingConnection {
                    CameraDeletionButton(store: store).labelStyle(.iconOnly)
                        .keyboardShortcut(.delete, modifiers: .command)
                        .help("Delete the selected items from the camera card (⌘⌫)")
                }
                Button("Clear") { store.clearSelection() }.disabled(store.selectedPhotoIDs.isEmpty)
                Spacer()
                if !retryablePhotos.isEmpty {
                    Button("Retry failed (\(retryablePhotos.count))") {
                        store.selectedPhotoIDs = Set(retryablePhotos.map(\.id))
                        startDownload()
                    }
                    .disabled(checkingConnection || store.isLoadingNextPage)
                    .accessibilityIdentifier("retry-failed-downloads")
                }
                Button("Download (\(store.selectedPhotoIDs.count))", action: startDownload)
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.return, modifiers: .command)
                    .help("Copy the selected originals to Downloads (⌘↩)")
                    .disabled(checkingConnection || !store.canImportSelected(using: mode) || store.isLoadingNextPage)
                    .accessibilityIdentifier("download-selected-media")
            }
            .disabled(downloading)
            HStack {
                Text("Original files are copied to Downloads without changing their metadata.")
                    .font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button("Open Downloads") { AppPlatform.openDownloadsFolder() }
                    .buttonStyle(.link)
            }
        }
        .padding()
    }

    private func startDownload() {
        guard downloadTask == nil else { return }
        downloadTask = Task {
            guard !Task.isCancelled else { return }
            await store.importSelected(photoMode: mode, samples: [], cameraClockOffset: 0)
            // A dismissed gallery no longer owns the window's download task.
            if !Task.isCancelled { downloadTask = nil }
        }
    }
}

/// A larger look at one item. ← and → step through the loaded items.
private struct MacCameraPreview: View {
    @Environment(\.dismiss) private var dismiss
    let store: CameraGalleryStore
    let photos: [LumixPhoto]
    @State private var photo: LumixPhoto

    init(store: CameraGalleryStore, initial: LumixPhoto, photos: [LumixPhoto]) {
        self.store = store
        self.photos = photos
        _photo = State(initialValue: initial)
    }

    private var index: Int? { photos.firstIndex(of: photo) }

    var body: some View {
        VStack(spacing: 12) {
            MacCameraImage(store: store, resource: photo.previewResource)
                .frame(minWidth: 480, idealWidth: 720, maxWidth: .infinity,
                       minHeight: 320, idealHeight: 480, maxHeight: .infinity)
            HStack {
                Button { step(-1) } label: { Label("Previous", systemImage: "chevron.left") }
                    .keyboardShortcut(.leftArrow, modifiers: [])
                    .disabled(neighbor(-1) == nil)
                Button { step(1) } label: { Label("Next", systemImage: "chevron.right") }
                    .keyboardShortcut(.rightArrow, modifiers: [])
                    .disabled(neighbor(1) == nil)
                Text(photo.displayFilename)
                    .textSelection(.enabled)
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.cancelAction)
            }
            .labelStyle(.iconOnly)
        }
        .padding()
    }

    private func neighbor(_ offset: Int) -> LumixPhoto? {
        guard let index else { return nil }
        var next = index + offset
        while photos.indices.contains(next) {
            if photos[next].previewResource != nil { return photos[next] }
            next += offset
        }
        return nil
    }

    private func step(_ offset: Int) {
        if let next = neighbor(offset) { photo = next }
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
