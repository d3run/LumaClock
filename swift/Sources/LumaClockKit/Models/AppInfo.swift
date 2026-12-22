import Foundation

public enum AppInfo {
    public static let displayName = "LumaClock"
    public static let bundleIdentifier = "com.lumaclock.app"
    public static let fallbackVersion = "2.0.2"

    public static var version: String {
        (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? fallbackVersion
    }

    public static var build: String {
        (Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String) ?? "1"
    }
}
