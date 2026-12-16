#if os(iOS)
import SwiftUI

struct IconArtwork: View {
    let icon: AppIconChoice
    let side: CGFloat

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: side * 0.224, style: .continuous)
        Image(icon.previewAssetName)
            .resizable()
            .scaledToFit()
            .frame(width: side, height: side)
            .clipShape(shape)
            .overlay { shape.strokeBorder(.black.opacity(0.08), lineWidth: 0.7) }
            .accessibilityHidden(true)
    }
}

/// A small, illustrated Home Screen. No screenshot or wallpaper access is needed.
private struct HomeScreenPreview: View {
    let icon: AppIconChoice

    var body: some View {
        GeometryReader { geometry in
            let side = min(70, (geometry.size.width - 24) / 5)
            HStack(spacing: 0) {
                sample("Weather", "cloud.sun.fill", [.blue, .cyan], side)
                VStack(spacing: 6) {
                    IconArtwork(icon: icon, side: side)
                        .shadow(color: .black.opacity(0.23), radius: 4, y: 3)
                    caption("Retro LUMIX")
                }
                .frame(maxWidth: .infinity)
                sample("Music", "music.note", [.pink, .red], side)
                sample("Maps", "map.fill", [.teal, .green], side)
            }
            .padding(.horizontal, 10)
            .frame(maxHeight: .infinity)
        }
        .frame(height: 138)
        .background {
            ZStack {
                LinearGradient(colors: [Color(red: 0.18, green: 0.33, blue: 0.67),
                                        Color(red: 0.66, green: 0.62, blue: 0.87),
                                        Color(red: 1, green: 0.68, blue: 0.49)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                Canvas { context, size in
                    let w = size.width, h = size.height
                    for index in 0...2 {
                        let step = CGFloat(index) * 0.13
                        var ridge = Path()
                        ridge.move(to: CGPoint(x: 0, y: h))
                        ridge.addLine(to: CGPoint(x: 0, y: h * (0.3 + step)))
                        ridge.addCurve(to: CGPoint(x: w, y: h * (0.52 + step)),
                                       control1: CGPoint(x: w * 0.46, y: h * (1.15 + step)),
                                       control2: CGPoint(x: w * 0.72, y: h * (0.03 + step)))
                        ridge.addLine(to: CGPoint(x: w, y: h))
                        ridge.closeSubpath()
                        context.fill(ridge, with: .color(Color(red: 0.04, green: 0.13, blue: 0.34)
                            .opacity(0.44 + Double(step))))
                    }
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 23, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Home Screen preview")
        .accessibilityValue(icon.title)
        .accessibilityIdentifier("icon-preview")
    }

    private func sample(_ title: String, _ symbol: String, _ colors: [Color], _ side: CGFloat) -> some View {
        VStack(spacing: 6) {
            Image(systemName: symbol)
                .font(.system(size: side * 0.54, weight: .medium))
                .foregroundStyle(.white)
                .frame(width: side, height: side)
                .background(LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom),
                            in: RoundedRectangle(cornerRadius: side * 0.224, style: .continuous))
            caption(title)
        }
        .frame(maxWidth: .infinity)
    }

    private func caption(_ text: String) -> some View {
        Text(text).font(.system(size: 11, weight: .medium)).lineLimit(1).minimumScaleFactor(0.7)
            .foregroundStyle(.white).shadow(radius: 2, y: 1)
    }
}

/// The only place a purchase starts. Browsing, search and previews stay free.
private struct IconActions: View {
    @ObservedObject var store: AppIconStore
    let icon: AppIconChoice
    var offered = false
    let onApplied: () -> Void
    @State private var applying = false
    @State private var error: String?

    private var busy: Bool {
        applying || store.purchaseState == .purchasing || store.purchaseState == .restoring
    }

    var body: some View {
        VStack(spacing: 6) {
            if let error {
                Text(error).foregroundStyle(.red).font(.footnote)
            } else if case .failed(let message) = store.purchaseState {
                Text(message).foregroundStyle(.red).font(.footnote)
            }
            if !store.ownsPurchase {
                if store.purchaseState == .pending {
                    Text("Waiting for purchase approval.").font(.footnote)
                } else if store.price == nil {
                    Button("Reconnect to the App Store") { Task { await store.refresh() } }
                        .buttonStyle(.bordered)
                } else {
                    action(store.unlockTitle, id: offered ? "offer-unlock-icons" : "unlock-custom-icons", purchase: true)
                }
                HStack(spacing: 8) {
                    Text("One-time purchase").foregroundStyle(.secondary)
                    Text("·").foregroundStyle(.secondary)
                    Button("Restore purchase") { Task { await store.restore() } }
                        .accessibilityIdentifier("restore-custom-icons")
                        .disabled(busy)
                }
                .font(.footnote)
                .frame(minHeight: 32)
            }
            if store.isAvailable(icon), store.currentIcon != icon {
                action(icon == .primary ? "Use Black Camera" : "Use as app icon",
                       id: "offer-use-icon", purchase: false)
            } else if store.ownsPurchase && store.currentIcon == icon {
                Label("Current app icon", systemImage: "checkmark.circle.fill")
                    .font(.subheadline).foregroundStyle(.secondary).padding(10)
            }
        }
        .multilineTextAlignment(.center)
        .onDisappear { store.dismissError() }
    }

    private func action(_ title: String, id: String, purchase: Bool) -> some View {
        Button {
            let choice = icon
            applying = true
            error = nil
            Task {
                defer { applying = false }
                if purchase { await store.purchase() }
                guard store.isAvailable(choice), !purchase || store.ownsPurchase else { return }
                do {
                    try await store.apply(choice)
                    onApplied()
                } catch { self.error = error.localizedDescription }
            }
        } label: {
            HStack {
                if busy { ProgressView().tint(.white) }
                Text(title).fontWeight(.semibold)
            }.frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .disabled(busy)
        .accessibilityIdentifier(id)
    }
}

struct AppIconPickerView: View {
    @ObservedObject var store: AppIconStore
    @State private var searchText = ""
    @State private var preview: AppIconChoice
    @FocusState private var searching: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    init(store: AppIconStore, initial: AppIconChoice?) {
        self.store = store
        _preview = State(initialValue: initial ?? (store.ownsPurchase ? (store.currentIcon ?? .primary) :
            store.matchingIcons.first ?? .gm1Orange))
    }

    var body: some View {
        let icons = AppIconChoice.matching(searchText)
        ScrollViewReader { scroll in
            ScrollView {
                VStack(spacing: 16) {
                    Text("Put your favorite LUMIX on your Home Screen.")
                        .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                        .id("top")
                    HomeScreenPreview(icon: preview)
                    searchBox
                    if icons.isEmpty {
                        ContentUnavailableView.search(text: searchText)
                    } else {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10),
                                                 count: typeSize.isAccessibilitySize ? 2 : 3), spacing: 18) {
                            ForEach(icons) { icon in
                                Button {
                                    searching = false
                                    preview = icon
                                    withAnimation { scroll.scrollTo("top", anchor: .top) }
                                } label: {
                                    tile(icon)
                                }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("app-icon-\(icon.rawValue)")
                                .accessibilityLabel(icon.title)
                                .accessibilityValue(store.currentIcon == icon ? "Selected" :
                                    store.isAvailable(icon) ? "Available" : "Locked")
                                .accessibilityHint("Preview this icon on the Home Screen")
                            }
                        }
                    }
                }
                .padding(.horizontal, 18).padding(.vertical, 12)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !searching {
                IconActions(store: store, icon: preview) {}
                .padding(.horizontal, 20).padding(.top, 12).background(.regularMaterial)
            }
        }
        .navigationTitle("Custom App Icon")
        .navigationBarTitleDisplayMode(.inline)
        .task { await store.refresh() }
    }

    private var searchBox: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField("Camera model or color", text: $searchText)
                .focused($searching)
                .textInputAutocapitalization(.never).autocorrectionDisabled().submitLabel(.search)
                .accessibilityIdentifier("icon-search")
            if !searchText.isEmpty {
                Button { searchText = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                        .frame(width: 44, height: 44)
                }.accessibilityLabel("Clear search")
            }
        }
        .padding(.leading, 14).frame(minHeight: 44)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
    }

    private func tile(_ icon: AppIconChoice) -> some View {
        VStack(spacing: 9) {
            IconArtwork(icon: icon, side: 76)
                .padding(4)
                .overlay {
                    RoundedRectangle(cornerRadius: 21, style: .continuous)
                        .strokeBorder(preview == icon ? Color.accentColor : Color.clear, lineWidth: 2.5)
                }
                .overlay(alignment: .bottomTrailing) {
                    if store.currentIcon == icon {
                        Image(systemName: "checkmark.circle.fill").symbolRenderingMode(.palette)
                            .foregroundStyle(.white, .blue).background(.white, in: Circle())
                            .accessibilityHidden(true)
                    }
                }
            Text(icon.title).font(.caption.weight(preview == icon ? .bold : .medium))
                .foregroundStyle(preview == icon ? Color.accentColor : Color.primary)
                .multilineTextAlignment(.center)
        }.frame(maxWidth: .infinity, alignment: .top)
    }
}

struct AppIconOfferSheet: View {
    @ObservedObject var store: AppIconStore
    let camera: String?
    @State private var icon: AppIconChoice
    @Environment(\.dismiss) private var dismiss

