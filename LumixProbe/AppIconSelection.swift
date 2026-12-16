import SwiftUI
#if os(iOS)
import UIKit
#endif

enum AppIconChoice: String, CaseIterable, Identifiable {
    case primary
    case gm1sOrange = "GM1SOrange"
    case gm1sBlue = "GM1SBlue"
    case gm1sBrown = "GM1SBrown"
    case gm1Silver = "GM1Silver"
    case gm1AllBlack = "GM1AllBlack"
    case gm1Orange = "GM1Orange"
    case gm1White = "GM1White"
    case gm1ColetteBlue = "GM1ColetteBlue"
    case gx85 = "GX85"
    case gx85Silver = "GX85Silver"
    case gx80Brown = "GX80Brown"
    case gx9 = "GX9"
    case gx9Silver = "GX9Silver"
    case g85 = "G85"
    case fz80 = "FZ80"
    case fz300 = "FZ300"
    case fz1000 = "FZ1000"
    case gm5 = "GM5"
    case gm5Red = "GM5Red"
    case gm5Green = "GM5Green"
    case gf6 = "GF6"
    case gf6White = "GF6White"
    case gf6Brown = "GF6Brown"
    case gf6Red = "GF6Red"
    case g6 = "G6"
    case g6Silver = "G6Silver"
    case g6White = "G6White"
    case gx7 = "GX7"
    case gx7Silver = "GX7Silver"
    case gh4 = "GH4"
    case gf7 = "GF7"
    case gf7BlackSilver = "GF7BlackSilver"
    case gf7Pink = "GF7Pink"
    case gf7Brown = "GF7Brown"
    case gf7White = "GF7White"
    case g7 = "G7"
    case g7Silver = "G7Silver"
    case gx8 = "GX8"
    case gx8Silver = "GX8Silver"
    case gf8 = "GF8"
    case gf8Brown = "GF8Brown"
    case gf8Pink = "GF8Pink"
    case gf8Orange = "GF8Orange"
    case gf8Silver = "GF8Silver"
    case gf9 = "GF9"
    case gf9Silver = "GF9Silver"
    case gf9Pink = "GF9Pink"
    case gf9Orange = "GF9Orange"
    case gx800Brown = "GX800Brown"
    case gh5 = "GH5"
    case g9 = "G9"
    case gh5s = "GH5S"
    case gf10 = "GF10"
    case gf10Orange = "GF10Orange"
    case gf10White = "GF10White"
    case gx880SilverBlack = "GX880SilverBlack"
    case g90 = "G90"
    case ft5 = "FT5"
    case ft5Silver = "FT5Silver"
    case ft5Blue = "FT5Blue"
    case ft5Orange = "FT5Orange"
    case tz40 = "TZ40"
    case tz40Silver = "TZ40Silver"
    case tz40Red = "TZ40Red"
    case tz40White = "TZ40White"
    case sz9 = "SZ9"
    case sz9Silver = "SZ9Silver"
    case sz9Pink = "SZ9Pink"
    case lf1 = "LF1"
    case lf1White = "LF1White"
    case sz8Black = "SZ8Black"
    case sz8Silver = "SZ8Silver"
    case sz8Pink = "SZ8Pink"
    case sz8White = "SZ8White"
    case tz60 = "TZ60"
    case tz60Silver = "TZ60Silver"
    case tz55 = "TZ55"
    case tz55White = "TZ55White"
    case tz55Red = "TZ55Red"
    case lx100 = "LX100"
    case lx100Silver = "LX100Silver"
    case tz70 = "TZ70"
    case tz70Silver = "TZ70Silver"
    case tz70Red = "TZ70Red"
    case tz57 = "TZ57"
    case tz57Brown = "TZ57Brown"
    case tz57White = "TZ57White"
    case sz10 = "SZ10"
    case sz10Silver = "SZ10Silver"
    case sz10White = "SZ10White"
    case sz10Pink = "SZ10Pink"
    case ft6 = "FT6"
    case ft6Blue = "FT6Blue"
    case ft6Red = "FT6Red"
    case ft6Orange = "FT6Orange"
    case ft6Camouflage = "FT6Camouflage"
    case tz100 = "TZ100"
    case tz100Silver = "TZ100Silver"
    case tz100Red = "TZ100Red"
    case tz80 = "TZ80"
    case tz80Silver = "TZ80Silver"
    case tz85White = "TZ85White"
    case fz2000 = "FZ2000"
    case lx9 = "LX9"
    case tz90 = "TZ90"
    case tz90Silver = "TZ90Silver"
    case tz200 = "TZ200"
    case tz200DarkSilver = "TZ200DarkSilver"
    case ft7 = "FT7"
    case ft7Blue = "FT7Blue"
    case ft7Orange = "FT7Orange"
    case lx100m2 = "LX100M2"
    case fz1000m2 = "FZ1000M2"
    case tz95 = "TZ95"
    case tz95White = "TZ95White"
    case tz95Silver = "TZ95Silver"
    case tz99 = "TZ99"
    case tz99White = "TZ99White"
    case tz99Silver = "TZ99Silver"
    case tz300 = "TZ300"
    case tz300Gray = "TZ300Gray"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .primary:
            "Black Camera"
        case .gm1sOrange:
            "GM1S Orange"
        case .gm1Silver:
            "GM1 Silver"
        case .gm1AllBlack:
            "GM1 All Black"
        case .gx9Silver:
            "GX9 Silver"
        case .g85:
            "G85 / G80"
        case .fz80:
            "FZ80 / FZ82"
        case .g7:
            "G7 / G70"
        case .gf9:
            "GF9 / GX800 / GX850"
        case .gf10Orange:
            "GF10 Orange"
        case .gf10White:
            "GF10 White"
        case .gx880SilverBlack:
            "GX880 Silver/Black"
        case .ft5:
            "FT5 / TS5"
        case .tz40Silver:
            "TZ40 Silver"
        case .sz9Silver:
            "SZ9 Silver"
        case .sz9Pink:
            "SZ9 Pink"
        case .lf1White:
            "LF1 White"
        case .tz60Silver:
            "TZ60 Silver"
        case .tz55White:
            "TZ55 White"
        case .tz55Red:
            "TZ55 Red"
        case .ft6:
            "FT6 / TS6"
        case .fz2000:
            "FZ2000 / FZ2500"
        case .lx9:
            "LX9 / LX10 / LX15"
        case .ft7:
            "FT7 / TS7"
        case .fz1000m2:
            "FZ1000M2 / FZ10002"
        case .tz99:
            "TZ99 / ZS99"
        case .tz300:
            "TZ300 / ZS300"
        case .gm1Orange:
            "GM1 Orange"
        case .gm1White:
            "GM1 White"
        case .g6Silver:
            "G6 Silver"
        case .g6White:
            "G6 White"
        case .gf7BlackSilver:
            "GF7 Silver"
        case .gf7Pink:
            "GF7 Pink"
        case .gf7Brown:
            "GF7 Brown"
        case .g7Silver:
            "G7 Silver"
        case .gf8Brown:
            "GF8 Brown"
        case .gf8Pink:
            "GF8 Pink"
        case .gf8Orange:
            "GF8 Orange"
        case .gf9Silver:
            "GF9 Silver"
        case .gf9Pink:
            "GF9 Pink"
        case .sz8Black:
            "SZ8 Black"
        case .sz8Silver:
            "SZ8 Silver"
        case .sz8Pink:
            "SZ8 Pink"
        case .sz8White:
            "SZ8 White"
        case .ft5Silver:
            "FT5 Silver"
        case .ft5Blue:
            "FT5 Blue"
        case .ft5Orange:
            "FT5 Orange"
        case .tz40Red:
            "TZ40 Red"
        case .tz40White:
            "TZ40 White"
        case .gm1sBlue:
            "GM1S Blue"
        case .gm1sBrown:
            "GM1S Brown"
        case .gm5Red:
            "GM5 Red"
        case .gm5Green:
            "GM5 Green"
        case .lx100Silver:
            "LX100 Silver"
        case .tz70Silver:
            "TZ70 Silver"
        case .tz70Red:
            "TZ70 Red"
        case .tz57Brown:
            "TZ57 Brown"
        case .tz57White:
            "TZ57 White"
        case .tz80Silver:
            "TZ80 Silver"
        case .tz85White:
            "TZ85 White"
        case .tz90Silver:
            "TZ90 Silver"
        case .tz95White:
            "TZ95 White"
        case .tz95Silver:
            "TZ95 Silver"
        case .tz99White:
            "TZ99 White"
        case .tz99Silver:
            "TZ99 Silver"
        case .tz300Gray:
            "TZ300 Gray"
        case .gm1ColetteBlue:
            "GM1 Colette Blue"
        case .sz10Silver:
            "SZ10 Silver"
        case .sz10White:
            "SZ10 White"
        case .sz10Pink:
            "SZ10 Pink"
        case .ft6Blue:
            "FT6 Blue"
        case .ft6Red:
            "FT6 Red"
        case .ft6Orange:
            "FT6 Orange"
        case .ft6Camouflage:
            "FT6 Camouflage"
        case .tz100Silver:
            "TZ100 Silver"
        case .tz100Red:
            "TZ100 Red"
        case .tz200DarkSilver:
            "TZ200 Dark Silver"
        case .ft7Blue:
            "FT7 Blue"
        case .ft7Orange:
            "FT7 Orange"
        case .gf6White:
            "GF6 White"
        case .gf6Brown:
            "GF6 Brown"
        case .gf6Red:
            "GF6 Red"
        case .gx7Silver:
            "GX7 Silver"
        case .gx8Silver:
            "GX8 Silver"
        case .gf8Silver:
            "GF8 Silver"
        case .gx85Silver:
            "GX85 Silver"
        case .gx80Brown:
            "GX80 Brown"
        case .gf9Orange:
            "GF9 Orange"
        case .gx800Brown:
            "GX800 Brown"
        case .gf7White:
            "GF7 White"
        default:
            rawValue
        }
    }

    var alternateIconName: String? {
        self == .primary ? nil : rawValue
    }

    var previewAssetName: String {
        self == .primary ? "BlackCameraIconPreview" : rawValue + "IconPreview"
    }

    /// The camera this icon shows, as `CameraCandidate.models` names it in the camera list.
    var cameraModels: String? {
        switch self {
        case .primary: nil
        case .gm1sOrange, .gm1sBlue, .gm1sBrown: "Panasonic DMC-GM1S"
        case .gm1Silver, .gm1AllBlack, .gm1Orange, .gm1White, .gm1ColetteBlue: "Panasonic DMC-GM1"
        case .gx85, .gx85Silver, .gx80Brown: "Panasonic DMC-GX80 / GX85"
        case .gx9, .gx9Silver: "Panasonic DC-GX9"
        case .g85: "Panasonic DMC-G80 / G81 / G85"
        case .fz80: "Panasonic DC-FZ80 / FZ82"
        case .fz300: "Panasonic DMC-FZ300 / FZ330"
        case .fz1000: "Panasonic DMC-FZ1000"
        case .gm5, .gm5Red, .gm5Green: "Panasonic DMC-GM5"
        case .gf6, .gf6White, .gf6Brown, .gf6Red: "Panasonic DMC-GF6"
        case .g6, .g6Silver, .g6White: "Panasonic DMC-G6"
        case .gx7, .gx7Silver: "Panasonic DMC-GX7"
        case .gh4: "Panasonic DMC-GH4"
        case .gf7, .gf7BlackSilver, .gf7Pink, .gf7Brown, .gf7White: "Panasonic DMC-GF7"
        case .g7, .g7Silver: "Panasonic DMC-G7 / G70"
        case .gx8, .gx8Silver: "Panasonic DMC-GX8"
        case .gf8, .gf8Brown, .gf8Pink, .gf8Orange, .gf8Silver: "Panasonic DMC-GF8"
        case .gf9, .gf9Silver, .gf9Pink, .gf9Orange, .gx800Brown: "Panasonic DC-GF9 / GX800 / GX850"
        case .gh5: "Panasonic DC-GH5"
        case .g9: "Panasonic DC-G9"
        case .gh5s: "Panasonic DC-GH5S"
        case .gf10, .gf10Orange, .gf10White, .gx880SilverBlack: "Panasonic DC-GF10 / GX880"
        case .g90: "Panasonic DC-G90 / G91 / G95 / G95D"
        case .ft5, .ft5Silver, .ft5Blue, .ft5Orange: "Panasonic DMC-FT5 / TS5"
        case .tz40, .tz40Silver, .tz40Red, .tz40White: "Panasonic DMC-TZ40 / TZ41 / TZ37 / ZS30 / ZS27"
        case .sz9, .sz9Silver, .sz9Pink: "Panasonic DMC-SZ9"
        case .lf1, .lf1White: "Panasonic DMC-LF1"
        case .sz8Black, .sz8Silver, .sz8Pink, .sz8White: "Panasonic DMC-SZ8"
        case .tz60, .tz60Silver: "Panasonic DMC-TZ60 / TZ61 / ZS40"
        case .tz55, .tz55White, .tz55Red: "Panasonic DMC-TZ55 / TZ56 / ZS35"
        case .lx100, .lx100Silver: "Panasonic DMC-LX100"
        case .tz70, .tz70Silver, .tz70Red: "Panasonic DMC-TZ70 / TZ71 / ZS50"
        case .tz57, .tz57Brown, .tz57White: "Panasonic DMC-TZ57 / TZ58 / ZS45"
        case .sz10, .sz10Silver, .sz10White, .sz10Pink: "Panasonic DMC-SZ10"
        case .ft6, .ft6Blue, .ft6Red, .ft6Orange, .ft6Camouflage: "Panasonic DMC-FT6 / TS6"
        case .tz100, .tz100Silver, .tz100Red: "Panasonic DMC-TZ100 / TZ101 / TZ110 / ZS100 / ZS110"
        case .tz80, .tz80Silver, .tz85White: "Panasonic DMC-TZ80 / TZ81 / TZ85 / ZS60"
        case .fz2000: "Panasonic DMC-FZ2000 / FZ2500"
        case .lx9: "Panasonic DMC-LX9 / LX10 / LX15"
        case .tz90, .tz90Silver: "Panasonic DC-TZ90 / TZ91 / TZ92 / TZ93 / ZS70"
        case .tz200, .tz200DarkSilver: "Panasonic DC-TZ200 / TZ200D / TZ202 / TZ202D / TZ220 / TZ220D / ZS200 / ZS200D / ZS220 / ZS220D"
        case .ft7, .ft7Blue, .ft7Orange: "Panasonic DC-FT7 / TS7"
        case .lx100m2: "Panasonic DC-LX100M2"
        case .fz1000m2: "Panasonic DC-FZ1000M2 / FZ10002"
        case .tz95, .tz95White, .tz95Silver: "Panasonic DC-TZ95 / TZ95D / TZ96 / TZ96D / TZ97 / ZS80 / ZS80D"
        case .tz99, .tz99White, .tz99Silver: "Panasonic DC-TZ99 / ZS99"
        case .tz300, .tz300Gray: "Panasonic DC-TZ300 / ZS300"
        }
    }

    static func matching(_ text: String) -> [AppIconChoice] {
        let query = CameraSearch(text)
        return allCases.filter { query.matches(models: $0.cameraModels ?? "", title: $0.title) }
    }

    /// The icons that show a camera from the camera list, in picker order.
    static func icons(forCamera models: String) -> [AppIconChoice] {
        allCases.filter { $0.cameraModels == models }
    }

