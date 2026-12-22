import Darwin
import Foundation

/// Lightweight in-process profiler for the `--profile <seconds>` launch flag.
/// Samples CPU time, wakeups and physical footprint via `proc_pid_rusage` so runtime
/// cost can be measured on machines where external tools like `top` are unavailable.
enum PerformanceProbe {
    struct Sample {
        let userNanoseconds: UInt64
        let systemNanoseconds: UInt64
        let physFootprintBytes: UInt64
        let peakFootprintBytes: UInt64
        let idleWakeups: UInt64
        let interruptWakeups: UInt64
    }

    static func sample() -> Sample? {
        var info = rusage_info_v4()
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { rusagePointer in
                proc_pid_rusage(getpid(), RUSAGE_INFO_V4, rusagePointer)
            }
        }
        guard result == 0 else { return nil }
        return Sample(
            userNanoseconds: info.ri_user_time,
            systemNanoseconds: info.ri_system_time,
            physFootprintBytes: info.ri_phys_footprint,
            peakFootprintBytes: info.ri_lifetime_max_phys_footprint,
            idleWakeups: info.ri_pkg_idle_wkups,
            interruptWakeups: info.ri_interrupt_wkups
        )
    }

    static func megabytes(_ bytes: UInt64) -> String {
        String(format: "%.1f MB", Double(bytes) / (1024 * 1024))
    }

    /// Measures a steady-state window after a short warm-up and prints one summary block.
    static func run(seconds: Double, label: String, warmup: Double = 1.5, afterWarmup: (() -> Void)? = nil) {
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(warmup * 1_000_000_000))
            afterWarmup?()
            try? await Task.sleep(nanoseconds: 250_000_000)
            guard let start = sample() else {
                print("PROFILE FAILED: proc_pid_rusage unavailable")
                exit(1)
            }
            let startWall = ProcessInfo.processInfo.systemUptime
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            guard let end = sample() else {
                print("PROFILE FAILED: proc_pid_rusage unavailable")
                exit(1)
            }
            let elapsed = ProcessInfo.processInfo.systemUptime - startWall
            let cpuNanoseconds = (end.userNanoseconds - start.userNanoseconds) + (end.systemNanoseconds - start.systemNanoseconds)
            let cpuPercent = Double(cpuNanoseconds) / (elapsed * 1_000_000_000) * 100
            let userPercent = Double(end.userNanoseconds - start.userNanoseconds) / (elapsed * 1_000_000_000) * 100
            let systemPercent = Double(end.systemNanoseconds - start.systemNanoseconds) / (elapsed * 1_000_000_000) * 100
            let wakeups = (end.idleWakeups - start.idleWakeups) + (end.interruptWakeups - start.interruptWakeups)
            let wakeupsPerSecond = Double(wakeups) / elapsed

            print(String(format: "PROFILE %@ — %.1fs steady window", label, elapsed))
            print(String(format: "  CPU: %.2f%% (user %.2f%%, system %.2f%%)", cpuPercent, userPercent, systemPercent))
            print(String(format: "  Wakeups: %.1f/s (idle %llu, interrupt %llu)", wakeupsPerSecond, end.idleWakeups - start.idleWakeups, end.interruptWakeups - start.interruptWakeups))
            print("  Memory: footprint \(megabytes(end.physFootprintBytes)), peak \(megabytes(end.peakFootprintBytes))")
            exit(0)
        }
    }
}
