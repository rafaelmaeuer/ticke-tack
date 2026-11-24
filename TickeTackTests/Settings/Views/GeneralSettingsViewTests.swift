import AppKit
import SwiftUI
import Testing

@testable import TickeTack

/// Verifies the hosted general tab with fake screens and a fake login item service: the monitor picker entries,
/// the selection written to the store, the launch-at-login states, the menu bar toggle and the quit button
/// (requirements 3.1, 3.4, 3.8, 6.7, 6.10, 7.1, 7.4–7.6, 8.4, 8.7).
@MainActor @Suite(.serialized) struct GeneralSettingsViewTests {
    private let testDefaults: TestDefaults
    private var defaults: UserDefaults { testDefaults.defaults }

    private let builtIn = ScreenDescriptor.fake(id: 1, name: "Integriertes Retina-Display", isMain: true)
    private let external = ScreenDescriptor.fake(id: 2, name: "LG UltraFine")

    init() throws {
        testDefaults = try TestDefaults(suiteName: "TickeTackTests.GeneralSettingsView")
    }

    private func makeView(
        screens: [ScreenDescriptor]? = nil,
        service: FakeLoginItemService = FakeLoginItemService(),
        terminate: @escaping @MainActor () -> Void = {}
    ) -> (view: GeneralSettingsView, settings: SettingsStore, screens: FakeScreenProvider) {
        let settings = SettingsStore(defaults: defaults)
        let provider = FakeScreenProvider(screens: screens ?? [builtIn, external])
        let view = GeneralSettingsView(
            settings: settings,
            loginItem: LoginItemModel(service: service),
            screenProvider: provider,
            terminate: terminate
        )
        return (view, settings, provider)
    }

    // MARK: Hosting

    @Test func theHostedTabLaysOutWithIsolatedFakes() {
        let hostingView = NSHostingView(rootView: makeView().view)
        hostingView.frame = CGRect(x: 0, y: 0, width: 480, height: 400)
        hostingView.layoutSubtreeIfNeeded()

        #expect(hostingView.fittingSize.width > 0)
        #expect(hostingView.fittingSize.height > 0)
    }

    @Test func appearingReReadsTheLoginStatus() async {
        let service = FakeLoginItemService()
        let view = makeView(service: service).view
        let window = NSWindow(
            contentRect: CGRect(x: 0, y: 0, width: 480, height: 400),
            styleMask: [.titled],
            backing: .buffered,
            defer: true
        )
        window.isReleasedWhenClosed = false
        defer { window.close() }
        let readsBeforeAppear = service.statusReadCount
        service.currentStatus = .enabled

        window.contentView = NSHostingView(rootView: view)
        window.contentView?.layoutSubtreeIfNeeded()

        #expect(await waitUntil { service.statusReadCount > readsBeforeAppear })
        #expect(view.launchAtLoginBinding.wrappedValue)
    }

    // MARK: Monitor picker

    @Test func thePickerListsAllDisplaysThenEachConnectedScreen() {
        let view = makeView().view

        let options = view.monitorOptions
        #expect(options.map(\.id) == [nil, 1, 2])
        #expect(options.map(\.label) == ["Alle Monitore", "Integriertes Retina-Display", "LG UltraFine"])
        #expect(options.allSatisfy { $0.isConnected })
    }

    @Test func thePickerFollowsScreenChanges() {
        let (view, _, provider) = makeView()

        provider.connectedScreens = [builtIn]

        #expect(view.monitorOptions.map(\.id) == [nil, 1])
    }

    @Test func aStoredAbsentDisplayIsListedAsNotConnected() throws {
        let (view, settings, _) = makeView(screens: [builtIn])
        settings.monitorSelection = .display(id: 7, name: "Studio Display")

        let options = view.monitorOptions
        #expect(options.map(\.id) == [nil, 1, 7])
        let absent = try #require(options.last)
        #expect(!absent.isConnected)
        #expect(absent.label == "Studio Display (nicht verbunden)")
        #expect(view.monitorSelectionBinding.wrappedValue == 7)
    }

