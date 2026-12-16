import Foundation
import SwiftUI

extension CameraCapabilityEntry {
    /// Require an explicit, unambiguous grant for the current platform.
    var allowsObjectRemoval: Bool {
        #if os(macOS)
        let platform = "macos"
        #else
        let platform = "ios"
        #endif
        let relevant = actions.filter { action in
            guard action.type.lowercased() == "delete" else { return false }
            guard let os = action.operatingSystem, !os.isEmpty else { return true }
            return os.lowercased().split { $0 == "," || $0 == ";" || $0.isWhitespace }.contains(Substring(platform))
        }
        return !relevant.isEmpty && relevant.allSatisfy(\.enabled)
    }
}

extension CameraCapabilities {
    /// Check the original resources, never a thumbnail or the user's import format.
    /// A JPEG + RAW pair shares one object ID, so both originals must be eligible.
    func allowsRemoval(of photo: LumixPhoto) -> Bool {
        guard let id = photo.itemID, CameraDeletion.validID(id),
              photo.resources.allSatisfy({ $0.itemID == id && $0.allowsObjectRemoval }) else { return false }
        let originals = photo.resources.filter { !$0.isPreview }
        return !originals.isEmpty && originals.allSatisfy { resource in
            let matching = entries.filter { $0.matches(resource) }
            return !matching.isEmpty && matching.allSatisfy(\.allowsObjectRemoval)
        }
    }
}

enum CameraDeletion {
    struct Selection: Hashable {
        let generation: UUID
        let photos: [LumixPhoto]

        var title: String {
            photos.count == 1 ? "Delete this camera item?" : "Delete \(photos.count) camera items?"
        }

        var warning: String {
            let names = photos.prefix(3).map(\.displayFilename).joined(separator: ", ")
            let rest = photos.count > 3 ? " and \(photos.count - 3) more" : ""
            return "Permanently delete \(names)\(rest) from the camera card? This removes both files in JPEG + RAW pairs. Copies already imported are safe. This cannot be undone."
        }
    }

    enum Failure: LocalizedError {
        case unavailable, changed, unconfirmed

        var errorDescription: String? {
            switch self {
            case .unavailable: "The camera does not allow deletion for this selection."
            case .changed: "The camera item changed. Refresh and check the selection."
            case .unconfirmed: "Deletion was not confirmed. Check the card before trying again."
            }
        }
    }

    static func validID(_ id: String) -> Bool {
        !id.isEmpty && id != "0" && id != "-1" && id.count <= 512 &&
            id == id.trimmingCharacters(in: .whitespacesAndNewlines) &&
            id.rangeOfCharacter(from: .controlCharacters) == nil
    }

