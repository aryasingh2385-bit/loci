import Foundation

/// Works out which setup step to show. One step is open at a time, and the next one
/// opens by itself when the current one is done.
struct SetupProgress: Equatable {
    enum Step: Int, CaseIterable {
        case developerMode = 1, pairing, vpn, test
    }

    /// What iOS says about Developer Mode, or nil when Loci can't read it.
    var developerModeOn: Bool?
    /// The person said it's on, for when Loci can't read it.
    var developerModeConfirmed = false
    var paired = false
    var vpnConnected = false
    /// The connection has worked with the current pairing.
    var tested = false

    func isDone(_ step: Step) -> Bool {
        switch step {
        case .developerMode:
            return developerModeOn == true || developerModeConfirmed || (paired && developerModeOn == nil)
        case .pairing: return paired
        // Stop turns Clash Mi off, so once everything has worked that isn't a problem.
        case .vpn: return vpnConnected || isDone(.test)
        case .test: return tested && paired
        }
    }

    /// The first step that still needs something, or nil when setup is finished.
    var current: Step? { Step.allCases.first { !isDone($0) } }
}
