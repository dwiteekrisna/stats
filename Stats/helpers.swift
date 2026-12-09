//
//  helpers.swift
//  Stats
//
//  Created by Serhiy Mytrovtsiy on 13/07/2020.
//  Using Swift 5.0.
//  Running on macOS 10.15.
//
//  Copyright © 2020 Serhiy Mytrovtsiy. All rights reserved.
//

import Cocoa
import Kit
import UserNotifications

extension AppDelegate {
    internal func parseArguments() {
        let args = CommandLine.arguments
        
        if args.contains("--reset") {
            debug("Receive --reset argument. Resetting store (UserDefaults)...")
            Store.shared.reset()
        }
        
        if let disableIndex = args.firstIndex(of: "--disable") {
            if args.indices.contains(disableIndex+1) {
                let disableModules = args[disableIndex+1].split(separator: ",")
                
                disableModules.forEach { (moduleName: Substring) in
                    if let module = modules.first(where: { $0.config.name.lowercased() == moduleName.lowercased()}) {
                        module.unmount()
                    }
                }
            }
        }
        
        if let mountIndex = args.firstIndex(of: "--mount-path") {
            if args.indices.contains(mountIndex+1) {
                let mountPath = args[mountIndex+1]
                let tmp = NSTemporaryDirectory()
                let stdTmp = (tmp as NSString).standardizingPath
                let stdMount = (mountPath as NSString).standardizingPath
                let inTmp = stdMount.hasPrefix(stdTmp) || stdMount.hasPrefix("/private/tmp/") || stdMount.hasPrefix("/tmp/")
                if inTmp, !stdMount.contains("..") {
                    let detach = Process()
                    detach.executableURL = URL(fileURLWithPath: "/usr/bin/hdiutil")
                    detach.arguments = ["detach", mountPath, "-force"]
                    try? detach.run()
                    detach.waitUntilExit()
                    try? FileManager.default.removeItem(atPath: mountPath)
                    
                    debug("DMG was unmounted and mountPath deleted")
                } else {
                    debug("rejected --mount-path outside tmp: \(mountPath)")
                }
            }
        }
        
        if let dmgIndex = args.firstIndex(of: "--dmg-path") {
            if args.indices.contains(dmgIndex+1) {
                let dmgPath = args[dmgIndex+1]
                let stdDmg = (dmgPath as NSString).standardizingPath
                let downloads = (try? FileManager.default.url(for: .downloadsDirectory, in: .userDomainMask, appropriateFor: nil, create: false).path) ?? ""
                let inDownloads = downloads.isEmpty || stdDmg.hasPrefix(downloads)
                if stdDmg.hasSuffix(".dmg"), !stdDmg.contains(".."), inDownloads {
                    try? FileManager.default.removeItem(atPath: dmgPath)
                    debug("DMG was deleted")
                } else {
                    debug("rejected --dmg-path: \(dmgPath)")
                }
            }
        }
    }
    
    internal func parseVersion() {
        let key = "version"
        let currentVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as! String
        guard let updateInterval = AppUpdateInterval(rawValue: Store.shared.string(key: "update-interval", defaultValue: AppUpdateInterval.silent.rawValue)) else {
            return
        }
        
        if !Store.shared.exist(key: key) {
            debug("Previous version not detected. Current version (\(currentVersion) set")
        } else {
            let prevVersion = Store.shared.string(key: key, defaultValue: "")
            if prevVersion == currentVersion {
                return
            }
            
            if updateInterval != .silent && isNewestVersion(currentVersion: prevVersion, latestVersion: currentVersion) {
                let title: String = localizedString("Successfully updated")
                let subtitle: String = localizedString("Stats was updated to v", currentVersion)
                
                let id = showNotification(title: title, subtitle: subtitle, delegate: self)
                DispatchQueue.main.asyncAfter(deadline: .now() + 10) {
                    removeNotification(id)
                }
            }
            
            debug("Detected previous version \(prevVersion). Current version (\(currentVersion) set")
        }
        
        Store.shared.set(key: key, value: currentVersion)
    }
    
