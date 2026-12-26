import Darwin

enum DeveloperMode {
    /// Whether Developer Mode is on, or nil if iOS doesn't let Loci read it.
    static var isOn: Bool? {
        var value: Int32 = 0
        var size = MemoryLayout<Int32>.size
        guard sysctlbyname("security.mac.amfi.developer_mode_status", &value, &size, nil, 0) == 0 else { return nil }
        return value != 0
    }
}
