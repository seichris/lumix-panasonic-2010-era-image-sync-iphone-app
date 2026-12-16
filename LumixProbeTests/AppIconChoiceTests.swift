import XCTest
#if os(iOS)
import UIKit
#endif
@testable import GM1Sync

final class AppIconChoiceTests: XCTestCase {
    func testAlternateIconNamesMatchAssetCatalogNames() {
        XCTAssertNil(AppIconChoice.primary.alternateIconName)
        XCTAssertEqual(AppIconChoice.gm1sOrange.alternateIconName, "GM1SOrange")
        XCTAssertEqual(AppIconChoice.fz1000.alternateIconName, "FZ1000")
        XCTAssertEqual(AppIconChoice.primary.title, "Black Camera")
        XCTAssertEqual(AppIconChoice.g85.title, "G85 / G80")
        XCTAssertEqual(AppIconChoice.primary.previewAssetName, "BlackCameraIconPreview")
        XCTAssertEqual(AppIconChoice.gx85.previewAssetName, "GX85IconPreview")
    }

    func testRetiredAlternatesLeaveTheDefaultSelectable() {
        XCTAssertNil(AppIconChoice.selection(for: "AppIcon"))
        XCTAssertNil(AppIconChoice.selection(for: "BlackCamera"))
        XCTAssertEqual(AppIconChoice.selection(for: nil), .primary)
        XCTAssertEqual(AppIconChoice.selection(for: "GM1SOrange"), .gm1sOrange)
    }

    func testEveryChoiceHasAUniquePreview() {
        let previewNames = AppIconChoice.allCases.map(\.previewAssetName)

        XCTAssertEqual(Set(previewNames).count, AppIconChoice.allCases.count)
    }

    func testSearchByRegionalModelNameAndColor() {
        XCTAssertEqual(AppIconChoice.matching("dmc-zs50 red"), [.tz70Red])
        XCTAssertEqual(AppIconChoice.matching("FZ330"), [.fz300])
        XCTAssertEqual(AppIconChoice.matching("LUMIX GM1"), AppIconChoice.matching("GM1"))
        XCTAssertEqual(AppIconChoice.matching("DC-GX880"), AppIconChoice.matching("GF10"))
        XCTAssertEqual(AppIconChoice.matching("TZ85"), AppIconChoice.matching("TZ80"))
        XCTAssertEqual(AppIconChoice.matching("  "), AppIconChoice.allCases)
        XCTAssertTrue(AppIconChoice.matching("Lens").isEmpty)
        XCTAssertTrue(AppIconChoice.matching("no-such-model").isEmpty)
    }

    func testCameraModelIconsCoverTheEntireCameraList() {
        let listed = Set(CameraCompatibilityCatalog.allCameras.map(\.models))
        let iconRows = AppIconChoice.allCases.compactMap(\.cameraModels)
        XCTAssertEqual(Set(iconRows), listed)
        XCTAssertNil(AppIconChoice.primary.cameraModels)
    }