    internal func defaultValues() {
        if Store.shared.exist(key: "runAtLoginInitialized") {
            LaunchAtLogin.migrate()
        }
        
        self.updateDockIcon()
        
        self.checkIfShouldShowSupportWindow()
        self.supportActivity.interval = 60 * 60 * 24 * 30
        self.supportActivity.repeats = true
        self.supportActivity.schedule { (completion: @escaping NSBackgroundActivityScheduler.CompletionHandler) in
            DispatchQueue.main.async {
                self.checkIfShouldShowSupportWindow()
            }
            completion(NSBackgroundActivityScheduler.Result.finished)
        }
        
        self.supportRetryActivity.interval = 60 * 30
        self.supportRetryActivity.repeats = true
        self.supportRetryActivity.schedule { (completion: @escaping NSBackgroundActivityScheduler.CompletionHandler) in
            DispatchQueue.main.async {
                self.tryToShowSupportWindow()
            }
            completion(NSBackgroundActivityScheduler.Result.finished)
        }
        
        if Updater.hasDeveloperTeamID,
           let updateInterval = AppUpdateInterval(rawValue: Store.shared.string(key: "update-interval", defaultValue: AppUpdateInterval.silent.rawValue)) {
            self.updateActivity.invalidate()
            self.updateActivity.repeats = true
            
            debug("Application update interval is '\(updateInterval.rawValue)'")
            
            switch updateInterval {
            case .oncePerDay: self.updateActivity.interval = 60 * 60 * 24
            case .oncePerWeek: self.updateActivity.interval = 60 * 60 * 24 * 7
            case .oncePerMonth: self.updateActivity.interval = 60 * 60 * 24 * 30
            case .atStart:
                self.checkForNewVersion()
                return
            case .silent:
                self.checkForNewVersion(silent: true)
                return
            default: return
            }
            
            self.updateActivity.schedule { (completion: @escaping NSBackgroundActivityScheduler.CompletionHandler) in
                self.checkForNewVersion()
                completion(NSBackgroundActivityScheduler.Result.finished)
            }
        }
    }
    
    internal func setup(completion: @escaping () -> Void) {
        let supportDir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("Stats", isDirectory: true)
        let setupMarker = supportDir?.appendingPathComponent(".setup_completed")
        let hasPrefsFlag = Store.shared.exist(key: "setupProcess") || Store.shared.exist(key: "runAtLoginInitialized")
        let hasSupportMarker = setupMarker.map { FileManager.default.fileExists(atPath: $0.path) } ?? false
        let needsBackupRestore = AppUsageStore.shared.needsCompulsorySetupRestore()
        let hasExistingData = !AppUsageStore.shared.isStoreEmpty
        
        // Only skip Setup if prefs exist AND (marker exists OR DB has data) AND no post-uninstall backup restore is pending.
        // This ensures Setup + Compulsory Restore still launches after uninstall even when macOS cfprefsd caches UserDefaults.
        if hasPrefsFlag && (hasSupportMarker || hasExistingData) && !needsBackupRestore {
            if let marker = setupMarker, !hasSupportMarker {
                try? FileManager.default.createDirectory(at: marker.deletingLastPathComponent(), withIntermediateDirectories: true, attributes: nil)
                FileManager.default.createFile(atPath: marker.path, contents: Data())
            }
            completion()
            return
        }
        
        debug("showing the setup window")
        
        let window = self.ensureSetupWindow()
        window.finishHandler = {
            Store.shared.set(key: "setupProcess", value: true)
            if let marker = setupMarker {
                try? FileManager.default.createDirectory(at: marker.deletingLastPathComponent(), withIntermediateDirectories: true, attributes: nil)
                FileManager.default.createFile(atPath: marker.path, contents: Data())
            }
            debug("setup is finished, starting the app")
            completion()
        }
        window.show()
    }
    
