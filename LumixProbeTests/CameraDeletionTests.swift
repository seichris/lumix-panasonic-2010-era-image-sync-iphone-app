import XCTest
@testable import GM1Sync

final class CameraDeletionTests: XCTestCase {
    private let host = "192.168.54.1"
    private let scpd = """
    <scpd><actionList><action><name>DestroyObject</name><argumentList>
      <argument><name>ObjectID</name><direction>in</direction></argument>
    </argumentList></action></actionList></scpd>
    """
    private let success = "<s:Envelope xmlns:s=\"http://schemas.xmlsoap.org/soap/envelope/\"><s:Body><DestroyObjectResponse/></s:Body></s:Envelope>"

    private func browse(name: String = "P101", restricted: String = "0", reference: Bool = false) -> LumixBrowseResult {
        let ref = reference ? " refID=\"41\"" : ""
        let didl = """
        <DIDL-Lite><item id="42" restricted="\(restricted)"\(ref)><title>\(name)</title>
        <res protocolInfo="http-get:*:image/jpeg;PANASONIC.COM_PN=CAM_ORG">http://192.168.54.1:50001/\(name).jpg</res>
        <res protocolInfo="http-get:*:application/octet-stream;PANASONIC.COM_PN=CAM_RAW">http://192.168.54.1:50001/\(name).rw2</res>
        </item></DIDL-Lite>
        """
        return LumixBrowseResult(numberReturned: 1, totalMatches: 1, updateID: 3, rawSOAP: "", didl: didl,
                                 resources: DIDLParser.parse(didl))
    }

    private func capabilities(raw: Bool) -> CameraCapabilities {
        func entry(_ mime: String, _ profile: String, _ enabled: Bool) -> CameraCapabilityEntry {
            .init(mimeType: mime, panasonicProfiles: [profile], actions: [
                .init(type: "delete", enabled: enabled, operatingSystem: nil, player: nil, playerFunctions: [])
            ])
        }
        return CameraCapabilities(model: "Test", version: nil, date: nil,
            entries: [entry("image/jpeg", "CAM_ORG", true), entry("application/octet-stream", "CAM_RAW", raw)])
    }

    func testRequiresServiceActionAndPermissionsForBothOriginals() throws {
        XCTAssertTrue(CameraDeletion.advertisesRemoval(Data(scpd.utf8)))
        XCTAssertFalse(CameraDeletion.advertisesRemoval(Data(scpd.replacingOccurrences(of: "DestroyObject", with: "Browse").utf8)))
        XCTAssertFalse(CameraDeletion.advertisesRemoval(Data(scpd.replacingOccurrences(of: "ObjectID", with: "Other").utf8)))
        let photo = try XCTUnwrap(LumixPhoto.grouped(from: browse().resources).first)
        XCTAssertTrue(capabilities(raw: true).allowsRemoval(of: photo))
        XCTAssertFalse(capabilities(raw: false).allowsRemoval(of: photo))
        for flag in ["1", "true", ""] {
            let restricted = try XCTUnwrap(LumixPhoto.grouped(from: browse(restricted: flag).resources).first)
            XCTAssertFalse(capabilities(raw: true).allowsRemoval(of: restricted))
        }
    }

    func testConflictingOrForeignDeleteRightsAreInsufficient() {
        func grant(_ os: String?, _ enabled: Bool = true) -> CameraContentAction {
            CameraContentAction(type: "delete", enabled: enabled, operatingSystem: os, player: nil, playerFunctions: [])
        }
        func permits(_ actions: [CameraContentAction]) -> Bool {
            CameraCapabilityEntry(mimeType: "image/jpeg", panasonicProfiles: ["CAM_ORG"], actions: actions).allowsObjectRemoval
        }
        XCTAssertFalse(permits([]))
        XCTAssertFalse(permits([grant("android")]))
        XCTAssertFalse(permits([grant(nil), grant(nil, false)]))
        XCTAssertTrue(permits([grant("iOS, macOS")]))
        #if os(macOS)
        XCTAssertFalse(permits([grant("iOS")]))
        #else
        XCTAssertFalse(permits([grant("macOS")]))
        #endif
    }