    @Test func aStoredConnectedDisplayIsNotListedTwice() {
        let (view, settings, _) = makeView()
        settings.monitorSelection = .display(id: 2, name: "LG UltraFine")

        #expect(view.monitorOptions.map(\.id) == [nil, 1, 2])
    }

    @Test func choosingADisplayStoresItsIdAndName() throws {
        let (view, settings, _) = makeView()

        view.monitorSelectionBinding.wrappedValue = 2

        #expect(settings.monitorSelection == .display(id: 2, name: "LG UltraFine"))
        #expect(SettingsStore(defaults: defaults).monitorSelection == .display(id: 2, name: "LG UltraFine"))
    }

    @Test func choosingAllDisplaysStoresAllDisplays() {
        let (view, settings, _) = makeView()
        settings.monitorSelection = .display(id: 1, name: "Integriertes Retina-Display")

        view.monitorSelectionBinding.wrappedValue = nil

        #expect(settings.monitorSelection == .allDisplays)
        #expect(view.monitorSelectionBinding.wrappedValue == nil)
    }

    // MARK: Menu bar item and quit

    @Test func theMenuBarToggleIsOnByDefaultAndFollowsTheStore() {
        let (view, settings, _) = makeView()

        #expect(view.menuBarItemBinding.wrappedValue)

        settings.isMenuBarItemShown = false
        #expect(!view.menuBarItemBinding.wrappedValue)
    }

    @Test func theMenuBarToggleWritesTheStoreImmediately() {
        let (view, settings, _) = makeView()

        view.menuBarItemBinding.wrappedValue = false
        #expect(!settings.isMenuBarItemShown)
        #expect(!SettingsStore(defaults: defaults).isMenuBarItemShown)

        view.menuBarItemBinding.wrappedValue = true
        #expect(settings.isMenuBarItemShown)
        #expect(SettingsStore(defaults: defaults).isMenuBarItemShown)
    }

    @Test func theQuitButtonCallsTheInjectedTerminateAction() {
        var terminateCount = 0
        let view = makeView(terminate: { terminateCount += 1 }).view

        view.handleQuit()

        #expect(terminateCount == 1)
    }

    // MARK: Launch at login

    @Test func launchAtLoginIsOffForANewInstall() {
        let view = makeView().view

        #expect(!view.launchAtLoginBinding.wrappedValue)
        #expect(!view.isApprovalHintShown)
        #expect(view.errorMessage == nil)
    }

    @Test func togglingCallsRegisterAndUnregister() {
        let service = FakeLoginItemService()
        let view = makeView(service: service).view

        view.launchAtLoginBinding.wrappedValue = true
        #expect(service.registerCallCount == 1)
        #expect(view.launchAtLoginBinding.wrappedValue)

        view.launchAtLoginBinding.wrappedValue = false
        #expect(service.unregisterCallCount == 1)
        #expect(!view.launchAtLoginBinding.wrappedValue)
    }

    @Test func theApprovalStateShowsTheHintAndOpensSystemSettings() {
        let service = FakeLoginItemService()
        service.statusAfterRegister = .requiresApproval
        let view = makeView(service: service).view

        view.launchAtLoginBinding.wrappedValue = true
        #expect(view.isApprovalHintShown)

        view.handleOpenSystemSettings()
        #expect(service.openSystemSettingsCallCount == 1)
    }

    @Test func aFailedToggleExposesTheErrorAndTheActualState() throws {
        let service = FakeLoginItemService()
        service.errorToThrow = FakeLoginItemError()
        let view = makeView(service: service).view

        view.launchAtLoginBinding.wrappedValue = true

        let message = try #require(view.errorMessage)
        #expect(message.contains("Anmeldeobjekt konnte nicht geändert werden."))
        #expect(!view.launchAtLoginBinding.wrappedValue)
    }

    @Test func handleAppearPicksUpAChangeMadeInSystemSettings() {
        let service = FakeLoginItemService()
        let view = makeView(service: service).view
        service.currentStatus = .requiresApproval

        view.handleAppear()

        #expect(view.launchAtLoginBinding.wrappedValue)
        #expect(view.isApprovalHintShown)
    }
}