    internal func checkForNewVersion(silent: Bool = false) {
        if silent && !Updater.hasDeveloperTeamID {
            return
        }
        updater.check { result, error in
            if error != nil {
                debug("error updater.check(): \(error!.localizedDescription)")
                return
            }
            
            guard let version: version_s = result else {
                debug("download error(): no version found")
                return
            }
            
            if !version.newest {
                return
            }
            
            if silent {
                if let url = URL(string: version.url) {
                    updater.download(url, completion: { path in
                        updater.install(path: path) { error in
                            if let error {
                                showAlert("Error update Stats", error, .critical)
                            }
                        }
                    })
                }
                return
            }
            
            debug("show update view because new version of app found: \(version.latest)")
            
            let center = UNUserNotificationCenter.current()
            center.getNotificationSettings { settings in
                DispatchQueue.main.async {
                    switch settings.authorizationStatus {
                    case .authorized, .provisional:
                        self.showUpdateNotification(version: version)
                    case .denied:
                        self.showUpdateWindow(version: version)
                    case .notDetermined:
                        center.requestAuthorization(options: [.sound, .alert, .badge], completionHandler: { (_, error) in
                            DispatchQueue.main.async {
                                if error == nil {
                                    NSApplication.shared.registerForRemoteNotifications()
                                    self.showUpdateNotification(version: version)
                                } else {
                                    self.showUpdateWindow(version: version)
                                }
                            }
                        })
                    @unknown default:
                        self.showUpdateWindow(version: version)
                        error_msg("unknown notification setting")
                    }
                }
            }
        }
    }
    
    public func checkIfShouldShowSupportWindow() {
        if !Store.shared.exist(key: "setupProcess") && !Store.shared.exist(key: "runAtLoginInitialized") {
            return
        }
        if SystemStats.shared.auth.hasCredentials() {
            guard let plan = SystemStats.shared.plan else { return }
            if plan != .free { return }
        }
        
        let now = Int(Date().timeIntervalSince1970)
        if !Store.shared.exist(key: "support_ts") {
            Store.shared.set(key: "support_ts", value: now)
            return
        }
        
        if Store.shared.bool(key: "support_pending", defaultValue: false) {
            self.tryToShowSupportWindow()
            return
        }
        
        let lastShow = Store.shared.int(key: "support_ts", defaultValue: now)
        let diff = (now - lastShow) / (60 * 60 * 24)
        if diff <= 31 {
            debug("The support window was shown \(diff) days ago, stopping...")
            return
        }
        
        self.markSupportPending()
    }
    
    internal func markSupportPending() {
        if !Store.shared.bool(key: "support_pending", defaultValue: false) {
            Store.shared.set(key: "support_pending", value: true)
            Store.shared.set(key: "support_pending_ts", value: Int(Date().timeIntervalSince1970))
        }
        self.tryToShowSupportWindow()
    }
    
    public func tryToShowSupportWindow(interaction: Bool = false) {
        guard Store.shared.bool(key: "support_pending", defaultValue: false) else { return }
        
        if SystemStats.shared.auth.hasCredentials() {
            guard let plan = SystemStats.shared.plan else { return }
            if plan != .free {
                Store.shared.set(key: "support_pending", value: false)
                return
            }
        }
        
        let now = Int(Date().timeIntervalSince1970)
        let pendingTS = Store.shared.int(key: "support_pending_ts", defaultValue: now)
        let pendingDays = (now - pendingTS) / (60 * 60 * 24)
        
        DispatchQueue.global(qos: .utility).async {
            if UserContext.isScreenLocked() {
                debug("the support window is delayed: the screen is locked")
                return
            }
            if !interaction && UserContext.secondsSinceLastInput() > 60 {
                debug("the support window is delayed: no recent user activity")
                return
            }
            if !(interaction && pendingDays > 7), let reason = UserContext.busyReason() {
                debug("the support window is delayed: \(reason)")
                return
            }
            DispatchQueue.main.async {
                guard Store.shared.bool(key: "support_pending", defaultValue: false) else { return }
                Store.shared.set(key: "support_pending", value: false)
                Store.shared.set(key: "support_ts", value: Int(Date().timeIntervalSince1970))
                self.ensureSupportWindow().show()
            }
        }
    }
    
