import SwiftUI

// In-app bug reports (BugFiler), filed as issues in the private danfoygel/packyderm-bugs, where bugflow triages them.
// Debug builds only: the ones run from Xcode and installed on the family's devices. Release builds, which go to the
// App Store, have no bug button and no token, and scripts/bug-reports-build.sh removes BugFiler's privacy manifests
// from them (the App Store privacy answers say "Data Not Collected").

#if DEBUG
import BugFilerUI
import EventKit

extension BugFiler {
    /// The token comes from the `BugReportToken` Info.plist key, which scripts/bug-reports-build.sh fills in from the
    /// Mac's keychain; until it's there, reports wait on the phone.
    @MainActor
    static func packyderm() -> BugFiler {
        let filer = BugFiler(configuration: Configuration(
            repository: Repository("danfoygel/packyderm-bugs")!,
            mode: .dedicated,
            appName: "Packyderm",
            markerName: "packyderm-fixed",
            statusLabels: [.init("fixing", "Being fixed"), .init("pr-open", "Fix ready")])) {
            let token = Bundle.main.object(forInfoDictionaryKey: "BugReportToken") as? String
            return token?.isEmpty == false ? token : nil
        }
        filer.details = { _ in
            let defaults = UserDefaults.standard
            let calendars = (defaults.string(forKey: SettingsKey.calendarIDs) ?? "")
                .split(separator: "\n").count
            let home = defaults.string(forKey: SettingsKey.homeName) ?? ""
            return [
                .init("Home", home.isEmpty ? "not set" : home),
                .init("Calendar access", calendarAccess),
                .init("Calendars scanned", calendars == 0 ? "not chosen" : "\(calendars)"),
                .init("Look ahead", "\(defaults.object(forKey: SettingsKey.lookaheadDays) as? Int ?? 60) days"),
                .init("Units", defaults.string(forKey: SettingsKey.temperatureUnit)
                      ?? TemperatureUnit.localeDefault.rawValue),
            ]
        }
        return filer
    }

    private static var calendarAccess: String {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .notDetermined: "not asked yet"
        case .restricted: "restricted"
        case .denied: "denied"
        case .fullAccess: "full"
        case .writeOnly: "write only"
        @unknown default: "unknown"
        }
    }
}
#endif

extension View {
    /// The bug button, next to a screen's `navigationTitle`, in Debug builds; nothing in Release.
    @ViewBuilder
    func reportsBugs(file: String = #fileID, line: Int = #line) -> some View {
        #if DEBUG
        bugButton(file: file, line: line)
        #else
        self
        #endif
    }
}

#if DEBUG
/// At the app's root: gives the screens below the filer, and files waiting reports at launch.
struct BugReportsRoot: ViewModifier {
    @State private var filer = BugFiler.packyderm()

    func body(content: Content) -> some View {
        content
            .bugFiler(filer)
            .task { await filer.sync() }
    }
}
#endif
