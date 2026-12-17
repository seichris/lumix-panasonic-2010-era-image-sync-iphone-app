import SwiftUI

/// Match regional names even when the icon label only shows one of them.
struct CameraSearch {
    private let terms: [String]

    init(_ text: String) {
        terms = text.lowercased()
            .replacingOccurrences(of: "dmc-", with: "")
            .replacingOccurrences(of: "dc-", with: "")
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
            .map(String.init)
    }

    func matches(models: String, title: String = "") -> Bool {
        let names = ("LUMIX " + models + " " + title).lowercased()
        return terms.allSatisfy { names.contains($0) }
    }
}

struct CameraCompatibilityView: View {
    @State private var searchText = ""
    /// On iPhone, the camera icons offer the custom icons purchase. Without a store
    /// (the Mac app) the icons are artwork only.
    var iconStore: AppIconStore?
    @State private var offeredIcon: AppIconChoice?

    var body: some View {
        let query = CameraSearch(searchText)
        let sections = CameraCompatibilityCatalog.sections.compactMap { section -> CameraCandidateSection? in
            let results = section.cameras.filter { query.matches(models: $0.models) }
            return results.isEmpty ? nil : CameraCandidateSection(title: section.title, cameras: results)
        }
        SettingsContainer {
            ForEach(sections) { section in
                Section {
                    ForEach(section.cameras) { camera in
                        CameraCandidateRow(camera: camera, offer: iconStore == nil ? nil : { offeredIcon = $0 })
                    }
                } header: {
                    Text(section.title)
                }
            }

            if sections.isEmpty {
                ContentUnavailableView.search(text: searchText)
            } else if searchText.isEmpty {
                Section("About this list") {
                    Text("Dates are approximate model-introduction eras based on Panasonic's Image App support history, not exact manufacturing spans.")
                    Text("Panasonic, LUMIX, and the camera model names belong to their respective owner. Retro LUMIX Sync is independent software and is not affiliated with or endorsed by Panasonic.")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Cameras that work with this app")
        .searchable(text: $searchText, prompt: "Camera model")
        .autocorrectionDisabled()
#if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $offeredIcon) { icon in
            if let iconStore {
                AppIconOfferSheet(icon: icon, store: iconStore)
            }
        }
#endif
    }
}

private struct CameraCandidateRow: View {
    let camera: CameraCandidate
    /// Opens the icon offer; nil shows the icons without the offer.
    let offer: ((AppIconChoice) -> Void)?

    var body: some View {
        HStack(spacing: 12) {
            CameraIconTile(icons: AppIconChoice.icons(forCamera: camera.models), offer: offer)
            VStack(alignment: .leading, spacing: 5) {
                Text(camera.models)
                    .font(.headline)
                HStack(spacing: 8) {
                    Text(camera.modelEra)
                    Text(camera.confidence.rawValue)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
        }
    }
}

/// One icon fills the tile. Multiple colors share a two-column grid.
private struct CameraIconTile: View {
    let icons: [AppIconChoice]
    let offer: ((AppIconChoice) -> Void)?
    private let size: CGFloat = 94
    private let spacing: CGFloat = 6

    private var gridHeight: CGFloat {
        let rows = (icons.count + 1) / 2
        let side = (size - spacing) / 2
        return icons.count <= 1 ? size : CGFloat(rows) * (side + spacing) - spacing
    }

    var body: some View {
        Group {
            switch icons.count {
            case 0:
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color.secondary.opacity(0.08))
                    .overlay {
                        Image(systemName: "camera")
                            .foregroundStyle(.tertiary)
                    }
                    .accessibilityHidden(true)
            case 1:
                iconButton(icons[0], side: size, cornerRadius: 20)
            default:
                let side = (size - spacing) / 2
                let columns = Array(repeating: GridItem(.fixed(side), spacing: spacing), count: 2)
                LazyVGrid(columns: columns, spacing: spacing) {
                    ForEach(icons) { icon in
                        iconButton(icon, side: side, cornerRadius: 10)
                    }
                }
            }
        }
        .frame(width: size, height: gridHeight, alignment: icons.count <= 2 ? .center : .topLeading)
    }

    @ViewBuilder
    private func iconButton(_ icon: AppIconChoice, side: CGFloat, cornerRadius: CGFloat) -> some View {
        let artwork = Image(icon.previewAssetName)
            .resizable()
            .scaledToFit()
            .frame(width: side, height: side)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        if let offer {
            Button { offer(icon) } label: { artwork }
                .buttonStyle(.borderless)
                .accessibilityLabel("\(icon.title) app icon")
                .accessibilityIdentifier("camera-icon-\(icon.rawValue)")
        } else {
            artwork
                .accessibilityLabel("\(icon.title) camera")
                .accessibilityIdentifier("camera-icon-\(icon.rawValue)")
        }
    }
}


struct CameraCandidate: Identifiable, Hashable {
    enum Confidence: String, Hashable {
        case primaryTarget = "Primary test target"
        case closestCandidate = "Closest candidate"
        case strongCandidate = "Strong candidate"
        case imageAppCandidate = "Image App candidate"
        case laterCandidate = "Later, unverified candidate"
    }

    let models: String
    let modelEra: String
    let confidence: Confidence

    var id: String { models }
}

struct CameraCandidateSection: Identifiable, Hashable {
    let title: String
    let cameras: [CameraCandidate]

    var id: String { title }
}

enum CameraCompatibilityCatalog {
    static let sections: [CameraCandidateSection] = [
        CameraCandidateSection(
            title: "GM family · 2013–2014",
            cameras: [
                camera("Panasonic DMC-GM1", "Introduced c. 2013", .closestCandidate),
                camera("Panasonic DMC-GM1S", "Introduced c. 2014", .primaryTarget),
                camera("Panasonic DMC-GM5", "Introduced c. 2014", .closestCandidate)
            ]
        ),
        CameraCandidateSection(
            title: "Early system cameras · 2013–2015",
            cameras: [
                camera("Panasonic DMC-GF6", "Introduced c. 2013", .strongCandidate),
                camera("Panasonic DMC-G6", "Introduced c. 2013", .strongCandidate),
                camera("Panasonic DMC-GX7", "Introduced c. 2013", .strongCandidate),
                camera("Panasonic DMC-GH4", "Introduced c. 2014", .strongCandidate),
                camera("Panasonic DMC-GF7", "Introduced c. 2015", .strongCandidate),
                camera("Panasonic DMC-G7 / G70", "Introduced c. 2015", .strongCandidate),
                camera("Panasonic DMC-GX8", "Introduced c. 2015", .strongCandidate)
            ]
        ),
        CameraCandidateSection(
            title: "Mature system cameras · 2016–2019",
            cameras: [
                camera("Panasonic DMC-GF8", "Introduced c. 2016", .imageAppCandidate),
                camera("Panasonic DMC-GX80 / GX85", "Introduced c. 2016", .imageAppCandidate),
                camera("Panasonic DMC-G80 / G81 / G85", "Introduced c. 2016", .imageAppCandidate),
                camera("Panasonic DC-GF9 / GX800 / GX850", "Introduced c. 2017", .imageAppCandidate),
                camera("Panasonic DC-GH5", "Introduced c. 2017", .imageAppCandidate),
                camera("Panasonic DC-G9", "Introduced c. 2017", .imageAppCandidate),
                camera("Panasonic DC-GH5S", "Introduced c. 2018", .imageAppCandidate),
                camera("Panasonic DC-GF10 / GX880", "Introduced c. 2018", .imageAppCandidate),
                camera("Panasonic DC-GX9", "Introduced c. 2018", .imageAppCandidate),
                camera("Panasonic DC-G90 / G91 / G95 / G95D", "Model era c. 2019+", .laterCandidate)
            ]
        ),
        CameraCandidateSection(
            title: "Early compact cameras · 2013–2015",
            cameras: [
                camera("Panasonic DMC-FT5 / TS5", "Introduced c. 2013", .imageAppCandidate),
                camera("Panasonic DMC-TZ40 / TZ41 / TZ37 / ZS30 / ZS27", "Introduced c. 2013", .imageAppCandidate),
                camera("Panasonic DMC-SZ9", "Introduced c. 2013", .imageAppCandidate),
                camera("Panasonic DMC-LF1", "Introduced c. 2013", .strongCandidate),
                camera("Panasonic DMC-SZ8", "Introduced c. 2014", .imageAppCandidate),
                camera("Panasonic DMC-TZ60 / TZ61 / ZS40", "Introduced c. 2014", .imageAppCandidate),
                camera("Panasonic DMC-TZ55 / TZ56 / ZS35", "Introduced c. 2014", .imageAppCandidate),
                camera("Panasonic DMC-FZ1000", "Introduced c. 2014", .strongCandidate),
                camera("Panasonic DMC-LX100", "Introduced c. 2014", .strongCandidate),
                camera("Panasonic DMC-TZ70 / TZ71 / ZS50", "Introduced c. 2015", .imageAppCandidate),
                camera("Panasonic DMC-TZ57 / TZ58 / ZS45", "Introduced c. 2015", .imageAppCandidate),
                camera("Panasonic DMC-SZ10", "Introduced c. 2015", .imageAppCandidate),
                camera("Panasonic DMC-FT6 / TS6", "Introduced c. 2015", .imageAppCandidate),
                camera("Panasonic DMC-FZ300 / FZ330", "Introduced c. 2015", .imageAppCandidate)
            ]
        ),
        CameraCandidateSection(
            title: "Later compact cameras · 2016–2019",
            cameras: [
                camera("Panasonic DMC-TZ100 / TZ101 / TZ110 / ZS100 / ZS110", "Introduced c. 2016", .imageAppCandidate),
                camera("Panasonic DMC-TZ80 / TZ81 / TZ85 / ZS60", "Introduced c. 2016", .imageAppCandidate),
                camera("Panasonic DMC-FZ2000 / FZ2500", "Introduced c. 2016", .imageAppCandidate),
                camera("Panasonic DMC-LX9 / LX10 / LX15", "Introduced c. 2016", .imageAppCandidate),
                camera("Panasonic DC-FZ80 / FZ82", "Introduced c. 2017", .imageAppCandidate),
                camera("Panasonic DC-TZ90 / TZ91 / TZ92 / TZ93 / ZS70", "Introduced c. 2017", .imageAppCandidate),
                camera("Panasonic DC-TZ200 / TZ200D / TZ202 / TZ202D / TZ220 / TZ220D / ZS200 / ZS200D / ZS220 / ZS220D", "Introduced c. 2018", .laterCandidate),
                camera("Panasonic DC-FT7 / TS7", "Introduced c. 2018", .laterCandidate),
                camera("Panasonic DC-LX100M2", "Introduced c. 2018", .laterCandidate),
                camera("Panasonic DC-FZ1000M2 / FZ10002", "Introduced c. 2019", .laterCandidate),
                camera("Panasonic DC-TZ95 / TZ95D / TZ96 / TZ96D / TZ97 / ZS80 / ZS80D", "Model era c. 2019+", .laterCandidate)
            ]
        ),
        CameraCandidateSection(
            title: "Recent Image App compacts · 2025–2026",
            cameras: [
                camera("Panasonic DC-TZ99 / ZS99", "Introduced c. 2025", .laterCandidate),
                camera("Panasonic DC-TZ300 / ZS300", "Introduced c. 2026", .laterCandidate)
            ]
        )
    ]

    static var allCameras: [CameraCandidate] {
        sections.flatMap(\.cameras)
    }

    private static func camera(
        _ models: String,
        _ modelEra: String,
        _ confidence: CameraCandidate.Confidence
    ) -> CameraCandidate {
        CameraCandidate(models: models, modelEra: modelEra, confidence: confidence)
    }
}