    private func showUpdateNotification(version: version_s) {
        debug("show update notification")
        _ = showNotification(
            title: localizedString("New version available"),
            subtitle: localizedString("Click to install the new version of Stats"),
            userInfo: ["url": version.url],
            delegate: self
        )
    }
    
    private func showUpdateWindow(version: version_s) {
        debug("show update window")
        
        DispatchQueue.main.async(execute: {
            self.ensureUpdateWindow().open(version)
        })
    }
    
    @objc internal func listenForAppPause() {
        for m in modules {
            if self.pauseState && m.enabled {
                m.disable()
            } else if !self.pauseState && !m.enabled && Store.shared.bool(key: "\(m.config.name)_state", defaultValue: m.config.defaultState) {
                m.enable()
            }
        }
        self.icon()
    }
    
    internal func icon() {
        if self.pauseState {
            guard self.menuBarItem == nil else { return }
            
            self.menuBarItem = NSStatusBar.system.statusItem(withLength: AppIcon.size.width)
            DispatchQueue.main.async(execute: {
                self.menuBarItem?.autosaveName = "Stats"
            })
            self.menuBarItem?.button?.addSubview(AppIcon())
            
            self.menuBarItem?.button?.target = self
            self.menuBarItem?.button?.action = #selector(self.openSettings)
            self.menuBarItem?.button?.sendAction(on: [.leftMouseDown, .rightMouseDown])
        } else {
            if let item = self.menuBarItem {
                NSStatusBar.system.removeStatusItem(item)
            }
            self.menuBarItem = nil
        }
    }
    
    @objc internal func openSettings() {
        NotificationCenter.default.post(name: .toggleSettings, object: nil, userInfo: ["module": "Dashboard"])
    }
    
    internal func handleKeyEvent(_ event: NSEvent) {
        var keyCodes: [UInt16] = []
        if event.modifierFlags.contains(.control) { keyCodes.append(59) }
        if event.modifierFlags.contains(.shift) { keyCodes.append(60) }
        if event.modifierFlags.contains(.command) { keyCodes.append(55) }
        if event.modifierFlags.contains(.option) { keyCodes.append(58) }
        keyCodes.append(event.keyCode)
        
        guard !keyCodes.isEmpty,
              let module = modules.first(where: { $0.enabled && $0.popupKeyboardShortcut == keyCodes }),
              let widget = module.menuBar.widgets.first(where: { $0.isActive }),
              let window = widget.item.window else { return }
        
        NotificationCenter.default.post(name: .togglePopup, object: nil, userInfo: [
            "module": module.name,
            "widget": widget.type,
            "origin": window.frame.origin,
            "center": window.frame.width/2
        ])
    }
    
    // Workaround for the WindowServer "Invalid window" log spam on macOS Tahoe (#3212, #2829).
    //
    // On Tahoe every layout pass on an NSStatusBarWindow schedules a tiling-constraints sync
    // (-[NSWindow(NSFullScreen) _refreshTilingConstraints:]) that calls
    // SLSPackagesSetWindowConstraints with the window number. A status bar window has no regular
    // server-side window on Tahoe (the low 32 bits of its windowNumber are zero), so WindowServer
    // rejects every call and logs "_CGXPackagesSetWindowConstraints: Invalid window" on each
    // widget update. The gate (-[NSWindow(NSFullScreen) _needsTilingConstraintUpdate]) returns
    // true whenever the app is inactive, which for a menu bar app is almost always.
    //
    // Overriding the gate on NSStatusBarWindow only (a status bar window can never be tiled)
    // stops the sync from ever being scheduled; all other windows keep the default behavior.
    internal func suppressStatusBarTilingConstraintUpdates() {
        guard #available(macOS 26.0, *) else { return }
        let selector = NSSelectorFromString("_needsTilingConstraintUpdate")
        guard let cls = NSClassFromString("NSStatusBarWindow"),
              let method = class_getInstanceMethod(cls, selector) else { return }
        let block: @convention(block) (AnyObject) -> Bool = { _ in false }
        class_addMethod(cls, selector, imp_implementationWithBlock(block), method_getTypeEncoding(method))
    }
    