    static func serviceRequest(host: String) throws -> URLRequest {
        var parts = URLComponents()
        parts.scheme = "http"
        parts.host = host
        parts.port = 60606
        parts.path = "/Server0/CDS_SCPD"
        guard let url = parts.url else { throw LumixError.invalidURL }
        return URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 4)
    }

    static func advertisesRemoval(_ data: Data) -> Bool {
        guard let root = LumixXML.parse(data), root.localName == "scpd",
              let actions = root.child("actionList") else { return false }
        return actions.children(named: "action").contains { action in
            guard action.childText("name") == "DestroyObject",
                  let arguments = action.child("argumentList")?.children(named: "argument") else { return false }
            return arguments.count == 1 && arguments[0].childText("name") == "ObjectID"
                && arguments[0].childText("direction") == "in"
        }
    }

    static func request(host: String, id: String) throws -> URLRequest {
        guard validID(id) else { throw Failure.unavailable }
        var request = try serviceRequest(host: host)
        request.url = request.url?.deletingLastPathComponent().appendingPathComponent("CDS_control")
        request.httpMethod = "POST"
        request.timeoutInterval = 12
        let service = "urn:schemas-upnp-org:service:ContentDirectory:1"
        request.setValue("text/xml; charset=\"utf-8\"", forHTTPHeaderField: "Content-Type")
        request.setValue("\"\(service)#DestroyObject\"", forHTTPHeaderField: "SOAPAction")
        request.setValue("close", forHTTPHeaderField: "Connection")
        request.httpBody = Data("""
        <?xml version="1.0" encoding="utf-8"?>
        <s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/" s:encodingStyle="http://schemas.xmlsoap.org/soap/encoding/">
          <s:Body><u:DestroyObject xmlns:u="\(service)"><ObjectID>\(id.xmlEscaped)</ObjectID></u:DestroyObject></s:Body>
        </s:Envelope>
        """.utf8)
        return request
    }

    /// Never retry a destructive POST. A lost reply may mean the object is already gone.
    static func remove(
        _ photo: LumixPhoto, host: String,
        read: (String) async throws -> LumixBrowseResult,
        sendOnce: (URLRequest) async throws -> LumixHTTPResponse
    ) async throws {
        guard let id = photo.itemID, validID(id) else { throw Failure.unavailable }
        let before = try await read(id)
        guard before.numberReturned == 1, let didl = LumixXML.parse(before.didl),
              didl.localName == "DIDL-Lite", didl.children.count == 1,
              let item = didl.child("item"), item.attribute("id") == id,
              item.attribute("refID") == nil,
              ["0", "false"].contains(item.attribute("restricted")?.lowercased() ?? ""),
              LumixPhoto.grouped(from: before.resources) == [photo] else { throw Failure.changed }
        try Task.checkCancellation()
        let reply = try await sendOnce(request(host: host, id: id))
        guard (200..<300).contains(reply.statusCode),
              let body = LumixXML.parse(reply.data)?.child("Body"), body.children.count == 1,
              body.child("DestroyObjectResponse") != nil else { throw Failure.unconfirmed }
        do {
            let after = try await read(id)
            guard after.numberReturned == 0, after.resources.isEmpty,
                  let result = LumixXML.parse(after.didl), result.localName == "DIDL-Lite",
                  result.children.isEmpty else { throw Failure.unconfirmed }
        } catch LumixError.http(500, let fault) {
            // UPnP ContentDirectory error 701 means No Such Object.
            guard LumixXML.parse(fault)?.child("Body")?.child("Fault")?.child("detail")?
                .child("UPnPError")?.childText("errorCode") == "701" else { throw Failure.unconfirmed }
        }
    }
}

struct CameraDeletionButton: View {
    @ObservedObject var store: CameraGalleryStore

    var body: some View {
        if let selection = store.removalSelection {
            // The dialog belongs to this snapshot alone. Losing eligibility or
            // changing the generation or items discards its presentation state.
            Confirmation(selection: selection, store: store)
                .id(selection)
        }
    }

    private struct Confirmation: View {
        let selection: CameraDeletion.Selection
        let store: CameraGalleryStore
        @State private var isConfirming = false

        var body: some View {
            Button(role: .destructive) {
                isConfirming = true
            } label: {
                Label("Delete from Camera…", systemImage: "trash")
            }
            .accessibilityIdentifier("camera-delete")
            .alert(selection.title, isPresented: $isConfirming) {
                Button("Delete from Camera", role: .destructive) {
                    Task { await store.deleteConfirmed(selection) }
                }
                Button("Cancel", role: .cancel) {}
            } message: { Text(selection.warning) }
        }
    }
}

extension View {
    func cameraDeletionStatus(_ store: CameraGalleryStore) -> some View {
        disabled(store.isDeleting)
            .overlay {
                if store.isDeleting {
                    ProgressView("Checking camera card…")
                        .padding().background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                }
            }
            .alert("Camera card", isPresented: Binding(
                get: { store.removalMessage != nil },
                set: { presented in
                    // SwiftUI dismisses the alert while rendering its parent.
                    if !presented { Task { @MainActor in store.removalMessage = nil } }
                }
            )) { Button("OK") {} } message: { Text(store.removalMessage ?? "") }
    }
}
