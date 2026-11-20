import ServiceManagement
import Testing

@testable import TickeTack

/// Verifies the launch-at-login toggle, approval hint and error handling against a fake service
/// (requirements 7.1–7.6).
@MainActor
@Suite struct LoginItemModelTests {
    @Test func aNewInstallShowsTheToggleOff() {
        let model = LoginItemModel(service: FakeLoginItemService())
        #expect(model.status == .notRegistered)
        #expect(!model.isEnabled)
        #expect(!model.needsApproval)
        #expect(model.errorMessage == nil)
    }

    @Test func creatingTheModelNeverRegisters() {
        let service = FakeLoginItemService()
        _ = LoginItemModel(service: service)
        #expect(service.registerCallCount == 0)
        #expect(service.unregisterCallCount == 0)
    }

    @Test func turningOnRegistersAndReReadsTheStatus() {
        let service = FakeLoginItemService()
        let model = LoginItemModel(service: service)
        let readsBefore = service.statusReadCount

        model.setEnabled(true)

        #expect(service.registerCallCount == 1)
        #expect(service.statusReadCount > readsBefore)
        #expect(model.status == .enabled)
        #expect(model.isEnabled)
    }

    @Test func turningOffUnregistersAndReReadsTheStatus() {
        let service = FakeLoginItemService(status: .enabled)
        let model = LoginItemModel(service: service)
        let readsBefore = service.statusReadCount

        model.setEnabled(false)

        #expect(service.unregisterCallCount == 1)
        #expect(service.registerCallCount == 0)
        #expect(service.statusReadCount > readsBefore)
        #expect(model.status == .notRegistered)
        #expect(!model.isEnabled)
    }

    @Test func anExternalStatusChangeAppearsAfterRefresh() {
        let service = FakeLoginItemService()
        let model = LoginItemModel(service: service)

        service.currentStatus = .enabled
        #expect(model.status == .notRegistered)
        model.refresh()
        #expect(model.status == .enabled)

        service.currentStatus = .notRegistered
        model.refresh()
        #expect(!model.isEnabled)
    }

    @Test func approvalRequiredSetsTheApprovalHint() {
        let service = FakeLoginItemService()
        service.statusAfterRegister = .requiresApproval
        let model = LoginItemModel(service: service)

        model.setEnabled(true)

        #expect(model.needsApproval)
        #expect(model.isEnabled)
    }

    @Test func openingSystemSettingsForwardsToTheService() {
        let service = FakeLoginItemService(status: .requiresApproval)
        let model = LoginItemModel(service: service)

        model.openSystemSettings()

        #expect(service.openSystemSettingsCallCount == 1)
    }

    @Test func aFailedRegisterSetsAGermanMessageAndReReadsTheActualStatus() throws {
        let service = FakeLoginItemService()
        service.errorToThrow = FakeLoginItemError()
        let model = LoginItemModel(service: service)
        service.currentStatus = .notFound
        let readsBefore = service.statusReadCount

        model.setEnabled(true)

        let message = try #require(model.errorMessage)
        #expect(message.contains("Anmeldeobjekt konnte nicht geändert werden."))
        #expect(message.contains("Vorgang nicht erlaubt."))
        #expect(service.statusReadCount > readsBefore)
        #expect(model.status == .notFound)
    }

    @Test func aFailedUnregisterSetsAMessageAndKeepsTheActualState() {
        let service = FakeLoginItemService(status: .enabled)
        service.errorToThrow = FakeLoginItemError()
        let model = LoginItemModel(service: service)

        model.setEnabled(false)

        #expect(model.errorMessage != nil)
        #expect(model.status == .enabled)
        #expect(model.isEnabled)
    }

    @Test func refreshKeepsTheErrorMessageAndASuccessfulToggleClearsIt() {
        let service = FakeLoginItemService()
        service.errorToThrow = FakeLoginItemError()
        let model = LoginItemModel(service: service)
        model.setEnabled(true)

        model.refresh()
        #expect(model.errorMessage != nil)

        service.errorToThrow = nil
        model.setEnabled(true)
        #expect(model.errorMessage == nil)
        #expect(model.status == .enabled)
    }

    @Test(arguments: [
        (SMAppService.Status.enabled, LoginItemStatus.enabled),
        (.notRegistered, .notRegistered),
        (.requiresApproval, .requiresApproval),
        (.notFound, .notFound),
    ])
    func theSystemAdapterMapsEveryServiceManagementStatus(
        _ systemStatus: SMAppService.Status,
        _ expected: LoginItemStatus
    ) {
        #expect(SystemLoginItemService.loginItemStatus(for: systemStatus) == expected)
    }
}