    init(icon: AppIconChoice, store: AppIconStore, camera: String? = nil) {
        self.store = store
        self.camera = camera
        _icon = State(initialValue: icon)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Text(camera.map { "Love your \($0)?" } ?? "\(icon.title) app icon")
                    .font(.title2.bold()).multilineTextAlignment(.center)
                Text("Put it on your Home Screen.").foregroundStyle(.secondary)
                HomeScreenPreview(icon: icon)
                if let camera {
                    let choices = AppIconChoice.finishOptions(for: camera)
                    if choices.count > 1 {
                        HStack(spacing: 8) {
                            ForEach(choices) { option in
                                Button { icon = option } label: {
                                    IconArtwork(icon: option, side: 46).padding(3)
                                        .overlay {
                                            RoundedRectangle(cornerRadius: 13)
                                                .strokeBorder(icon == option ? Color.accentColor : .clear, lineWidth: 2)
                                        }
                                }
                                .accessibilityLabel(option.title)
                                .accessibilityAddTraits(icon == option ? .isSelected : [])
                            }
                        }
                    }
                    Text(icon.title).font(.subheadline.weight(.medium))
                }
                if !store.ownsPurchase {
                    Text("Your purchase helps keep camera features free and ad-free.")
                        .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
                IconActions(store: store, icon: icon, offered: true) { dismiss() }
                Button(camera == nil ? "Not now" : "Maybe later") { dismiss() }
                    .accessibilityIdentifier("offer-not-now")
            }
            .padding(.horizontal, 22).padding(.vertical, 28)
        }
        .presentationDetents([.height(camera == nil ? 490 : 580), .large])
        .presentationDragIndicator(.visible)
        .task { await store.refresh() }
    }
}
#endif
