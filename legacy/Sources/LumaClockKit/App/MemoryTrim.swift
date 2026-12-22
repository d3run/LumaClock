import Darwin
import Foundation

/// Returns memory to the system when the settings window closes. SwiftUI keeps a large
/// allocator arena alive after its view tree is torn down; clearing our own caches and
/// nudging malloc to release free pages brings the resident footprint back down to the
/// clock-only baseline until Settings is opened again.
@MainActor
enum MemoryTrim {
    static func releaseCaches() {
        ClockMetrics.clearCache()
        SystemFontCatalog.reload()
        for _ in 0..<2 {
            malloc_zone_pressure_relief(nil, 0)
        }
    }
}