    func testCamerasGetTheirIconsInPickerOrder() {
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DMC-GM1"), [.gm1Silver, .gm1AllBlack, .gm1Orange, .gm1White, .gm1ColetteBlue])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DMC-GM1S"), [.gm1sOrange, .gm1sBlue, .gm1sBrown])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DMC-GM5"), [.gm5, .gm5Red, .gm5Green])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DMC-GX80 / GX85"), [.gx85, .gx85Silver, .gx80Brown])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DC-GX9"), [.gx9, .gx9Silver])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DMC-G80 / G81 / G85"), [.g85])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DMC-GF6"), [.gf6, .gf6White, .gf6Brown, .gf6Red])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DMC-GX7"), [.gx7, .gx7Silver])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DMC-GX8"), [.gx8, .gx8Silver])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DMC-G6"), [.g6, .g6Silver, .g6White])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DMC-GF7"), [.gf7, .gf7BlackSilver, .gf7Pink, .gf7Brown, .gf7White])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DMC-G7 / G70"), [.g7, .g7Silver])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DMC-GF8"), [.gf8, .gf8Brown, .gf8Pink, .gf8Orange, .gf8Silver])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DC-GF9 / GX800 / GX850"), [.gf9, .gf9Silver, .gf9Pink, .gf9Orange, .gx800Brown])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DC-GF10 / GX880"), [.gf10, .gf10Orange, .gf10White, .gx880SilverBlack])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DMC-FT5 / TS5"), [.ft5, .ft5Silver, .ft5Blue, .ft5Orange])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DMC-TZ40 / TZ41 / TZ37 / ZS30 / ZS27"), [.tz40, .tz40Silver, .tz40Red, .tz40White])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DMC-SZ9"), [.sz9, .sz9Silver, .sz9Pink])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DMC-LF1"), [.lf1, .lf1White])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DMC-SZ8"), [.sz8Black, .sz8Silver, .sz8Pink, .sz8White])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DMC-TZ60 / TZ61 / ZS40"), [.tz60, .tz60Silver])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DMC-TZ55 / TZ56 / ZS35"), [.tz55, .tz55White, .tz55Red])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DMC-LX100"), [.lx100, .lx100Silver])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DMC-TZ70 / TZ71 / ZS50"), [.tz70, .tz70Silver, .tz70Red])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DMC-TZ57 / TZ58 / ZS45"), [.tz57, .tz57Brown, .tz57White])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DMC-TZ80 / TZ81 / TZ85 / ZS60"), [.tz80, .tz80Silver, .tz85White])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DC-TZ90 / TZ91 / TZ92 / TZ93 / ZS70"), [.tz90, .tz90Silver])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DC-LX100M2"), [.lx100m2])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DMC-SZ10"), [.sz10, .sz10Silver, .sz10White, .sz10Pink])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DMC-FT6 / TS6"), [.ft6, .ft6Blue, .ft6Red, .ft6Orange, .ft6Camouflage])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DMC-TZ100 / TZ101 / TZ110 / ZS100 / ZS110"), [.tz100, .tz100Silver, .tz100Red])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DC-TZ200 / TZ200D / TZ202 / TZ202D / TZ220 / TZ220D / ZS200 / ZS200D / ZS220 / ZS220D"), [.tz200, .tz200DarkSilver])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DC-FT7 / TS7"), [.ft7, .ft7Blue, .ft7Orange])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DC-TZ95 / TZ95D / TZ96 / TZ96D / TZ97 / ZS80 / ZS80D"), [.tz95, .tz95White, .tz95Silver])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DC-TZ99 / ZS99"), [.tz99, .tz99White, .tz99Silver])
        XCTAssertEqual(AppIconChoice.icons(forCamera: "Panasonic DC-TZ300 / ZS300"), [.tz300, .tz300Gray])
    }

#if os(iOS)
    /// Every choice has its preview image and, except Black Camera, an alternate icon the
    /// build registered (from `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES`).
    func testEveryChoiceIsInTheAppBundle() throws {
        let icons = try XCTUnwrap(Bundle.main.object(forInfoDictionaryKey: "CFBundleIcons") as? [String: Any])
        let alternates = try XCTUnwrap(icons["CFBundleAlternateIcons"] as? [String: Any])
        let primary = try XCTUnwrap(icons["CFBundlePrimaryIcon"] as? [String: Any])
        XCTAssertEqual(primary["CFBundleIconName"] as? String, "BlackCamera")
        XCTAssertEqual(Set(alternates.keys), Set(AppIconChoice.allCases.compactMap(\.alternateIconName)))
        XCTAssertNotNil(UIImage(named: "BlueCameraIconPreview"))
        for icon in AppIconChoice.allCases {
            XCTAssertNotNil(UIImage(named: icon.previewAssetName), "Missing preview for \(icon.title)")
            if let name = icon.alternateIconName {
                XCTAssertNotNil(alternates[name], "Missing alternate icon \(name)")
            }
        }
    }
#endif
}
