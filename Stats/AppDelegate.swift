//
//  AppDelegate.swift
//  Stats
//
//  Created by Serhiy Mytrovtsiy on 28.05.2019.
//  Copyright © 2019 Serhiy Mytrovtsiy. All rights reserved.
//

import Cocoa

import Kit
import UserNotifications

import CPU
import RAM
import Disk
import Net
import Battery
import Sensors
import GPU
import Bluetooth
import Clock
import Remote

let updater = Updater(github: "exelban/stats", url: "https://api.mac-stats.com/release/latest")
var modules: [Module] = [
    CPU(),
    GPU(),
    RAM(),
    Disk(),
    Sensors(),
    Network(),
    Battery(),
    Bluetooth(),
    Clock(),
    Remote()
]

@main
class AppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    internal var settingsWindow: SettingsWindow?
    internal var updateWindow: UpdateWindow?
    internal var setupWindow: SetupWindow?
    internal var supportWindow: SupportWindow?
    
    internal var menuBarItem: NSStatusItem? = nil
    internal var combinedView: CombinedView = CombinedView()
    internal var modulesMounted: Bool = false
    
    internal let updateActivity = NSBackgroundActivityScheduler(identifier: "eu.exelban.Stats.updateCheck")
    internal let supportActivity = NSBackgroundActivityScheduler(identifier: "eu.exelban.Stats.support")
    internal let supportRetryActivity = NSBackgroundActivityScheduler(identifier: "eu.exelban.Stats.supportRetry")
    
    internal var clickInNotification: Bool = false
    
    internal var pauseState: Bool {
        Store.shared.bool(key: "pause", defaultValue: false)
    }
    
    private var startTS: Date?
    private var launchStart: Date?
    internal var statusBarReconcileWorkItems: [DispatchWorkItem] = []
    private var bundleRemovalMonitor: PathRemovalMonitor?
    private var sigtermSource: DispatchSourceSignal?
    private let backupTerminationLock = NSLock()
    private static let reopenDistributedNotification = Notification.Name("eu.exelban.Stats.reopen")
    
    static func main() {
        if CommandLine.arguments.contains("--silent-backup") {
            _ = AppUsageStore.shared.performDailyBackupIfNeeded(force: true)
            exit(0)
        }
        let launchStart = Date()
        Self.enforceSingleInstance()
        let app = NSApplication.shared
        let delegate = AppDelegate()
        delegate.launchStart = launchStart
        app.delegate = delegate
        app.run()
    }
    
    private static func enforceSingleInstance() {
        guard let bundleID = Bundle.main.bundleIdentifier else { return }
        let currentPID = ProcessInfo.processInfo.processIdentifier
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
            .filter { $0.processIdentifier != currentPID }
        guard !others.isEmpty else { return }
        
        let currentBundleURL = Bundle.main.bundleURL.standardizedFileURL
        let currentExecModDate: Date? = {
            guard let execURL = Bundle.main.executableURL,
                  let values = try? execURL.resourceValues(forKeys: [.contentModificationDateKey]) else {
                return nil
            }
            return values.contentModificationDate
        }()
        
        // Same up-to-date binary already running: bring up Settings and exit duplicate launch
        if others.count == 1, let existing = others.first,
           existing.bundleURL?.standardizedFileURL == currentBundleURL,
           let launchDate = existing.launchDate,
           let execModDate = currentExecModDate,
           execModDate <= launchDate {
            DistributedNotificationCenter.default().postNotificationName(
                self.reopenDistributedNotification,
                object: nil,
                userInfo: nil,
                deliverImmediately: true
            )
            if #available(macOS 14.0, *) {
                existing.activate()
            } else {
                existing.activate(options: [.activateIgnoringOtherApps])
            }
            exit(0)
        }
        
        // Different path or newer installed build: terminate older/duplicate instances cleanly before opening DB locks
        for other in others {
            if !other.terminate() {
                other.forceTerminate()
            }
        }
        let deadline = Date().addingTimeInterval(2.0)
        while Date() < deadline && others.contains(where: { !$0.isTerminated }) {
            Thread.sleep(forTimeInterval: 0.05)
        }
        for other in others where !other.isTerminated {
            other.forceTerminate()
        }
        let forceDeadline = Date().addingTimeInterval(0.5)
        while Date() < forceDeadline && others.contains(where: { !$0.isTerminated }) {
            Thread.sleep(forTimeInterval: 0.05)
        }
    }
    
    func applicationDidFinishLaunching(_ aNotification: Notification) {
        let startingPoint = self.launchStart ?? Date()
        
        self.suppressStatusBarTilingConstraintUpdates()
        self.parseArguments()
        self.parseVersion()
        SMCHelper.shared.checkForUpdate()
        self.setup {
            modules.sorted(by: { $0.combinedPosition > $1.combinedPosition }).forEach{ $0.mount() }
            self.modulesMounted = true
            self.showSettingsIfNoActiveWidgets()
            self.scheduleStatusBarOrderReconcile(delays: [0.15, 0.8])
        }
        self.defaultValues()
        self.icon()
        
        NotificationCenter.default.addObserver(self, selector: #selector(self.listenForAppPause), name: .pause, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(self.handleToggleSettings), name: .toggleSettings, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(self.handleRemoteAuthenticated), name: .remoteAuthenticated, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(self.handleRemoteUpdate), name: .remoteUpdate, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(self.handlePopupVisibility), name: .popupVisibilityChanged, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(self.handleStatusBarOrderChange), name: .toggleModule, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(self.handleStatusBarOrderChange), name: .toggleWidget, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(self.handleStatusBarOrderChange), name: .moduleRearrange, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(self.handleStatusBarOrderChange), name: .widgetRearrange, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(self.handleStatusBarOrderChange), name: .toggleOneView, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(self.handleStatusBarOrderChange), name: .pause, object: nil)
        DistributedNotificationCenter.default().addObserver(self, selector: #selector(self.handleDistributedReopen), name: Self.reopenDistributedNotification, object: nil)
        self.startUninstallBackupWatchers()
        
        NSEvent.addGlobalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { [weak self] event in
            self?.handleKeyEvent(event)
        }
        NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { [weak self] event in
            self?.handleKeyEvent(event)
            return event
        }
        
        info("Stats started in \((startingPoint.timeIntervalSinceNow * -1).rounded(toPlaces: 4)) seconds")
        self.startTS = Date()
    }
    
    func applicationWillTerminate(_ aNotification: Notification) {
        self.bundleRemovalMonitor?.stop()
        self.bundleRemovalMonitor = nil
        self.sigtermSource?.cancel()
        self.sigtermSource = nil
        modules.forEach{ $0.terminate() }
        self.performSilentPreUninstallBackup()
        DB.shared.flush()
        SystemStats.shared.terminate()
    }
    
    private func performSilentPreUninstallBackup() {
        self.backupTerminationLock.lock()
        defer { self.backupTerminationLock.unlock() }
        AppUsageStore.shared.flush()
        _ = AppUsageStore.shared.performDailyBackupIfNeeded(force: true)
    }
    
    private func startUninstallBackupWatchers() {
        self.bundleRemovalMonitor = PathRemovalMonitor(url: Bundle.main.bundleURL) { [weak self] in
            self?.performSilentPreUninstallBackup()
        }
        
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(self.handleWorkspacePowerOff),
            name: NSWorkspace.willPowerOffNotification,
            object: nil
        )
        
        Darwin.signal(SIGTERM, SIG_IGN)
        let sigterm = DispatchSource.makeSignalSource(signal: SIGTERM, queue: DispatchQueue.global(qos: .userInitiated))
        sigterm.setEventHandler { [weak self] in
            self?.performSilentPreUninstallBackup()
            DB.shared.flush()
            exit(0)
        }
        self.sigtermSource = sigterm
        sigterm.resume()
    }
    
    @objc private func handleWorkspacePowerOff() {
        self.performSilentPreUninstallBackup()
    }
    
    func applicationDidUpdate(_ notification: Notification) {
        self.updateDockIcon()
    }
    
    internal func updateDockIcon() {
        let showDockIcon = Store.shared.bool(key: "dockIcon", defaultValue: false) && NSApp.windows.contains {
            $0.isMiniaturized || ($0.isVisible && $0.canBecomeMain)
        }
        let policy: NSApplication.ActivationPolicy = showDockIcon ? .regular : .accessory
        if NSApp.activationPolicy() != policy {
            NSApp.setActivationPolicy(policy)
        }
    }
    
    deinit {
        self.bundleRemovalMonitor?.stop()
        self.sigtermSource?.cancel()
        NotificationCenter.default.removeObserver(self)
        DistributedNotificationCenter.default().removeObserver(self)
        NSWorkspace.shared.notificationCenter.removeObserver(self)
    }
    
    @objc private func handleDistributedReopen() {
        DispatchQueue.main.async {
            let window = self.ensureSettingsWindow()
            window.setIsVisible(true)
            window.makeKeyAndOrderFront(self)
            if #available(macOS 14.0, *) {
                NSApp.activate()
            } else {
                NSApp.activate(ignoringOtherApps: true)
            }
        }
    }
    
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if self.clickInNotification {
            self.clickInNotification = false
            return true
        }
        guard let startTS = self.startTS, Date().timeIntervalSince(startTS) > 2 else { return false }
        
        let window = self.ensureSettingsWindow()
        if flag {
            window.makeKeyAndOrderFront(self)
        } else {
            window.setIsVisible(true)
        }
        
        return true
    }
    
    @objc private func handleToggleSettings(_ notification: Notification) {
        let module = notification.userInfo?["module"] as? String
        self.ensureSettingsWindow().open(module: module)
    }
    
    @objc private func handleRemoteAuthenticated() {
        DispatchQueue.main.async {
            self.checkIfShouldShowSupportWindow()
        }
    }
    
    @objc private func handleRemoteUpdate() {
        guard Updater.hasDeveloperTeamID else { return }
        DispatchQueue.main.async {
            self.checkForNewVersion(silent: true)
        }
    }
    
    @objc private func handlePopupVisibility(_ notification: Notification) {
        guard let state = notification.userInfo?["state"] as? Bool, !state else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            self.tryToShowSupportWindow(interaction: true)
        }
    }
    
    private func showSettingsIfNoActiveWidgets() {
        if self.pauseState { return }
        if Store.shared.bool(key: "CombinedModules", defaultValue: true), CombinedModulesWidget.current != .widgets { return }
        let hasActive = modules.contains(where: { $0.enabled != false && $0.available != false && $0.menuBar.widgets.contains(where: { $0.isActive }) })
        if hasActive { return }
        self.ensureSettingsWindow().setIsVisible(true)
    }
    
    internal func ensureSettingsWindow() -> SettingsWindow {
        if let w = self.settingsWindow { return w }
        let w = SettingsWindow()
        w.onClose = { [weak self] in
            self?.settingsWindow = nil
            self?.tryToShowSupportWindow(interaction: true)
        }
        self.settingsWindow = w
        return w
    }
    
    internal func ensureUpdateWindow() -> UpdateWindow {
        if let w = self.updateWindow { return w }
        let w = UpdateWindow()
        w.onClose = { [weak self] in self?.updateWindow = nil }
        self.updateWindow = w
        return w
    }
    
    internal func ensureSetupWindow() -> SetupWindow {
        if let w = self.setupWindow { return w }
        let w = SetupWindow()
        w.onClose = { [weak self] in self?.setupWindow = nil }
        self.setupWindow = w
        return w
    }
    
    internal func ensureSupportWindow() -> SupportWindow {
        if let w = self.supportWindow { return w }
        let w = SupportWindow()
        w.onClose = { [weak self] in self?.supportWindow = nil }
        self.supportWindow = w
        return w
    }
    
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        self.clickInNotification = true
        
        if let uri = response.notification.request.content.userInfo["url"] as? String {
            debug("Downloading new version of app...")
            if let url = URL(string: uri) {
                updater.download(url, completion: { path in
                    updater.install(path: path) { error in
                        if let error {
                            showAlert("Error update Stats", error, .critical)
                        }
                    }
                })
            }
        }
        
        completionHandler()
    }
}
