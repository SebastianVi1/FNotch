import Foundation
import Testing
@testable import FNotchCore

private struct Boom: Error, LocalizedError { var errorDescription: String? { "boom" } }

/// Stands in for the system's login item registry, which is the source of truth.
private final class FakeLoginItems: LoginItemService, @unchecked Sendable {
    var status: LoginItemStatus = .notRegistered
    var failure: Error?
    var registerResult: LoginItemStatus = .enabled

    func register() throws {
        if let failure { throw failure }
        status = registerResult
    }
    func unregister() throws {
        if let failure { throw failure }
        status = .notRegistered
    }
}

@MainActor @Test func launchAtLoginIsOffWhenTheSystemHasNoLoginItem() {
    #expect(LaunchAtLogin(service: FakeLoginItems()).isOn == false)
}

@MainActor @Test func turningItOnRegistersWithTheSystem() {
    let system = FakeLoginItems()
    let model = LaunchAtLogin(service: system)
    model.setOn(true)
    #expect(system.status == .enabled)
    #expect(model.isOn)
}

@MainActor @Test func turningItOffUnregistersWithTheSystem() {
    let system = FakeLoginItems()
    system.status = .enabled
    let model = LaunchAtLogin(service: system)
    model.setOn(false)
    #expect(system.status == .notRegistered)
    #expect(model.isOn == false)
}

@MainActor @Test func refreshPicksUpChangesMadeInSystemSettings() {
    let system = FakeLoginItems()
    let model = LaunchAtLogin(service: system)
    system.status = .enabled
    model.refresh()
    #expect(model.isOn)
    system.status = .notRegistered
    model.refresh()
    #expect(model.isOn == false)
}

@MainActor @Test func approvalPendingIsReportedAndNotHidden() {
    let system = FakeLoginItems()
    system.registerResult = .requiresApproval
    let model = LaunchAtLogin(service: system)
    model.setOn(true)
    #expect(model.needsApproval)
    #expect(model.isOn == false)
}

@MainActor @Test func aFailureIsShownAndTheSwitchShowsTheRealState() {
    let system = FakeLoginItems()
    system.failure = Boom()
    let model = LaunchAtLogin(service: system)
    model.setOn(true)
    #expect(model.errorMessage == "boom")
    #expect(model.isOn == false)
}

@MainActor @Test func aLaterSuccessClearsTheError() {
    let system = FakeLoginItems()
    system.failure = Boom()
    let model = LaunchAtLogin(service: system)
    model.setOn(true)
    system.failure = nil
    model.setOn(true)
    #expect(model.errorMessage == nil)
    #expect(model.isOn)
}

@MainActor @Test func aMissingLoginItemCountsAsOffWithoutAnError() {
    let system = FakeLoginItems()
    system.status = .notFound
    let model = LaunchAtLogin(service: system)
    #expect(model.isOn == false)
    #expect(model.errorMessage == nil)
}