    func testObjectIDIsEscapedAndRootCannotBeSelected() throws {
        for id in ["", "0", "-1", " 0", "1\n"] {
            XCTAssertThrowsError(try CameraDeletion.request(host: host, id: id))
        }
        let request = try CameraDeletion.request(host: host, id: "a&<b>")
        XCTAssertEqual(request.url?.absoluteString, "http://192.168.54.1:60606/Server0/CDS_control")
        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertTrue(String(decoding: try XCTUnwrap(request.httpBody), as: UTF8.self).contains("<ObjectID>a&amp;&lt;b&gt;</ObjectID>"))
    }

    func testPairDeletedExactlyOnceAndCheckedByID() async throws {
        let item = browse()
        let photo = try XCTUnwrap(LumixPhoto.grouped(from: item.resources).first)
        var reads = 0
        var posts = 0
        try await CameraDeletion.remove(photo, host: host, read: { id in
            XCTAssertEqual(id, "42")
            reads += 1
            if reads == 1 { return item }
            throw LumixError.http(500, "<Envelope><Body><Fault><detail><UPnPError><errorCode>701</errorCode></UPnPError></detail></Fault></Body></Envelope>")
        }, sendOnce: { request in
            posts += 1
            XCTAssertTrue(request.value(forHTTPHeaderField: "SOAPAction")?.contains("#DestroyObject") == true)
            return LumixHTTPResponse(url: request.url!, statusCode: 200, headers: [:], data: Data(self.success.utf8))
        })
        XCTAssertEqual(posts, 1)
        XCTAssertEqual(reads, 2)
    }

    func testEmptyMetadataConfirmsDeletionButUnrelatedFaultDoesNot() async throws {
        let item = browse()
        let photo = try XCTUnwrap(LumixPhoto.grouped(from: item.resources).first)
        for fault in [false, true] {
            var reads = 0
            var posts = 0
            do {
                try await CameraDeletion.remove(photo, host: host, read: { _ in
                    reads += 1
                    if reads == 1 { return item }
                    if fault {
                        throw LumixError.http(500, "<Envelope><Body><Fault><detail><UPnPError><errorCode>711</errorCode></UPnPError></detail></Fault></Body></Envelope>")
                    }
                    return LumixBrowseResult(numberReturned: 0, totalMatches: 0, updateID: 4, rawSOAP: "",
                                             didl: "<DIDL-Lite/>", resources: [])
                }, sendOnce: { request in
                    posts += 1
                    return LumixHTTPResponse(url: request.url!, statusCode: 200, headers: [:], data: Data(self.success.utf8))
                })
                XCTAssertFalse(fault)
            } catch CameraDeletion.Failure.unconfirmed {
                XCTAssertTrue(fault)
            }
            XCTAssertEqual(posts, 1)
        }
    }

    func testCancellationAfterMetadataCheckPreventsThePOST() async throws {
        let item = browse()
        let photo = try XCTUnwrap(LumixPhoto.grouped(from: item.resources).first)
        let host = host
        let deletion = Task {
            try await CameraDeletion.remove(photo, host: host, read: { _ in
                withUnsafeCurrentTask { $0?.cancel() }
                return item
            }, sendOnce: { _ in
                XCTFail("Must not delete after leaving the gallery")
                throw LumixError.invalidURL
            })
        }
        do {
            try await deletion.value
            XCTFail("Expected cancellation")
        } catch is CancellationError {}
    }

    func testReusedIDAndRestrictedMetadataCannotTriggerDeletion() async throws {
        let photo = try XCTUnwrap(LumixPhoto.grouped(from: browse().resources).first)
        for replacement in [browse(name: "NEW"), browse(restricted: "1"), browse(reference: true)] {
            do {
                try await CameraDeletion.remove(photo, host: host, read: { _ in replacement }, sendOnce: { _ in
                    XCTFail("Must not send DestroyObject")
                    throw LumixError.invalidURL
                })
                XCTFail("Expected changed selection")
            } catch CameraDeletion.Failure.changed {}
        }
    }