#if os(iOS)
    /// Makes this the Home Screen icon; iOS confirms the change with its own message.
    @MainActor
    func makeAppIcon() async throws {
        try await UIApplication.shared.setAlternateIconName(alternateIconName)
    }
#endif

    // A retired alternate may still be reported after an update. Keep the default
    // selectable so the user can explicitly reset the system icon in that case.
    static func selection(for alternateName: String?) -> AppIconChoice? {
        guard let alternateName else { return .primary }
        return AppIconChoice(rawValue: alternateName)
    }

    @MainActor
    static var current: AppIconChoice {
#if os(iOS)
        selection(for: UIApplication.shared.alternateIconName) ?? .primary
#else
        .primary
#endif
    }
}

struct AppIconPickerView: View {
#if os(iOS)
    @ObservedObject var store: AppIconStore
#endif
    @State private var searchText = ""
    @State private var selectedIcon: AppIconChoice?
    @State private var pendingIcon: AppIconChoice?
    @State private var errorMessage: String?

    var body: some View {
#if os(iOS)
        let icons = AppIconChoice.matching(searchText)
        List {
            Section {
                Text(store.ownsPurchase
                     ? "Choose a camera for your Home Screen. All icons are unlocked."
                     : "Black Camera is free. One purchase unlocks every camera model for your Home Screen.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if !store.ownsPurchase { purchaseButtons }
            } footer: {
                if !store.ownsPurchase {
                    if store.purchaseState == .pending {
                        Text("Waiting for approval. The icons unlock when the purchase goes through.")
                    } else if store.price == nil {
                        Text("The App Store isn't offering the custom icons right now.")
                    }
                }
            }

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                TextField("Camera model or color", text: $searchText)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.search)
                    .accessibilityIdentifier("icon-search")
                if !searchText.isEmpty {
                    Button { searchText = "" } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Clear search")
                }
            }
            .frame(minHeight: 44)
            .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 4))

            if icons.isEmpty {
                ContentUnavailableView.search(text: searchText)
            } else {
                ForEach(icons) { icon in
                    Button {
                        if store.isAvailable(icon) {
                            select(icon)
                        } else {
                            // A locked icon starts the purchase, then becomes the icon.
                            Task {
                                await store.purchase()
                                if store.isAvailable(icon) { select(icon) }
                            }
                        }
                    } label: {
                        HStack(spacing: 14) {
                            Image(icon.previewAssetName)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 58, height: 58)
                                .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                                        .stroke(.quaternary, lineWidth: 0.5)
                                }

                            Text(icon.title)
                                .foregroundStyle(.primary)

                            Spacer()

                            if pendingIcon == icon {
                                ProgressView()
                            } else if icon == selectedIcon {
                                Image(systemName: "checkmark")
                                    .fontWeight(.semibold)
                                    .foregroundStyle(.tint)
                            } else if !store.isAvailable(icon) {
                                Image(systemName: "lock.fill")
                                    .foregroundStyle(.secondary)
                                    .accessibilityHidden(true)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(pendingIcon != nil || icon == selectedIcon || store.purchaseState == .purchasing)
                    .accessibilityIdentifier("app-icon-\(icon.rawValue)")
                    .accessibilityValue(iconAccessibilityValue(icon))
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Custom App Icon")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            selectedIcon = AppIconChoice.selection(for: UIApplication.shared.alternateIconName)
        }
        .task { await store.refresh() }
        .alert("Couldn’t change app icon", isPresented: errorIsPresented) {
            Button("OK") { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "Please try again.")
        }
        .alert("Purchase didn’t go through", isPresented: purchaseErrorIsPresented) {
            Button("OK") { store.dismissError() }
        } message: {
            if case let .failed(message) = store.purchaseState { Text(message) }
        }
#else
        ContentUnavailableView(
            "Black Camera icon",
            systemImage: "app.fill",
            description: Text("Retro LUMIX Sync uses the Black Camera logo on Mac. Alternate icon choices are available on iPhone.")
        )
        .navigationTitle("Custom App Icon")
#endif
    }

#if os(iOS)
    @ViewBuilder
    private var purchaseButtons: some View {
        Button {
            Task { await store.purchase() }
        } label: {
            HStack {
                Text(store.price.map { "Unlock for \($0)" } ?? "Unlock custom icons")
                Spacer()
                if store.purchaseState == .purchasing { ProgressView() }
            }
        }
        .disabled(store.price == nil || store.purchaseState == .purchasing || store.purchaseState == .restoring)
        .accessibilityIdentifier("unlock-custom-icons")

        Button {
            Task { await store.restore() }
        } label: {
            HStack {
                Text("Restore purchase")
                Spacer()
                if store.purchaseState == .restoring { ProgressView() }
            }
        }
        .disabled(store.purchaseState == .purchasing || store.purchaseState == .restoring)
        .accessibilityIdentifier("restore-custom-icons")
    }

    private func iconAccessibilityValue(_ icon: AppIconChoice) -> String {
        if icon == selectedIcon { return "Selected" }
        return store.isAvailable(icon) ? "Not selected" : "Locked"
    }

    private var purchaseErrorIsPresented: Binding<Bool> {
        Binding(
            get: { if case .failed = store.purchaseState { return true } else { return false } },
            set: { isPresented in if !isPresented { store.dismissError() } }
        )
    }
#endif

    private var errorIsPresented: Binding<Bool> {
        Binding(
            get: { errorMessage != nil },
            set: { isPresented in
                if !isPresented { errorMessage = nil }
            }
        )
    }

    private func select(_ icon: AppIconChoice) {
#if os(iOS)
        guard icon != selectedIcon else { return }
        pendingIcon = icon

        UIApplication.shared.setAlternateIconName(icon.alternateIconName) { error in
            Task { @MainActor in
                if let error {
                    errorMessage = error.localizedDescription
                } else {
                    selectedIcon = AppIconChoice.selection(for: UIApplication.shared.alternateIconName)
                }
                pendingIcon = nil
            }
        }
#else
        errorMessage = "App icon choices are only available on iPhone."
#endif
    }
}