    @objc internal func handleStatusBarOrderChange() {
        self.scheduleStatusBarOrderReconcile()
    }
    
    internal func scheduleStatusBarOrderReconcile(delays: [TimeInterval] = [0.15, 0.8]) {
        self.statusBarReconcileWorkItems.forEach { $0.cancel() }
        self.statusBarReconcileWorkItems.removeAll()
        
        for delay in delays {
            let item = DispatchWorkItem { [weak self] in
                self?.reconcileStatusBarOrderIfNeeded()
            }
            self.statusBarReconcileWorkItems.append(item)
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: item)
        }
    }
    
    internal func reconcileStatusBarOrderIfNeeded() {
        guard !self.pauseState,
              !Store.shared.bool(key: "CombinedModules", defaultValue: true),
              !Store.shared.bool(key: "keep_menubar_positions", defaultValue: false) else {
            return
        }
        
        struct StatusSlot {
            let id: String
            let frame: (x: CGFloat, maxX: CGFloat, width: CGFloat, screen: NSScreen?)?
            let setVisible: (Bool) -> Void
        }
        
        var slots: [StatusSlot] = []
        for module in modules.filter({ $0.enabled }).sorted(by: { $0.combinedPosition < $1.combinedPosition }) {
            if module.menuBar.oneView {
                if module.menuBar.hasMenuBarItem {
                    slots.append(StatusSlot(
                        id: module.menuBar.statusBarID,
                        frame: module.menuBar.menuBarItemFrame,
                        setVisible: { module.menuBar.setupMenuBarItem($0) }
                    ))
                }
            } else {
                let widgets = module.menuBar.activeWidgets.sorted { $0.position < $1.position }
                for w in widgets where w.hasMenuBarItem {
                    slots.append(StatusSlot(
                        id: w.statusBarID,
                        frame: w.menuBarItemFrame,
                        setVisible: { w.setMenuBarItem(state: $0) }
                    ))
                }
            }
        }
        
        let frames = slots.compactMap { $0.frame }
        guard frames.count >= 2, frames.count == slots.count else { return }
        
        let screens = Set(frames.compactMap { $0.screen })
        guard screens.count <= 1 else { return }
        
        let isOrdered = zip(frames, frames.dropFirst()).allSatisfy { $0.x < $1.x }
        let hasSplitGap = zip(frames, frames.dropFirst()).contains { ($0.1.x - $0.0.maxX) > 20 }
        let hasTightPreference: Bool = {
            let prefs = slots.compactMap { UserDefaults.standard.object(forKey: "NSStatusItem Preferred Position \($0.id)") as? NSNumber }.map { $0.doubleValue }
            guard prefs.count == slots.count else { return false }
            return zip(zip(prefs, prefs.dropFirst()), frames).contains { pair, leftFrame in
                (pair.0 - pair.1) < Double(leftFrame.width) + 12.0
            }
        }()
        guard !isOrdered || hasSplitGap || hasTightPreference else { return }
        
        let screenMaxX = (screens.first ?? NSScreen.main)?.frame.maxX ?? (frames.map { $0.maxX }.max() ?? 1920)
        let maxRightX = frames.map { $0.maxX }.max() ?? (screenMaxX - 360)
        var offsetFromRight = max(360.0, Double(screenMaxX - maxRightX))
        
        var preferredOffsets: [(String, Double)] = []
        for idx in slots.indices.reversed() {
            preferredOffsets.append(("NSStatusItem Preferred Position \(slots[idx].id)", offsetFromRight))
            if idx > 0 {
                let nextLeftWidth = Double(max(44, frames[idx - 1].width))
                offsetFromRight += max(64.0, nextLeftWidth + 28.0)
            }
        }
        
        slots.forEach { $0.setVisible(false) }
        for (key, value) in preferredOffsets {
            UserDefaults.standard.set(value, forKey: key)
        }
        slots.reversed().forEach { $0.setVisible(true) }
    }
}