    func testFaultOrStillPresentIsNeverSuccessAndNeverRetried() async throws {
        let item = browse()
        let photo = try XCTUnwrap(LumixPhoto.grouped(from: item.resources).first)
        for reply in ["<Envelope><Body><Fault/></Body></Envelope>", success, ""] {
            var posts = 0
            do {
                try await CameraDeletion.remove(photo, host: host, read: { _ in item }, sendOnce: { request in
                    posts += 1
                    return LumixHTTPResponse(url: request.url!, statusCode: 200, headers: [:], data: Data(reply.utf8))
                })
                XCTFail("Expected unconfirmed removal")
            } catch CameraDeletion.Failure.unconfirmed {}
            XCTAssertEqual(posts, 1)
        }
    }

    @MainActor
    func testPartialBatchPublishesFailureBeforeReloadAndKeepsControlsLocked() async throws {
        let card = ScriptedCard()
        let store = CameraGalleryStore(client: card)
        await store.loadInitial()
        store.selectAll()
        let selection = try XCTUnwrap(store.removalSelection)
        XCTAssertEqual(selection.title, "Delete 3 camera items?")
        card.failRemovalAt = 2
        card.pausePreparation = true
        let deletion = Task { await store.deleteConfirmed(selection) }
        try await card.waitForPause()
        XCTAssertTrue(store.isDeleting)
        XCTAssertTrue(store.removalMessage?.contains("1 of 3") == true)
        XCTAssertEqual(card.attempts, 2)
        card.resume()
        await deletion.value
        XCTAssertFalse(store.isDeleting)
        XCTAssertEqual(store.photos.count, 2)
        XCTAssertEqual(store.phase, .loaded)
        XCTAssertTrue(store.selectedPhotoIDs.isEmpty)
    }

    @MainActor
    func testResetDrainsBatchBeforeReconnectCanLoad() async throws {
        let card = ScriptedCard()
        let store = CameraGalleryStore(client: card)
        await store.loadInitial()
        store.selectAll()
        let selection = try XCTUnwrap(store.removalSelection)
        card.pauseRemoval = true
        let deletion = Task { await store.deleteConfirmed(selection) }
        try await card.waitForPause()
        let reset = Task { await store.resetForReconnect() }
        let deadline = ContinuousClock.now + .seconds(3)
        while store.loadGeneration == selection.generation, ContinuousClock.now < deadline {
            await Task.yield()
        }
        XCTAssertFalse(store.supportsRemoval)
        XCTAssertTrue(store.isDeleting)
        let reload = Task { await store.loadInitial() }
        card.resume()
        await reset.value
        await deletion.value
        await reload.value
        XCTAssertEqual(card.attempts, 1)
        XCTAssertFalse(store.isDeleting)
        XCTAssertEqual(store.phase, .loaded)
        XCTAssertEqual(store.photos.count, 3)
        XCTAssertFalse(store.needsReloadAfterCameraModeChange)
        XCTAssertNil(store.removalSelection)
    }

    @MainActor
    func testQuickReturnWaitsForCancelledBatchAndRefreshes() async throws {
        let card = ScriptedCard()
        let store = CameraGalleryStore(client: card)
        await store.loadInitial()
        store.selectNewest(1)
        let selection = try XCTUnwrap(store.removalSelection)
        XCTAssertEqual(selection.title, "Delete this camera item?")
        card.pauseRemoval = true
        let deletion = Task { await store.deleteConfirmed(selection) }
        try await card.waitForPause()
        store.cancelLoading()
        XCTAssertEqual(store.phase, .idle)
        let reload = Task { await store.reloadAllMedia() }
        card.resume()
        await deletion.value
        await reload.value
        XCTAssertTrue(store.hasCompleteMediaCounts)
        XCTAssertEqual(card.preparations, 2)
        XCTAssertNil(store.removalSelection)
        XCTAssertFalse(store.needsReloadAfterCameraModeChange)
    }

    #if os(iOS)
    @MainActor
    func testStaleConfirmationFailsAndValidConfirmationReloadsGallery() async throws {
        let store = CameraGalleryStore(client: DemoCameraGalleryClient(total: 3), pageSize: 1)
        await store.reloadAllMedia()
        store.selectNewest(1)
        let original = try XCTUnwrap(store.removalSelection)
        store.selectAll()
        await store.deleteConfirmed(original)
        XCTAssertEqual(store.photos.count, 3)
        store.selectNewest(1)
        await store.reloadAllMedia()
        store.selectNewest(1)
        await store.deleteConfirmed(original)
        XCTAssertEqual(store.photos.count, 3)
        let selection = try XCTUnwrap(store.removalSelection)
        await store.deleteConfirmed(selection)
        XCTAssertEqual(store.photos.count, 2)
        XCTAssertFalse(store.photos.contains(selection.photos[0]))
        XCTAssertTrue(store.selectedPhotoIDs.isEmpty)
    }
    #endif
}

/// Deterministically pause a card operation even after the caller cancels it.
@MainActor
final class ScriptedCard: CameraGalleryClient {
    var pausePreparation = false
    var pauseRemoval = false
    var failRemovalAt: Int?
    var failBrowseAtStart: Int?
    private(set) var attempts = 0
    private(set) var preparations = 0
    private var continuation: CheckedContinuation<Void, Never>?
    private var items = (1...3).map { n in
        let id = String(n)
        let resource = LumixResource(itemID: id, title: id, url: URL(string: "http://192.168.54.1/\(n).jpg")!,
                                     protocolInfo: "http-get:*:image/jpeg;PANASONIC.COM_PN=CAM_ORG",
                                     allowsObjectRemoval: true)
        return LumixPhoto(itemID: id, title: id, resources: [resource])
    }

    func waitForPause() async throws {
        let deadline = ContinuousClock.now + .seconds(3)
        while continuation == nil {
            if ContinuousClock.now >= deadline { throw URLError(.timedOut) }
            try await Task.sleep(for: .milliseconds(5))
        }
    }

    func resume() {
        continuation?.resume()
        continuation = nil
    }

    func prepareForBrowsing() async throws -> Int {
        preparations += 1
        if pausePreparation {
            pausePreparation = false
            await withCheckedContinuation { continuation = $0 }
        }
        try Task.checkCancellation()
        return items.count
    }

    func browsePhotos(start: Int, count: Int) async throws -> LumixPhotoPage {
        if start == failBrowseAtStart { throw LumixError.incompleteBrowse }
        let page = Array(items.dropFirst(start).prefix(count))
        return LumixPhotoPage(startIndex: start, numberReturned: page.count, totalMatches: items.count, photos: page)
    }

    func fetchCapabilities() async throws -> CameraCapabilities {
        let action = CameraContentAction(type: "delete", enabled: true, operatingSystem: nil, player: nil, playerFunctions: [])
        let entry = CameraCapabilityEntry(mimeType: "image/jpeg", panasonicProfiles: ["CAM_ORG"], actions: [action])
        return CameraCapabilities(model: nil, version: nil, date: nil, entries: [entry])
    }

    func supportsObjectRemoval() async -> Bool { true }
    func removeFromCard(_ photo: LumixPhoto) async throws {
        attempts += 1
        if pauseRemoval {
            pauseRemoval = false
            await withCheckedContinuation { continuation = $0 }
        }
        try Task.checkCancellation()
        if attempts == failRemovalAt { throw CameraDeletion.Failure.unconfirmed }
        items.removeAll { $0 == photo }
    }

    func downloadJPEGData(_ resource: LumixResource) async throws -> Data { throw LumixError.noOriginalJPEG }
    func download(_ resource: LumixResource) async throws -> URL { throw LumixError.noOriginalJPEG }
}
