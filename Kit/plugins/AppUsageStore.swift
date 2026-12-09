//
//  AppUsageStore.swift
//  Kit
//
//  Created for Stats Network - Per-App Usage Tracking
//  Little Snitch-inspired network usage persistence & interactive timeline queries
//

import Cocoa

// MARK: - Notifications

public extension Notification.Name {
    static let appUsageMidnightReset = Notification.Name("eu.exelban.Stats.AppUsageMidnightReset")
    static let appUsageUpdated = Notification.Name("eu.exelban.Stats.AppUsageUpdated")
    static let appUsageRangeChanged = Notification.Name("eu.exelban.Stats.AppUsageRangeChanged")
}

// MARK: - Per-App Network Usage Models

public enum NetworkTimeRange: String, CaseIterable, Codable {
    case last1min = "1min"
    case last5min = "5min"
    case last1h = "1h"
    case last24h = "24h"
    case last1d = "1d"
    case last7d = "7d"
    case last1m = "1m"
    case last3m = "3m"
    case last6m = "6m"
    case last1y = "1y"
    
    /// Standard time ranges shown in compact popup picker
    public static var summaryRanges: [NetworkTimeRange] {
        [.last1min, .last5min, .last1h, .last24h, .last1d, .last7d, .last1m, .last3m, .last6m, .last1y]
    }
    
    public var isRolling: Bool {
        switch self {
        case .last1min, .last5min, .last1h, .last24h:
            return true
        default:
            return false
        }
    }
    
    public var shortLabel: String {
        switch self {
        case .last1min: return "1m"
        case .last5min: return "5m"
        case .last1h:   return "1h"
        case .last24h:  return "24h"
        case .last1d:   return "1d"
        case .last7d:   return "7d"
        case .last1m:   return "1mo"
        case .last3m:   return "3mo"
        case .last6m:   return "6mo"
        case .last1y:   return "1y"
        }
    }
    
    public var displayName: String {
        switch self {
        case .last1min: return localizedString("One Minute")
        case .last5min: return localizedString("Last 5 Minutes")
        case .last1h:   return localizedString("One Hour")
        case .last24h:  return localizedString("Last 24 Hours")
        case .last1d:   return localizedString("Today (1d)")
        case .last7d:   return localizedString("Last 7 Days")
        case .last1m:   return localizedString("Last Month")
        case .last3m:   return localizedString("3 Months")
        case .last6m:   return localizedString("6 Months")
        case .last1y:   return localizedString("1 Year")
        }
    }
    
    /// Exact rolling windows for 1m/5m/1h/24h, or 00:00-anchored calendar windows for 7d..1y.
    public func dateWindow(offset: Int = 0, at referenceDate: Date = Date()) -> (start: Date, end: Date) {
        let cal = Calendar.current
        let now = referenceDate
        
        switch self {
        case .last1min:
            let end = (offset == 0) ? now : now.addingTimeInterval(Double(offset) * 60)
            let start = end.addingTimeInterval(-60)
            return (start, end)
        case .last5min:
            let end = (offset == 0) ? now : now.addingTimeInterval(Double(offset) * 300)
            let start = end.addingTimeInterval(-300)
            return (start, end)
        case .last1h:
            let end = (offset == 0) ? now : now.addingTimeInterval(Double(offset) * 3600)
            let start = end.addingTimeInterval(-3600)
            return (start, end)
        case .last24h:
            let end = (offset == 0) ? now : now.addingTimeInterval(Double(offset) * 86400)
            let start = end.addingTimeInterval(-86400)
            return (start, end)
        case .last1d:
            let todayStart = cal.startOfDay(for: now)
            if offset == 0 {
                return (todayStart, now)
            }
            let start = cal.date(byAdding: .day, value: offset, to: todayStart) ?? todayStart
            let end = cal.date(byAdding: .day, value: 1, to: start) ?? now
            return (start, min(end, now))
        case .last7d:
            let todayStart = cal.startOfDay(for: now)
            if offset == 0 {
                let start = cal.date(byAdding: .day, value: -6, to: todayStart) ?? todayStart
                return (start, now)
            }
            let end = cal.date(byAdding: .day, value: offset * 7 + 1, to: todayStart) ?? now
            let start = cal.date(byAdding: .day, value: -7, to: end) ?? todayStart
            return (start, min(end, now))
        case .last1m:
            let todayStart = cal.startOfDay(for: now)
            if offset == 0 {
                let start = cal.date(byAdding: .month, value: -1, to: todayStart) ?? todayStart
                return (start, now)
            }
            let endAnchor = cal.date(byAdding: .day, value: 1, to: todayStart) ?? now
            let end = cal.date(byAdding: .month, value: offset, to: endAnchor) ?? now
            let start = cal.date(byAdding: .month, value: -1, to: end) ?? todayStart
            return (start, min(end, now))
        case .last3m:
            let todayStart = cal.startOfDay(for: now)
            if offset == 0 {
                let start = cal.date(byAdding: .month, value: -3, to: todayStart) ?? todayStart
                return (start, now)
            }
            let endAnchor = cal.date(byAdding: .day, value: 1, to: todayStart) ?? now
            let end = cal.date(byAdding: .month, value: offset * 3, to: endAnchor) ?? now
            let start = cal.date(byAdding: .month, value: -3, to: end) ?? todayStart
            return (start, min(end, now))
        case .last6m:
            let todayStart = cal.startOfDay(for: now)
            if offset == 0 {
                let start = cal.date(byAdding: .month, value: -6, to: todayStart) ?? todayStart
                return (start, now)
            }
            let endAnchor = cal.date(byAdding: .day, value: 1, to: todayStart) ?? now
            let end = cal.date(byAdding: .month, value: offset * 6, to: endAnchor) ?? now
            let start = cal.date(byAdding: .month, value: -6, to: end) ?? todayStart
            return (start, min(end, now))
        case .last1y:
            let todayStart = cal.startOfDay(for: now)
            if offset == 0 {
                let start = cal.date(byAdding: .year, value: -1, to: todayStart) ?? todayStart
                return (start, now)
            }
            let endAnchor = cal.date(byAdding: .day, value: 1, to: todayStart) ?? now
            let end = cal.date(byAdding: .year, value: offset, to: endAnchor) ?? now
            let start = cal.date(byAdding: .year, value: -1, to: end) ?? todayStart
            return (start, min(end, now))
        }
    }
    
    public var startDate: Date {
        self.dateWindow(offset: 0).start
    }
}

/// Per-app cumulative usage record (persisted)
public struct App_Network_Record: Codable {
    public var bundleID: String
    public var name: String
    public var iconData: Data?
    public var totalUpload: Int64
    public var totalDownload: Int64
    public var lastSeen: Date
    public var isDeleted: Bool
    public var firstSeen: Date
    
    public var totalUsage: Int64 {
        self.totalUpload + self.totalDownload
    }
    
    public init(bundleID: String = "", name: String = "", iconData: Data? = nil,
                totalUpload: Int64 = 0, totalDownload: Int64 = 0,
                lastSeen: Date = Date(), isDeleted: Bool = false, firstSeen: Date = Date()) {
        self.bundleID = bundleID
        self.name = name
        self.iconData = iconData
        self.totalUpload = totalUpload
        self.totalDownload = totalDownload
        self.lastSeen = lastSeen
        self.isDeleted = isDeleted
        self.firstSeen = firstSeen
    }
}

/// Per-app usage snapshot for a time bucket (minute or hour granularity)
public struct App_Network_Bucket: Codable {
    public var bundleID: String
    public var name: String
    public var upload: Int64
    public var download: Int64
    public var timestamp: Date
    
    public init(bundleID: String = "", name: String = "", upload: Int64 = 0, download: Int64 = 0, timestamp: Date = Date()) {
        self.bundleID = bundleID
        self.name = name
        self.upload = upload
        self.download = download
        self.timestamp = timestamp
    }
}

/// Short-term sample for live Little Snitch-style vertical bar graphs
public struct App_Network_TrafficSample {
    public let timestamp: Date
    public let upload: Int64
    public let download: Int64
    
    public init(timestamp: Date = Date(), upload: Int64 = 0, download: Int64 = 0) {
        self.timestamp = timestamp
        self.upload = upload
        self.download = download
    }
}

/// Timeline slot returned for the interactive bidirectional inspector chart
public struct App_Network_TimelineSlot {
    public let startDate: Date
    public let endDate: Date
    public let label: String
    public let shortAxisLabel: String
    public let upload: Int64
    public let download: Int64
}

public struct App_Network_DynamicWindow {
    public let minutes: Int
    public let windowSeconds: TimeInterval
    public let needleSlotCount: Int
    public let leftAxisLabel: String
}

/// Aggregated per-app result returned from time-range queries
public struct App_Network_Aggregate {
    public var record: App_Network_Record
    public var rangeUpload: Int64
    public var rangeDownload: Int64
    public var liveUpload: Int64
    public var liveDownload: Int64
    public var recentSamples: [App_Network_TrafficSample]
    
    public var rangeTotal: Int64 {
        self.rangeUpload + self.rangeDownload
    }
    
    public var liveTotal: Int64 {
        self.liveUpload + self.liveDownload
    }
    
    public init(
        record: App_Network_Record,
        rangeUpload: Int64,
        rangeDownload: Int64,
        liveUpload: Int64 = 0,
        liveDownload: Int64 = 0,
        recentSamples: [App_Network_TrafficSample] = []
    ) {
        self.record = record
        self.rangeUpload = rangeUpload
        self.rangeDownload = rangeDownload
        self.liveUpload = liveUpload
        self.liveDownload = liveDownload
        self.recentSamples = recentSamples
    }
    
    public var icon: NSImage? {
        if let data = self.record.iconData, let image = NSImage(data: data) {
            return image
        }
        if self.record.bundleID == "apple.system.macos" {
            return NSImage(named: NSImage.computerName)
        }
        if !self.record.bundleID.hasPrefix("pid."),
           let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: self.record.bundleID) {
            return NSWorkspace.shared.icon(forFile: url.path)
        }
        if !self.record.isDeleted {
            return NSImage(systemSymbolName: "terminal.fill", accessibilityDescription: nil)
                ?? NSImage(systemSymbolName: "network", accessibilityDescription: nil)
        }
        return NSImage(systemSymbolName: "questionmark.app.dashed", accessibilityDescription: nil)
    }
}

public struct App_Network_BackupSnapshot: Codable {
    public var version: Int
    public var backupDay: String
    public var backedUpAt: Date
    public var records: [App_Network_Record]
    public var hourlyBuckets: [App_Network_Bucket]
    public var minuteBuckets: [App_Network_Bucket]
    
    public init(
        version: Int = 1,
        backupDay: String,
        backedUpAt: Date = Date(),
        records: [App_Network_Record],
        hourlyBuckets: [App_Network_Bucket],
        minuteBuckets: [App_Network_Bucket]
    ) {
        self.version = version
        self.backupDay = backupDay
        self.backedUpAt = backedUpAt
        self.records = records
        self.hourlyBuckets = hourlyBuckets
        self.minuteBuckets = minuteBuckets
    }
}

public struct App_Network_BackupSummary {
    public let backupDay: String
    public let backedUpAt: Date
    public let appCount: Int
    public let totalUpload: Int64
    public let totalDownload: Int64
    public let fileURL: URL
}

public enum NetworkBucketGranularity {
    case auto
    case samples
    case minutes
    case hours
}

// MARK: - Persistence Engine

public class AppUsageStore {
    public static let shared = AppUsageStore()
    
    private let queue = DispatchQueue(label: "eu.exelban.Stats.AppUsageStore", attributes: .concurrent)
    private let dbQueue = DispatchQueue(label: "eu.exelban.Stats.AppUsageStore.DB")
    private var lldb: LLDB? = nil
    private let customDBPath: String?
    private let customBackupPath: String?
    
    // In-memory store (loaded once from LevelDB on startup for instant UI queries)
    private var _records: [String: App_Network_Record] = [:]
    private var _hourlyBuckets: [String: [Date: App_Network_Bucket]] = [:]
    private var _minuteBuckets: [String: [Date: App_Network_Bucket]] = [:]
    
    // Dirty keys waiting for disk flush
    private var _dirtyRecords: Set<String> = []
    private var _dirtyBuckets: [String: Set<Date>] = [:]
    private var _dirtyMinuteBuckets: [String: Set<Date>] = [:]
    
    // Instantaneous live speeds & rolling 5+ minute samples (time-pruned over 360s regardless of poll rate)
    private var _liveRates: [String: (upload: Int64, download: Int64)] = [:]
    private var _recentAppSamples: [String: [App_Network_TrafficSample]] = [:]
    private var _recentGlobalSamples: [App_Network_TrafficSample] = []
    private let recentSampleRetention: TimeInterval = 360
    private let safetyMaxRecentSamples = 2000
    private let minuteRetention: TimeInterval = 48 * 3600
    private var sessionStartDate: Date = Date()
    
    private var flushTimer: DispatchSourceTimer?
    private var lastBurstFlush: Date = .distantPast
    private var midnightTimer: DispatchSourceTimer?
    private var exactMidnightTimer: DispatchSourceTimer?
    private var wakeObserver: NSObjectProtocol?
    private var dayChangeObserver: NSObjectProtocol?
    private var timeZoneObserver: NSObjectProtocol?
    private var lastMidnightDay: Date?
    
    private let cumulativePrefix = "appnet@cumulative@"
    private let hourlyPrefix = "appnet@hourly@"
    private let minutePrefix = "appnet@min@"
    
    public init(dbPath: String? = nil, backupFilePath: String? = nil) {
        self.customDBPath = dbPath
        self.customBackupPath = backupFilePath
        self.sessionStartDate = Date()
        self.lastMidnightDay = Calendar.current.startOfDay(for: Date())
        self.setupDB()
        self.loadAllFromDisk()
        self.startFlushTimer()
        self.startMidnightTimer()
        self.scheduleExactMidnightBackupTimer()
        self.observeSystemWake()
        self.dbQueue.async { [weak self] in
            _ = self?.writeDailyBackupInternal(force: false, at: Date())
        }
    }
    
    deinit {
        self.flushTimer?.cancel()
        self.midnightTimer?.cancel()
        self.exactMidnightTimer?.cancel()
        if let wakeObserver = self.wakeObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(wakeObserver)
        }
        if let dayChangeObserver = self.dayChangeObserver {
            NotificationCenter.default.removeObserver(dayChangeObserver)
        }
        if let timeZoneObserver = self.timeZoneObserver {
            NotificationCenter.default.removeObserver(timeZoneObserver)
        }
        self.flush()
        self.lldb?.close()
    }
    
    // MARK: - Settings Helpers
    
    private var retentionDays: Int {
        Store.shared.int(key: "Network_appRetentionDays", defaultValue: 365)
    }
    
    private var maxRetention: TimeInterval {
        TimeInterval(max(1, self.retentionDays)) * 24 * 60 * 60
    }
    
    // MARK: - Setup
    
    private func setupDB() {
        let fileManager = FileManager.default
        if let customPath = self.customDBPath {
            let parent = URL(fileURLWithPath: customPath).deletingLastPathComponent()
            try? fileManager.createDirectory(at: parent, withIntermediateDirectories: true, attributes: nil)
            self.lldb = LLDB(customPath)
            return
        }
        let supportPath = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!.appendingPathComponent("Stats")
        let tmpPath = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("Stats")
        
        for path in [supportPath, tmpPath] {
            try? fileManager.createDirectory(at: path, withIntermediateDirectories: true, attributes: nil)
            let dbPath = path.appendingPathComponent("appnet_lldb").path
            if let lldb = LLDB(dbPath) {
                self.lldb = lldb
                return
            }
        }
    }
    
    private func loadAllFromDisk() {
        guard let lldb = self.lldb else { return }
        
        var loadedRecords: [String: App_Network_Record] = [:]
        if let values = lldb.findRange(self.cumulativePrefix, from: self.cumulativePrefix, to: "\(self.cumulativePrefix)~") {
            for (_, value) in values {
                guard let data = value.data(using: .utf8),
                      let record = try? JSONDecoder().decode(App_Network_Record.self, from: data) else { continue }
                loadedRecords[record.bundleID] = record
            }
        }
        
        let cutoff = Date().addingTimeInterval(-self.maxRetention)
        let minCutoff = Date().addingTimeInterval(-self.minuteRetention)
        var loadedHourly: [String: [Date: App_Network_Bucket]] = [:]
        var loadedMinute: [String: [Date: App_Network_Bucket]] = [:]
        
        for bundleID in loadedRecords.keys {
            let encoded = self.encodeBundleID(bundleID)
            
            let hPrefix = "\(self.hourlyPrefix)\(encoded)@"
            let hStart = "\(hPrefix)\(self.timestampKey(self.hourBoundary(cutoff)))"
            let hEnd = "\(hPrefix)\(self.timestampKey(Date().addingTimeInterval(3600)))"
            if let values = lldb.findRange(hPrefix, from: hStart, to: hEnd) {
                var appMap: [Date: App_Network_Bucket] = [:]
                for (_, value) in values {
                    guard let data = value.data(using: .utf8),
                          let bucket = try? JSONDecoder().decode(App_Network_Bucket.self, from: data) else { continue }
                    let hTs = self.hourBoundary(bucket.timestamp)
                    if var existing = appMap[hTs] {
                        existing.upload += bucket.upload
                        existing.download += bucket.download
                        appMap[hTs] = existing
                    } else {
                        var normalized = bucket
                        normalized.timestamp = hTs
                        appMap[hTs] = normalized
                    }
                }
                if !appMap.isEmpty { loadedHourly[bundleID] = appMap }
            }
            
            let mPrefix = "\(self.minutePrefix)\(encoded)@"
            let mStart = "\(mPrefix)\(self.timestampKey(self.minuteBoundary(minCutoff)))"
            let mEnd = "\(mPrefix)\(self.timestampKey(Date().addingTimeInterval(120)))"
            if let values = lldb.findRange(mPrefix, from: mStart, to: mEnd) {
                var minMap: [Date: App_Network_Bucket] = [:]
                for (_, value) in values {
                    guard let data = value.data(using: .utf8),
                          let bucket = try? JSONDecoder().decode(App_Network_Bucket.self, from: data) else { continue }
                    let mTs = self.minuteBoundary(bucket.timestamp)
                    if var existing = minMap[mTs] {
                        existing.upload += bucket.upload
                        existing.download += bucket.download
                        minMap[mTs] = existing
                    } else {
                        var normalized = bucket
                        normalized.timestamp = mTs
                        minMap[mTs] = normalized
                    }
                }
                if !minMap.isEmpty { loadedMinute[bundleID] = minMap }
            }
        }
        
        self.queue.sync(flags: .barrier) {
            self._records = loadedRecords
            self._hourlyBuckets = loadedHourly
            self._minuteBuckets = loadedMinute
        }
        self.mergeLegacyPidRecords()
    }
    
    /// Merge any legacy `pid.*` records into matching real app bundleIDs or `macOS` system group
    public func mergeLegacyPidRecords() {
        let systemDaemons: Set<String> = [
            "mDNSResponder", "apsd", "syslogd", "sharingd", "rapportd",
            "identityservice", "netbiosd", "syspolicyd", "airportd", "wifip2pd",
            "ControlCenter", "replicatord", "cloudd", "nsurlsessiond", "trustd",
            "wifianalyticsd", "symptomsd", "locationd", "timed", "softwareupdated",
            "networkserviceproxy", "networkservicep", "networkservice",
            "storedownloadd", "appstoreagent", "biomesyncd", "chronod",
            "parsecd", "mds_stores", "mdworker_shared",
            "AuthenticationServicesAgent", "AuthenticationSer"
        ]
        
        var runningApps: [(bundleID: String, name: String)] = []
        for app in NSWorkspace.shared.runningApplications {
            if let bid = app.bundleIdentifier, let name = app.localizedName, !name.isEmpty {
                runningApps.append((bid, name))
            }
        }
        
        var merges: [(from: String, to: String, name: String)] = []
        self.queue.sync {
            let realApps: [(bundleID: String, name: String)] = self._records.values
                .filter { !$0.bundleID.hasPrefix("pid.") && $0.bundleID != "apple.system.macos" }
                .map { ($0.bundleID, $0.name) } + runningApps
            
            for (bid, rec) in self._records {
                if bid == "com.apple.WebKit.Networking" || bid == "com.apple.Safari.Networking" || rec.name == "Safari Networking" {
                    merges.append((bid, "com.apple.Safari", "Safari"))
                    continue
                }
                if bid.hasPrefix("com.apple.AuthenticationServices") || rec.name.hasPrefix("AuthenticationServices") {
                    merges.append((bid, "apple.system.macos", "macOS"))
                    continue
                }
                guard bid.hasPrefix("pid.") else { continue }
                let rawName = String(bid.dropFirst(4))
                if systemDaemons.contains(rawName) {
                    merges.append((bid, "apple.system.macos", "macOS"))
                    continue
                }
                if rawName.hasPrefix("Safari") {
                    merges.append((bid, "com.apple.Safari", "Safari"))
                    continue
                }
                let target = rawName.lowercased()
                let trimmedHelper = target
                    .replacingOccurrences(of: " helper", with: "")
                    .replacingOccurrences(of: " h", with: "")
                    .trimmingCharacters(in: .whitespaces)
                if let match = realApps.first(where: {
                    let candidate = $0.name.lowercased()
                    guard candidate.count >= 3 else { return false }
                    return candidate == target || target.hasPrefix(candidate) || (trimmedHelper.count >= 3 && candidate.hasPrefix(trimmedHelper))
                }) {
                    merges.append((bid, match.bundleID, match.name))
                }
            }
        }
        
        guard !merges.isEmpty else { return }
        self.queue.sync(flags: .barrier) {
            for item in merges {
                guard let oldRec = self._records.removeValue(forKey: item.from) else { continue }
                let oldHours = self._hourlyBuckets.removeValue(forKey: item.from) ?? [:]
                let oldMins = self._minuteBuckets.removeValue(forKey: item.from) ?? [:]
                
                if var dest = self._records[item.to] {
                    dest.totalUpload += oldRec.totalUpload
                    dest.totalDownload += oldRec.totalDownload
                    dest.lastSeen = max(dest.lastSeen, oldRec.lastSeen)
                    dest.firstSeen = min(dest.firstSeen, oldRec.firstSeen)
                    self._records[item.to] = dest
                } else {
                    let preservedIcon: Data? = (item.to == "apple.system.macos" || item.to == "com.apple.Safari") ? nil : oldRec.iconData
                    self._records[item.to] = App_Network_Record(
                        bundleID: item.to,
                        name: item.name,
                        iconData: preservedIcon,
                        totalUpload: oldRec.totalUpload,
                        totalDownload: oldRec.totalDownload,
                        lastSeen: oldRec.lastSeen,
                        isDeleted: false,
                        firstSeen: oldRec.firstSeen
                    )
                }
                self._dirtyRecords.insert(item.to)
                
                for (_, bucket) in oldHours {
                    let hTs = self.hourBoundary(bucket.timestamp)
                    if var existing = self._hourlyBuckets[item.to]?[hTs] {
                        existing.upload += bucket.upload
                        existing.download += bucket.download
                        self._hourlyBuckets[item.to]?[hTs] = existing
                    } else {
                        var moved = bucket
                        moved.bundleID = item.to
                        moved.name = item.name
                        moved.timestamp = hTs
                        self._hourlyBuckets[item.to, default: [:]][hTs] = moved
                    }
                    self._dirtyBuckets[item.to, default: []].insert(hTs)
                }
                
                for (_, bucket) in oldMins {
                    let mTs = self.minuteBoundary(bucket.timestamp)
                    if var existing = self._minuteBuckets[item.to]?[mTs] {
                        existing.upload += bucket.upload
                        existing.download += bucket.download
                        self._minuteBuckets[item.to]?[mTs] = existing
                    } else {
                        var moved = bucket
                        moved.bundleID = item.to
                        moved.name = item.name
                        moved.timestamp = mTs
                        self._minuteBuckets[item.to, default: [:]][mTs] = moved
                    }
                    self._dirtyMinuteBuckets[item.to, default: []].insert(mTs)
                }
            }
        }
        
        self.dbQueue.async {
            for item in merges {
                let encoded = self.encodeBundleID(item.from)
                _ = self.lldb?.deleteOne("\(self.cumulativePrefix)\(encoded)")
                if let keys = self.lldb?.keys("\(self.hourlyPrefix)\(encoded)@") as? [String] {
                    _ = self.lldb?.deleteMany(keys)
                }
                if let keys = self.lldb?.keys("\(self.minutePrefix)\(encoded)@") as? [String] {
                    _ = self.lldb?.deleteMany(keys)
                }
            }
            self.persistDirtyToDisk()
        }
    }
    
    // MARK: - Recording Usage
    
    public func recordTick(
        deltas: [String: (name: String, upload: Int64, download: Int64, liveUpload: Int64, liveDownload: Int64, iconData: Data?)],
        at now: Date = Date()
    ) {
        let hourTimestamp = self.hourBoundary(now)
        let minuteTimestamp = self.minuteBoundary(now)
        
        self.queue.async(flags: .barrier) {
            let latestSampleTS = max(now, self._recentGlobalSamples.last?.timestamp ?? now)
            let cutoff = latestSampleTS.addingTimeInterval(-self.recentSampleRetention)
            let hadPriorSamples = !self._recentGlobalSamples.isEmpty
            let priorExpired = hadPriorSamples && self._recentGlobalSamples.allSatisfy { $0.timestamp < cutoff }
            if priorExpired {
                // System slept or tracking paused past the 6m buffer: restart dynamic window cleanly.
                self.sessionStartDate = now
            } else if now < self.sessionStartDate {
                self.sessionStartDate = now
            }
            
            var newLiveRates: [String: (upload: Int64, download: Int64)] = [:]
            var globalUpload: Int64 = 0
            var globalDownload: Int64 = 0
            
            for (bundleID, delta) in deltas where !bundleID.isEmpty {
                newLiveRates[bundleID] = (upload: delta.liveUpload, download: delta.liveDownload)
                
                var appSamples = self._recentAppSamples[bundleID] ?? []
                appSamples.append(App_Network_TrafficSample(timestamp: now, upload: delta.upload, download: delta.download))
                appSamples.removeAll { $0.timestamp < cutoff }
                if appSamples.count > self.safetyMaxRecentSamples {
                    appSamples.removeFirst(appSamples.count - self.safetyMaxRecentSamples)
                }
                self._recentAppSamples[bundleID] = appSamples
                
                guard delta.upload > 0 || delta.download > 0 else { continue }
                
                globalUpload += delta.upload
                globalDownload += delta.download
                
                if var record = self._records[bundleID] {
                    record.totalUpload += delta.upload
                    record.totalDownload += delta.download
                    record.lastSeen = now
                    record.name = delta.name
                    if record.isDeleted {
                        record.isDeleted = false
                    }
                    if let iconData = delta.iconData {
                        record.iconData = iconData
                    }
                    self._records[bundleID] = record
                } else {
                    self._records[bundleID] = App_Network_Record(
                        bundleID: bundleID,
                        name: delta.name,
                        iconData: delta.iconData,
                        totalUpload: delta.upload,
                        totalDownload: delta.download,
                        lastSeen: now,
                        isDeleted: false,
                        firstSeen: now
                    )
                }
                self._dirtyRecords.insert(bundleID)
                
                // Hourly bucket
                if var bucket = self._hourlyBuckets[bundleID]?[hourTimestamp] {
                    bucket.upload += delta.upload
                    bucket.download += delta.download
                    bucket.name = delta.name
                    self._hourlyBuckets[bundleID]?[hourTimestamp] = bucket
                } else {
                    self._hourlyBuckets[bundleID, default: [:]][hourTimestamp] = App_Network_Bucket(
                        bundleID: bundleID, name: delta.name, upload: delta.upload, download: delta.download, timestamp: hourTimestamp
                    )
                }
                self._dirtyBuckets[bundleID, default: []].insert(hourTimestamp)
                
                // Minute bucket
                if var mBucket = self._minuteBuckets[bundleID]?[minuteTimestamp] {
                    mBucket.upload += delta.upload
                    mBucket.download += delta.download
                    mBucket.name = delta.name
                    self._minuteBuckets[bundleID]?[minuteTimestamp] = mBucket
                } else {
                    self._minuteBuckets[bundleID, default: [:]][minuteTimestamp] = App_Network_Bucket(
                        bundleID: bundleID, name: delta.name, upload: delta.upload, download: delta.download, timestamp: minuteTimestamp
                    )
                }
                self._dirtyMinuteBuckets[bundleID, default: []].insert(minuteTimestamp)
            }
            
            for bundleID in Array(self._recentAppSamples.keys) where deltas[bundleID] == nil {
                var appSamples = self._recentAppSamples[bundleID] ?? []
                appSamples.append(App_Network_TrafficSample(timestamp: now, upload: 0, download: 0))
                appSamples.removeAll { $0.timestamp < cutoff }
                if appSamples.count > self.safetyMaxRecentSamples {
                    appSamples.removeFirst(appSamples.count - self.safetyMaxRecentSamples)
                }
                if appSamples.allSatisfy({ $0.upload == 0 && $0.download == 0 }) {
                    self._recentAppSamples.removeValue(forKey: bundleID)
                } else {
                    self._recentAppSamples[bundleID] = appSamples
                }
            }
            
            self._liveRates = newLiveRates
            self._recentGlobalSamples.append(App_Network_TrafficSample(timestamp: now, upload: globalUpload, download: globalDownload))
            self._recentGlobalSamples.removeAll { $0.timestamp < cutoff }
            if self._recentGlobalSamples.count > self.safetyMaxRecentSamples {
                self._recentGlobalSamples.removeFirst(self._recentGlobalSamples.count - self.safetyMaxRecentSamples)
            }
            if globalUpload + globalDownload >= 2 * 1024 * 1024 {
                self.scheduleBurstFlushIfNeeded()
            }
        }
    }
    
    public func recordUsage(bundleID: String, name: String, upload: Int64, download: Int64, liveUpload: Int64 = 0, liveDownload: Int64 = 0, iconData: Data? = nil) {
        self.recordTick(deltas: [
            bundleID: (name: name, upload: upload, download: download, liveUpload: liveUpload, liveDownload: liveDownload, iconData: iconData)
        ])
    }
    
    public func updateLiveRates(_ activeRates: [String: (upload: Int64, download: Int64)]) {
        self.queue.async(flags: .barrier) {
            self._liveRates = activeRates
        }
    }
    
    // MARK: - Fast In-Memory Querying
    
    public func getAllRecords() -> [App_Network_Record] {
        self.queue.sync { Array(self._records.values) }
    }
    
    public func getRecentGlobalSamples() -> [App_Network_TrafficSample] {
        self.queue.sync { self._recentGlobalSamples }
    }
    
    /// Dynamic 1m -> 2m -> 3m -> 4m -> 5m window based on computer uptime / session tracking span.
    public func dynamicRecentWindowInfo(maxMinutes: Int = 5, at now: Date = Date()) -> App_Network_DynamicWindow {
        let cap = max(1, min(5, maxMinutes))
        let elapsed: TimeInterval = self.queue.sync {
            self.dynamicElapsedLocked(at: now)
        }
        let rawMinutes = Int(ceil(max(1.0, elapsed) / 60.0))
        let minutes = max(1, min(cap, rawMinutes))
        return Self.makeDynamicWindow(minutes: minutes)
    }
    
    private func dynamicElapsedLocked(at now: Date) -> TimeInterval {
        var origins: [Date] = [self.sessionStartDate]
        if let firstSample = self._recentGlobalSamples.first?.timestamp,
           firstSample >= now.addingTimeInterval(-self.recentSampleRetention) {
            origins.append(firstSample)
        }
        let effectiveStart = origins.min() ?? self.sessionStartDate
        return max(0, min(300, now.timeIntervalSince(effectiveStart)))
    }
    
    private static func makeDynamicWindow(minutes: Int) -> App_Network_DynamicWindow {
        let m = max(1, min(5, minutes))
        let slotCount: Int
        switch m {
        case 1: slotCount = 30
        case 2: slotCount = 40
        case 3: slotCount = 45
        case 4: slotCount = 48
        default: slotCount = 58
        }
        let label = (m == 1) ? localizedString("1 minute ago") : localizedString("\(m) minutes ago")
        return App_Network_DynamicWindow(
            minutes: m,
            windowSeconds: TimeInterval(m * 60),
            needleSlotCount: slotCount,
            leftAxisLabel: label
        )
    }
    
    /// Proportionally allocate a 1-minute bucket across overlapping slots by exact time overlap (`overlap / 60.0`), never over-inflating clipped boundary slots.
    private func distributeMinuteBucket(
        minTS: Date,
        upload: Int64,
        download: Int64,
        windowStart: Date,
        step: TimeInterval,
        slotCount: Int,
        intoUp bucketUp: inout [Int64],
        intoDown bucketDown: inout [Int64]
    ) {
        let minEnd = minTS.addingTimeInterval(60)
        for idx in 0..<slotCount {
            let sStart = windowStart.addingTimeInterval(Double(idx) * step)
            let sEnd = sStart.addingTimeInterval(step)
            let overlap = min(sEnd, minEnd).timeIntervalSince(max(sStart, minTS))
            guard overlap > 0 else { continue }
            let weight = min(1.0, overlap / 60.0)
            bucketUp[idx] += Int64((Double(upload) * weight).rounded())
            bucketDown[idx] += Int64((Double(download) * weight).rounded())
        }
    }
    
    /// Aggregate live recent global samples into rolling needle slots (1..5 minutes dynamically -> "1..5 minutes ago ... now").
    public func getRecentGlobalNeedleSlots(count: Int = 58, windowSeconds: TimeInterval = 300, now: Date = Date()) -> [App_Network_TrafficSample] {
        let slotsCount = max(1, count)
        let start = now.addingTimeInterval(-windowSeconds)
        let step = windowSeconds / Double(slotsCount)
        var bucketUp = [Int64](repeating: 0, count: slotsCount)
        var bucketDown = [Int64](repeating: 0, count: slotsCount)
        var bucketTS = Array(repeating: Date.distantPast, count: slotsCount)
        
        self.queue.sync {
            for s in self._recentGlobalSamples {
                let offset = s.timestamp.timeIntervalSince(start)
                guard offset >= 0 && offset <= windowSeconds else { continue }
                let idx = min(slotsCount - 1, max(0, Int(offset / step)))
                bucketUp[idx] += s.upload
                bucketDown[idx] += s.download
                if s.timestamp > bucketTS[idx] {
                    bucketTS[idx] = s.timestamp
                }
            }
        }
        
        return (0..<slotsCount).map { idx in
            let ts = (bucketTS[idx] != .distantPast) ? bucketTS[idx] : start.addingTimeInterval((Double(idx) + 0.5) * step)
            return App_Network_TrafficSample(timestamp: ts, upload: bucketUp[idx], download: bucketDown[idx])
        }
    }
    
    /// Query per-app usage for a specific `[startDate, endDate)` range (powers interactive graph bar click & drag!).
    public func getUsage(
        from startDate: Date,
        to endDate: Date,
        includeDeleted: Bool = true,
        granularity: NetworkBucketGranularity = .auto
    ) -> [App_Network_Aggregate] {
        let span = endDate.timeIntervalSince(startDate)
        let now = Date()
        let isCurrent = (startDate <= now && (endDate >= now || now.timeIntervalSince(endDate) < 3))
        
        return self.queue.sync {
            var results: [App_Network_Aggregate] = []
            
            let useRecentSamples: Bool
            let useMinuteBuckets: Bool
            switch granularity {
            case .samples:
                useRecentSamples = true
                useMinuteBuckets = false
            case .minutes:
                useRecentSamples = false
                useMinuteBuckets = true
            case .hours:
                useRecentSamples = false
                useMinuteBuckets = false
            case .auto:
                let recent = span <= 360 && isCurrent
                let minute = !recent && span <= self.minuteRetention - 60 && startDate >= now.addingTimeInterval(-self.minuteRetention + 60)
                useRecentSamples = recent
                useMinuteBuckets = minute
            }
            
            let firstSessionSample = self._recentGlobalSamples.first?.timestamp
            let sessionStartMin = firstSessionSample.map { self.minuteBoundary($0) }
            
            for (bundleID, record) in self._records {
                if !includeDeleted && record.isDeleted { continue }
                
                var rangeUp: Int64 = 0
                var rangeDown: Int64 = 0
                
                if useRecentSamples {
                    if let samples = self._recentAppSamples[bundleID] {
                        for s in samples where s.timestamp >= startDate && s.timestamp <= endDate {
                            rangeUp += s.upload
                            rangeDown += s.download
                        }
                    }
                    // If window extends before current launch session, bridge pre-launch minutes safely
                    if let sessionStartMin,
                       let mins = self._minuteBuckets[bundleID],
                       startDate < sessionStartMin {
                        let minStart = self.minuteBoundary(startDate)
                        for (ts, b) in mins where ts >= minStart && ts < sessionStartMin && ts <= endDate {
                            rangeUp += b.upload
                            rangeDown += b.download
                        }
                    }
                } else if useMinuteBuckets {
                    if let mins = self._minuteBuckets[bundleID], !mins.isEmpty {
                        let minStart = self.minuteBoundary(startDate)
                        for (ts, b) in mins where ts >= minStart && ts < endDate {
                            rangeUp += b.upload
                            rangeDown += b.download
                        }
                    }
                    if rangeUp == 0 && rangeDown == 0,
                       let hours = self._hourlyBuckets[bundleID],
                       abs(startDate.timeIntervalSince(self.hourBoundary(startDate))) < 2,
                       span >= 3599 {
                        let hrStart = self.hourBoundary(startDate)
                        for (ts, b) in hours where ts >= hrStart && ts < endDate {
                            rangeUp += b.upload
                            rangeDown += b.download
                        }
                    }
                } else if let hours = self._hourlyBuckets[bundleID] {
                    let hrStart = self.hourBoundary(startDate)
                    for (ts, b) in hours where ts >= hrStart && ts < endDate {
                        rangeUp += b.upload
                        rangeDown += b.download
                    }
                }
                
                guard rangeUp > 0 || rangeDown > 0 || (isCurrent && self._liveRates[bundleID] != nil) else { continue }
                
                let live: (upload: Int64, download: Int64) = isCurrent ? (self._liveRates[bundleID] ?? (0, 0)) : (0, 0)
                let samples = isCurrent ? (self._recentAppSamples[bundleID] ?? []) : []
                
                results.append(App_Network_Aggregate(
                    record: record,
                    rangeUpload: rangeUp,
                    rangeDownload: rangeDown,
                    liveUpload: live.upload,
                    liveDownload: live.download,
                    recentSamples: samples
                ))
            }
            
            results.sort {
                if $0.rangeTotal != $1.rangeTotal {
                    return $0.rangeTotal > $1.rangeTotal
                }
                if $0.liveTotal != $1.liveTotal {
                    return $0.liveTotal > $1.liveTotal
                }
                return $0.record.lastSeen > $1.record.lastSeen
            }
            return results
        }
    }
    
    public func getUsage(range: NetworkTimeRange, offset: Int = 0, includeDeleted: Bool = true) -> [App_Network_Aggregate] {
        let cal = Calendar.current
        let now = Date()
        let window = range.dateWindow(offset: offset)
        
        switch range {
        case .last1min, .last5min:
            let useSamples = (offset == 0) || (window.start >= now.addingTimeInterval(-360))
            if useSamples {
                return self.getUsage(from: window.start, to: window.end, includeDeleted: includeDeleted, granularity: .samples)
            }
            let endMin = self.minuteBoundary(window.end).addingTimeInterval(60)
            let minsBack = (range == .last1min) ? -1 : -5
            let startMin = cal.date(byAdding: .minute, value: minsBack, to: endMin) ?? window.start
            return self.getUsage(from: startMin, to: endMin, includeDeleted: includeDeleted, granularity: .minutes)
        case .last1h:
            let endMin = self.minuteBoundary(window.end).addingTimeInterval(60)
            let startMin = cal.date(byAdding: .minute, value: -60, to: endMin) ?? window.start
            return self.getUsage(from: startMin, to: endMin, includeDeleted: includeDeleted, granularity: .minutes)
        case .last24h:
            let endMin = self.minuteBoundary(window.end).addingTimeInterval(60)
            let startMin = cal.date(byAdding: .hour, value: -24, to: endMin) ?? window.start
            if startMin >= now.addingTimeInterval(-self.minuteRetention + 60) {
                return self.getUsage(from: startMin, to: endMin, includeDeleted: includeDeleted, granularity: .minutes)
            }
            let endHour = self.hourBoundary(window.end).addingTimeInterval(3600)
            let startHour = cal.date(byAdding: .hour, value: -24, to: endHour) ?? window.start
            return self.getUsage(from: startHour, to: endHour, includeDeleted: includeDeleted, granularity: .hours)
        case .last1d:
            let endBound = (offset == 0) ? self.minuteBoundary(now).addingTimeInterval(60) : window.end
            if window.start >= now.addingTimeInterval(-self.minuteRetention + 60) {
                return self.getUsage(from: window.start, to: endBound, includeDeleted: includeDeleted, granularity: .minutes)
            }
            let end = (offset == 0) ? window.end.addingTimeInterval(1) : window.end
            return self.getUsage(from: window.start, to: end, includeDeleted: includeDeleted, granularity: .hours)
        default:
            let end = (offset == 0) ? window.end.addingTimeInterval(1) : window.end
            return self.getUsage(from: window.start, to: end, includeDeleted: includeDeleted, granularity: .hours)
        }
    }
    
    /// Resolves the synced active timeframe used by Summary/Popup or Network Monitor/Settings.
    public static func syncedRange(preferAppRange: Bool) -> NetworkTimeRange {
        let summaryDefault = NetworkTimeRange.last24h.rawValue
        let summaryRaw = Store.shared.string(key: "Network_popupSummaryRange", defaultValue: summaryDefault)
        let key = preferAppRange ? "Network_appTimeRange" : "Network_popupSummaryRange"
        let raw = Store.shared.string(key: key, defaultValue: summaryRaw)
        return NetworkTimeRange(rawValue: raw) ?? NetworkTimeRange(rawValue: summaryRaw) ?? .last24h
    }
    
    /// Sums persisted upload and download bytes across all apps in `range`.
    public func getTotalUsage(for range: NetworkTimeRange, includeDeleted: Bool = true) -> (upload: Int64, download: Int64) {
        let items = self.getUsage(range: range, offset: 0, includeDeleted: includeDeleted)
        return items.reduce(into: (upload: Int64(0), download: Int64(0))) { total, item in
            total.upload += item.rangeUpload
            total.download += item.rangeDownload
        }
    }
    
    /// Returns the unified upload/download totals for Details, Popup footer, and Network Monitor cards.
    public func syncedTotalUsage(preferAppRange: Bool) -> (upload: Int64, download: Int64) {
        let range = Self.syncedRange(preferAppRange: preferAppRange)
        let includeDeleted = Store.shared.bool(key: "Network_showDeletedApps", defaultValue: true)
        return self.getTotalUsage(for: range, includeDeleted: includeDeleted)
    }
    
    /// Clears all persisted and in-memory per-app usage records and time buckets.
    public func resetAllUsage() {
        Store.shared.set(key: "Network_usageResetAt", value: String(Date().timeIntervalSince1970))
        self.queue.sync(flags: .barrier) {
            self.sessionStartDate = Date()
            self._records.removeAll()
            self._hourlyBuckets.removeAll()
            self._minuteBuckets.removeAll()
            self._liveRates.removeAll()
            self._recentAppSamples.removeAll()
            self._recentGlobalSamples.removeAll()
            self._dirtyRecords.removeAll()
            self._dirtyBuckets.removeAll()
            self._dirtyMinuteBuckets.removeAll()
        }
        self.dbQueue.async {
            for prefix in [self.cumulativePrefix, self.hourlyPrefix, self.minutePrefix] {
                if let keys = self.lldb?.keys(prefix) as? [String], !keys.isEmpty {
                    _ = self.lldb?.deleteMany(keys)
                }
            }
            DispatchQueue.main.async {
                NotificationCenter.default.post(name: .appUsageUpdated, object: nil)
            }
        }
    }
    
    /// Build interactive timeline slots for bidirectional inspector graph.
    public func getTimelineSlots(bundleID: String?, range: NetworkTimeRange, offset: Int = 0, includeDeleted: Bool = true, at now: Date = Date()) -> [App_Network_TimelineSlot] {
        let cal = Calendar.current
        let window = range.dateWindow(offset: offset, at: now)
        
        if range == .last1min || range == .last5min {
            let dyn = (range == .last5min && offset == 0) ? self.dynamicRecentWindowInfo(maxMinutes: 5, at: now) : nil
            let duration: TimeInterval = (range == .last1min) ? 60 : (dyn?.windowSeconds ?? 300)
            let useSamples = (offset == 0) || (window.start >= now.addingTimeInterval(-360))
            if useSamples {
                let slotCount = 30
                let step = duration / Double(slotCount)
                let start = (offset == 0) ? now.addingTimeInterval(-duration) : window.start
                let end = window.end
                let formatter = DateFormatter()
                formatter.dateFormat = "HH:mm:ss"
                
                var bucketUp = [Int64](repeating: 0, count: slotCount)
                var bucketDown = [Int64](repeating: 0, count: slotCount)
                
                self.queue.sync {
                    let samples: [App_Network_TrafficSample]
                    if let bid = bundleID {
                        samples = self._recentAppSamples[bid] ?? []
                    } else {
                        samples = self._recentGlobalSamples
                    }
                    for s in samples {
                        let dt = s.timestamp.timeIntervalSince(start)
                        guard dt >= 0, s.timestamp <= end else { continue }
                        let idx = min(slotCount - 1, max(0, Int(dt / step)))
                        bucketUp[idx] += s.upload
                        bucketDown[idx] += s.download
                    }
                    
                    // Bridge pre-restart minute buckets strictly older than session's first sample
                    if let firstTS = self._recentGlobalSamples.first?.timestamp, start < self.minuteBoundary(firstTS) {
                        let sessionMin = self.minuteBoundary(firstTS)
                        let minStart = self.minuteBoundary(start)
                        if let bid = bundleID {
                            for (ts, b) in self._minuteBuckets[bid] ?? [:] where ts >= minStart && ts < sessionMin && ts <= end {
                                self.distributeMinuteBucket(minTS: ts, upload: b.upload, download: b.download, windowStart: start, step: step, slotCount: slotCount, intoUp: &bucketUp, intoDown: &bucketDown)
                            }
                        } else {
                            for (bid, mins) in self._minuteBuckets {
                                if !includeDeleted && (self._records[bid]?.isDeleted == true) { continue }
                                for (ts, b) in mins where ts >= minStart && ts < sessionMin && ts <= end {
                                    self.distributeMinuteBucket(minTS: ts, upload: b.upload, download: b.download, windowStart: start, step: step, slotCount: slotCount, intoUp: &bucketUp, intoDown: &bucketDown)
                                }
                            }
                        }
                    }
                }
                
                let leftLabel = (range == .last1min) ? localizedString("1 minute ago") : (dyn?.leftAxisLabel ?? localizedString("5 minutes ago"))
                return (0..<slotCount).map { idx in
                    let sStart = start.addingTimeInterval(Double(idx) * step)
                    let sEnd = sStart.addingTimeInterval(step)
                    let timeText = (idx == slotCount - 1 && offset == 0) ? localizedString("now") : formatter.string(from: sStart)
                    let short: String
                    if idx == 0 {
                        short = formatter.string(from: sStart)
                    } else if idx == slotCount - 1 {
                        short = timeText
                    } else if range == .last5min && idx % 6 == 0 {
                        short = formatter.string(from: sStart)
                    } else {
                        short = ""
                    }
                    return App_Network_TimelineSlot(
                        startDate: sStart,
                        endDate: sEnd,
                        label: (idx == 0 && offset == 0) ? leftLabel : timeText,
                        shortAxisLabel: short,
                        upload: bucketUp[idx],
                        download: bucketDown[idx]
                    )
                }
            }
            
            // Fallback shifted window in 1-minute buckets
            let minsCount = (range == .last1min) ? 1 : 5
            let endMin = self.minuteBoundary(window.end).addingTimeInterval(60)
            let startMin = cal.date(byAdding: .minute, value: -minsCount, to: endMin) ?? window.start
            let map = self.collectMinuteMap(bundleID: bundleID, from: startMin, to: endMin, includeDeleted: includeDeleted)
            let formatter = DateFormatter()
            formatter.dateFormat = "HH:mm"
            return (0..<minsCount).compactMap { m in
                guard let sStart = cal.date(byAdding: .minute, value: m, to: startMin),
                      let sEnd = cal.date(byAdding: .minute, value: 1, to: sStart) else { return nil }
                let val = map[sStart] ?? (0, 0)
                let lbl = formatter.string(from: sStart)
                return App_Network_TimelineSlot(startDate: sStart, endDate: sEnd, label: lbl, shortAxisLabel: lbl, upload: val.up, download: val.down)
            }
        }
        
        if range == .last1h {
            let endMin = self.minuteBoundary(window.end).addingTimeInterval(60)
            let startMin = cal.date(byAdding: .minute, value: -60, to: endMin) ?? window.start
            let bucketsByMin = self.collectMinuteMap(bundleID: bundleID, from: startMin, to: endMin, includeDeleted: includeDeleted)
            
            let formatter = DateFormatter()
            formatter.dateFormat = "HH:mm"
            var slots: [App_Network_TimelineSlot] = []
            for m in 0..<60 {
                guard let sStart = cal.date(byAdding: .minute, value: m, to: startMin),
                      let sEnd = cal.date(byAdding: .minute, value: 1, to: sStart) else { continue }
                let val = bucketsByMin[sStart] ?? (0, 0)
                let short = (m % 15 == 0 || m == 59) ? formatter.string(from: sStart) : ""
                slots.append(App_Network_TimelineSlot(startDate: sStart, endDate: sEnd, label: formatter.string(from: sStart), shortAxisLabel: short, upload: val.up, download: val.down))
            }
            return slots
        }
        
        if range == .last24h {
            let endMin = self.minuteBoundary(window.end).addingTimeInterval(60)
            let startMin = cal.date(byAdding: .hour, value: -24, to: endMin) ?? window.start
            if startMin >= now.addingTimeInterval(-self.minuteRetention + 60) {
                let bucketsByMin = self.collectMinuteMap(bundleID: bundleID, from: startMin, to: endMin, includeDeleted: includeDeleted)
                let formatter = DateFormatter()
                formatter.dateFormat = "HH:mm"
                var slots: [App_Network_TimelineSlot] = []
                for h in 0..<24 {
                    guard let slotStart = cal.date(byAdding: .hour, value: h, to: startMin),
                          let slotEnd = cal.date(byAdding: .hour, value: 1, to: slotStart) else { continue }
                    var up: Int64 = 0
                    var down: Int64 = 0
                    for (ts, v) in bucketsByMin where ts >= slotStart && ts < slotEnd {
                        up += v.up
                        down += v.down
                    }
                    let short = (h % 6 == 0 || h == 23) ? formatter.string(from: slotStart) : ""
                    slots.append(App_Network_TimelineSlot(startDate: slotStart, endDate: slotEnd, label: formatter.string(from: slotStart), shortAxisLabel: short, upload: up, download: down))
                }
                return slots
            }
        }
        
        if range == .last1d {
            let dayStart = cal.startOfDay(for: window.start)
            let endBound = (offset == 0) ? self.minuteBoundary(now).addingTimeInterval(60) : window.end
            let useMinutes = dayStart >= now.addingTimeInterval(-self.minuteRetention + 60)
            let formatter = DateFormatter()
            formatter.dateFormat = "HH:00"
            if useMinutes {
                let bucketsByMin = self.collectMinuteMap(bundleID: bundleID, from: dayStart, to: endBound, includeDeleted: includeDeleted)
                var slots: [App_Network_TimelineSlot] = []
                for h in 0..<24 {
                    guard let slotStart = cal.date(byAdding: .hour, value: h, to: dayStart),
                          let slotEnd = cal.date(byAdding: .hour, value: 1, to: slotStart) else { continue }
                    var up: Int64 = 0
                    var down: Int64 = 0
                    for (ts, v) in bucketsByMin where ts >= slotStart && ts < slotEnd {
                        up += v.up
                        down += v.down
                    }
                    let short = (h % 6 == 0 || h == 23) ? formatter.string(from: slotStart) : ""
                    slots.append(App_Network_TimelineSlot(startDate: slotStart, endDate: slotEnd, label: formatter.string(from: slotStart), shortAxisLabel: short, upload: up, download: down))
                }
                return slots
            }
        }
        
        // Hourly/daily buckets
        let startDay = cal.startOfDay(for: window.start)
        let queryStart = (range == .last24h) ? (cal.date(byAdding: .hour, value: -24, to: self.hourBoundary(window.end).addingTimeInterval(3600)) ?? startDay) : startDay
        let bucketsByHour: [Date: (up: Int64, down: Int64)] = self.queue.sync {
            var map: [Date: (up: Int64, down: Int64)] = [:]
            if let targetID = bundleID {
                for (ts, b) in self._hourlyBuckets[targetID] ?? [:] where ts >= queryStart && ts <= window.end {
                    var cur = map[ts, default: (0, 0)]
                    cur.up += b.upload
                    cur.down += b.download
                    map[ts] = cur
                }
            } else {
                for (bid, buckets) in self._hourlyBuckets {
                    if !includeDeleted && (self._records[bid]?.isDeleted == true) { continue }
                    for (ts, b) in buckets where ts >= queryStart && ts <= window.end {
                        var cur = map[ts, default: (0, 0)]
                        cur.up += b.upload
                        cur.down += b.download
                        map[ts] = cur
                    }
                }
            }
            return map
        }
        
        let formatter = DateFormatter()
        var slots: [App_Network_TimelineSlot] = []
        
        switch range {
        case .last24h, .last1d:
            formatter.dateFormat = "HH:00"
            for h in 0..<24 {
                guard let slotStart = cal.date(byAdding: .hour, value: h, to: queryStart),
                      let slotEnd = cal.date(byAdding: .hour, value: 1, to: slotStart) else { continue }
                var up: Int64 = 0
                var down: Int64 = 0
                for (ts, v) in bucketsByHour where ts >= slotStart && ts < slotEnd {
                    up += v.up
                    down += v.down
                }
                let short = (h % 6 == 0 || h == 23) ? formatter.string(from: slotStart) : ""
                slots.append(App_Network_TimelineSlot(startDate: slotStart, endDate: slotEnd, label: formatter.string(from: slotStart), shortAxisLabel: short, upload: up, download: down))
            }
        case .last7d:
            formatter.dateFormat = "EEE, MMM d"
            let shortFmt = DateFormatter()
            shortFmt.dateFormat = "EEE"
            for d in 0..<7 {
                guard let slotStart = cal.date(byAdding: .day, value: d, to: startDay),
                      let slotEnd = cal.date(byAdding: .day, value: 1, to: slotStart) else { continue }
                var up: Int64 = 0
                var down: Int64 = 0
                for (ts, v) in bucketsByHour where ts >= slotStart && ts < slotEnd {
                    up += v.up
                    down += v.down
                }
                slots.append(App_Network_TimelineSlot(startDate: slotStart, endDate: slotEnd, label: formatter.string(from: slotStart), shortAxisLabel: shortFmt.string(from: slotStart), upload: up, download: down))
            }
        case .last1m:
            formatter.dateFormat = "MMM d"
            var cursor = startDay
            while cursor <= window.end && slots.count < 32 {
                guard let nextDay = cal.date(byAdding: .day, value: 1, to: cursor) else { break }
                var up: Int64 = 0
                var down: Int64 = 0
                for (ts, v) in bucketsByHour where ts >= cursor && ts < nextDay {
                    up += v.up
                    down += v.down
                }
                let lbl = formatter.string(from: cursor)
                let short = (slots.count % 7 == 0) ? lbl : ""
                slots.append(App_Network_TimelineSlot(startDate: cursor, endDate: nextDay, label: lbl, shortAxisLabel: short, upload: up, download: down))
                cursor = nextDay
            }
        case .last3m, .last6m, .last1y:
            formatter.dateFormat = "MMM d"
            let totalDays = max(1, cal.dateComponents([.day], from: startDay, to: window.end).day ?? 30)
            let daysPerSlot = max(1, Int(ceil(Double(totalDays) / 30.0)))
            var cursor = startDay
            while cursor <= window.end && slots.count < 32 {
                guard let nextSlot = cal.date(byAdding: .day, value: daysPerSlot, to: cursor) else { break }
                var up: Int64 = 0
                var down: Int64 = 0
                for (ts, v) in bucketsByHour where ts >= cursor && ts < nextSlot {
                    up += v.up
                    down += v.down
                }
                let lbl = formatter.string(from: cursor)
                let short = (slots.count % 6 == 0) ? lbl : ""
                slots.append(App_Network_TimelineSlot(startDate: cursor, endDate: nextSlot, label: lbl, shortAxisLabel: short, upload: up, download: down))
                cursor = nextSlot
            }
        default:
            break
        }
        
        return slots
    }
    
    // MARK: - Deleted App Management
    
    public func markDeleted(_ bundleID: String) {
        self.queue.sync(flags: .barrier) {
            self._records[bundleID]?.isDeleted = true
            self._dirtyRecords.insert(bundleID)
        }
    }
    
    public func detectDeletedApps() {
        let records = self.getAllRecords()
        var changed = false
        
        for record in records {
            let bundleID = record.bundleID
            guard !bundleID.hasPrefix("pid."), bundleID != "apple.system.macos" else { continue }
            
            let exists = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) != nil
            if !record.isDeleted && !exists {
                self.markDeleted(bundleID)
                changed = true
            } else if record.isDeleted && exists {
                self.queue.sync(flags: .barrier) {
                    self._records[bundleID]?.isDeleted = false
                    self._dirtyRecords.insert(bundleID)
                }
                changed = true
            }
        }
        
        if changed {
            DispatchQueue.main.async {
                NotificationCenter.default.post(name: .appUsageUpdated, object: nil)
            }
        }
    }
    
    // MARK: - Persistence
    
    public func flush() {
        self.dbQueue.sync {
            self.persistDirtyToDisk()
        }
    }
    
    private func persistDirtyToDisk() {
        var recordsToSave: [App_Network_Record] = []
        var hoursToSave: [App_Network_Bucket] = []
        var minsToSave: [App_Network_Bucket] = []
        
        self.queue.sync(flags: .barrier) {
            for bid in self._dirtyRecords {
                if let rec = self._records[bid] { recordsToSave.append(rec) }
            }
            self._dirtyRecords.removeAll()
            
            for (bid, dates) in self._dirtyBuckets {
                for ts in dates {
                    if let bucket = self._hourlyBuckets[bid]?[ts] { hoursToSave.append(bucket) }
                }
            }
            self._dirtyBuckets.removeAll()
            
            for (bid, dates) in self._dirtyMinuteBuckets {
                for ts in dates {
                    if let bucket = self._minuteBuckets[bid]?[ts] { minsToSave.append(bucket) }
                }
            }
            self._dirtyMinuteBuckets.removeAll()
        }
        
        guard !recordsToSave.isEmpty || !hoursToSave.isEmpty || !minsToSave.isEmpty else { return }
        
        var batch: [String: String] = [:]
        for rec in recordsToSave {
            let key = "\(self.cumulativePrefix)\(self.encodeBundleID(rec.bundleID))"
            if let data = try? JSONEncoder().encode(rec), let str = String(data: data, encoding: .utf8) {
                batch[key] = str
            }
        }
        for bucket in hoursToSave {
            let key = "\(self.hourlyPrefix)\(self.encodeBundleID(bucket.bundleID))@\(self.timestampKey(bucket.timestamp))"
            if let data = try? JSONEncoder().encode(bucket), let str = String(data: data, encoding: .utf8) {
                batch[key] = str
            }
        }
        for bucket in minsToSave {
            let key = "\(self.minutePrefix)\(self.encodeBundleID(bucket.bundleID))@\(self.timestampKey(bucket.timestamp))"
            if let data = try? JSONEncoder().encode(bucket), let str = String(data: data, encoding: .utf8) {
                batch[key] = str
            }
        }
        
        if !batch.isEmpty {
            _ = self.lldb?.insertMany(batch)
        }
    }
    
    private func scheduleBurstFlushIfNeeded() {
        self.dbQueue.async {
            let now = Date()
            guard now.timeIntervalSince(self.lastBurstFlush) >= 2.0 else { return }
            self.lastBurstFlush = now
            self.persistDirtyToDisk()
        }
    }
    
    // MARK: - Timers & Midnight Reset
    
    private func startFlushTimer() {
        let timer = DispatchSource.makeTimerSource(queue: self.dbQueue)
        timer.schedule(deadline: .now() + 5, repeating: 5, leeway: .seconds(2))
        timer.setEventHandler { [weak self] in
            self?.lastBurstFlush = Date()
            self?.persistDirtyToDisk()
        }
        timer.resume()
        self.flushTimer = timer
    }
    
    private func startMidnightTimer() {
        let timer = DispatchSource.makeTimerSource(queue: self.dbQueue)
        timer.schedule(deadline: .now() + 30, repeating: 30, leeway: .seconds(5))
        timer.setEventHandler { [weak self] in
            self?.checkMidnightReset()
        }
        timer.resume()
        self.midnightTimer = timer
    }
    
    private func scheduleExactMidnightBackupTimer() {
        self.exactMidnightTimer?.cancel()
        self.exactMidnightTimer = nil
        
        let now = Date()
        guard let nextMidnight = Calendar.current.nextDate(
            after: now,
            matching: DateComponents(hour: 0, minute: 0, second: 1),
            matchingPolicy: .nextTime
        ) else { return }
        
        let delay = max(1.0, nextMidnight.timeIntervalSince(now))
        let timer = DispatchSource.makeTimerSource(queue: self.dbQueue)
        timer.schedule(deadline: .now() + delay, leeway: .seconds(1))
        timer.setEventHandler { [weak self] in
            self?.checkMidnightReset()
            self?.scheduleExactMidnightBackupTimer()
        }
        timer.resume()
        self.exactMidnightTimer = timer
    }
    
    private func observeSystemWake() {
        self.wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: nil
        ) { [weak self] _ in
            self?.dbQueue.async {
                self?.checkMidnightReset()
                self?.scheduleExactMidnightBackupTimer()
            }
        }
        self.dayChangeObserver = NotificationCenter.default.addObserver(
            forName: .NSCalendarDayChanged,
            object: nil,
            queue: nil
        ) { [weak self] _ in
            self?.dbQueue.async {
                self?.checkMidnightReset()
                self?.scheduleExactMidnightBackupTimer()
            }
        }
        self.timeZoneObserver = NotificationCenter.default.addObserver(
            forName: .NSSystemTimeZoneDidChange,
            object: nil,
            queue: nil
        ) { [weak self] _ in
            self?.dbQueue.async {
                self?.checkMidnightReset()
                self?.scheduleExactMidnightBackupTimer()
            }
        }
    }
    
    public func checkMidnightReset(at now: Date = Date()) {
        let todayMidnight = Calendar.current.startOfDay(for: now)
        
        if let lastDay = self.lastMidnightDay, lastDay != todayMidnight {
            let movedForward = lastDay < todayMidnight
            self.lastMidnightDay = todayMidnight
            if movedForward {
                self.persistDirtyToDisk()
                self.pruneOldDataInternal()
                self.detectDeletedApps()
                _ = self.writeDailyBackupInternal(force: true, at: now)
            }
            
            DispatchQueue.main.async {
                NotificationCenter.default.post(name: .appUsageMidnightReset, object: nil)
            }
        } else if self.lastMidnightDay == nil {
            self.lastMidnightDay = todayMidnight
            _ = self.writeDailyBackupInternal(force: false, at: now)
        } else {
            // Ensure same-day backup exists even if system was asleep at 00:00 or permission was granted later
            _ = self.writeDailyBackupInternal(force: false, at: now)
        }
    }
    
    // MARK: - Daily 00:00 Downloads Dot-Folder Backup & Auto-Recovery
    
    public var resolvedBackupFileURL: URL? {
        if let customBackupPath = self.customBackupPath {
            return URL(fileURLWithPath: customBackupPath)
        }
        if self.customDBPath != nil {
            return nil
        }
        guard let downloads = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first else {
            return nil
        }
        return downloads
            .appendingPathComponent(".stats-backup", isDirectory: true)
            .appendingPathComponent("usage-backup.json")
    }
    
    private static func usageResetTimestamp() -> TimeInterval {
        Double(Store.shared.string(key: "Network_usageResetAt", defaultValue: "0")) ?? 0
    }
    
    private static func backupDayString(for date: Date) -> String {
        let comps = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", comps.year ?? 0, comps.month ?? 0, comps.day ?? 0)
    }
    
    private func readBackupSnapshot(from urlOverride: URL? = nil) -> App_Network_BackupSnapshot? {
        guard let url = urlOverride ?? self.resolvedBackupFileURL,
              FileManager.default.fileExists(atPath: url.path),
              let data = try? Data(contentsOf: url),
              let snapshot = try? JSONDecoder().decode(App_Network_BackupSnapshot.self, from: data) else {
            return nil
        }
        return snapshot
    }
    
    private func applyBackupSnapshot(
        _ snapshot: App_Network_BackupSnapshot,
        cutoff: Date,
        minCutoff: Date,
        records: inout [String: App_Network_Record],
        hourly: inout [String: [Date: App_Network_Bucket]],
        minute: inout [String: [Date: App_Network_Bucket]]
    ) {
        for rec in snapshot.records where !rec.bundleID.isEmpty {
            records[rec.bundleID] = rec
        }
        for bucket in snapshot.hourlyBuckets where !bucket.bundleID.isEmpty && bucket.timestamp >= cutoff {
            let hTs = self.hourBoundary(bucket.timestamp)
            if var existing = hourly[bucket.bundleID]?[hTs] {
                existing.upload += bucket.upload
                existing.download += bucket.download
                hourly[bucket.bundleID]?[hTs] = existing
            } else {
                var normalized = bucket
                normalized.timestamp = hTs
                hourly[bucket.bundleID, default: [:]][hTs] = normalized
            }
        }
        for bucket in snapshot.minuteBuckets where !bucket.bundleID.isEmpty && bucket.timestamp >= minCutoff {
            let mTs = self.minuteBoundary(bucket.timestamp)
            if var existing = minute[bucket.bundleID]?[mTs] {
                existing.upload += bucket.upload
                existing.download += bucket.download
                minute[bucket.bundleID]?[mTs] = existing
            } else {
                var normalized = bucket
                normalized.timestamp = mTs
                minute[bucket.bundleID, default: [:]][mTs] = normalized
            }
        }
    }
    
    /// Checks whether today's 00:00 backup already exists in ~/Downloads/.stats-backup/usage-backup.json; if not (or when forced at 00:00), writes an immediate single-file backup.
    @discardableResult
    public func performDailyBackupIfNeeded(force: Bool = false, at now: Date = Date()) -> Bool {
        self.dbQueue.sync {
            self.writeDailyBackupInternal(force: force, at: now)
        }
    }
    
    public var isStoreEmpty: Bool {
        self.queue.sync {
            self._records.isEmpty && self._hourlyBuckets.isEmpty && self._minuteBuckets.isEmpty
        }
    }
    
    /// True when the local database is empty after an uninstall/wipe, a recoverable backup exists, and no newer intentional Reset occurred.
    public func needsCompulsorySetupRestore() -> Bool {
        guard self.isStoreEmpty, let summary = self.availableBackupSummary() else {
            return false
        }
        let resetTS = Self.usageResetTimestamp()
        return (resetTS <= 0) || (summary.backedUpAt.timeIntervalSince1970 > resetTS)
    }
    
    /// Returns summary metadata if a non-empty backup exists in ~/Downloads/.stats-backup/usage-backup.json.
    public func availableBackupSummary() -> App_Network_BackupSummary? {
        self.dbQueue.sync {
            guard let url = self.resolvedBackupFileURL,
                  let snapshot = self.readBackupSnapshot(from: url) else {
                return nil
            }
            guard !snapshot.records.isEmpty || !snapshot.hourlyBuckets.isEmpty || !snapshot.minuteBuckets.isEmpty else {
                return nil
            }
            let totalUp = snapshot.records.reduce(Int64(0)) { $0 + $1.totalUpload }
            let totalDown = snapshot.records.reduce(Int64(0)) { $0 + $1.totalDownload }
            return App_Network_BackupSummary(
                backupDay: snapshot.backupDay,
                backedUpAt: snapshot.backedUpAt,
                appCount: snapshot.records.count,
                totalUpload: totalUp,
                totalDownload: totalDown,
                fileURL: url
            )
        }
    }
    
    @discardableResult
    public func restoreFromBackup() -> Bool {
        self.dbQueue.sync {
            guard let snapshot = self.readBackupSnapshot() else { return false }
            let cutoff = Date().addingTimeInterval(-self.maxRetention)
            let minCutoff = Date().addingTimeInterval(-self.minuteRetention)
            var restoredRecords: [String: App_Network_Record] = [:]
            var restoredHourly: [String: [Date: App_Network_Bucket]] = [:]
            var restoredMinute: [String: [Date: App_Network_Bucket]] = [:]
            self.applyBackupSnapshot(snapshot, cutoff: cutoff, minCutoff: minCutoff, records: &restoredRecords, hourly: &restoredHourly, minute: &restoredMinute)
            guard !restoredRecords.isEmpty || !restoredHourly.isEmpty || !restoredMinute.isEmpty else { return false }
            self.queue.sync(flags: .barrier) {
                self._records = restoredRecords
                self._hourlyBuckets = restoredHourly
                self._minuteBuckets = restoredMinute
                self._dirtyRecords.formUnion(restoredRecords.keys)
                for (bid, hours) in restoredHourly {
                    self._dirtyBuckets[bid, default: []].formUnion(hours.keys)
                }
                for (bid, mins) in restoredMinute {
                    self._dirtyMinuteBuckets[bid, default: []].formUnion(mins.keys)
                }
            }
            Store.shared.remove("Network_usageResetAt")
            self.persistDirtyToDisk()
            
            // If current saved popup/monitor ranges (e.g. 1m/5m) have 0 bytes for the restored backup age, switch to a visible range
            let popupRaw = Store.shared.string(key: "Network_popupSummaryRange", defaultValue: NetworkTimeRange.last24h.rawValue)
            let popupRange = NetworkTimeRange(rawValue: popupRaw) ?? .last24h
            let popupTotals = self.getTotalUsage(for: popupRange)
            if popupTotals.upload + popupTotals.download == 0 {
                let t24 = self.getTotalUsage(for: .last24h)
                if t24.upload + t24.download > 0 {
                    Store.shared.set(key: "Network_popupSummaryRange", value: NetworkTimeRange.last24h.rawValue)
                }
            }
            
            let appRaw = Store.shared.string(key: "Network_appTimeRange", defaultValue: NetworkTimeRange.last24h.rawValue)
            let appRange = NetworkTimeRange(rawValue: appRaw) ?? .last24h
            let appTotals = self.getTotalUsage(for: appRange)
            if appTotals.upload + appTotals.download == 0 {
                let candidate = [NetworkTimeRange.last24h, .last7d, .last1m, .last3m, .last6m, .last1y].first {
                    let t = self.getTotalUsage(for: $0)
                    return t.upload + t.download > 0
                } ?? .last24h
                Store.shared.set(key: "Network_appTimeRange", value: candidate.rawValue)
            }
            
            DispatchQueue.main.async {
                NotificationCenter.default.post(name: .appUsageRangeChanged, object: nil)
                NotificationCenter.default.post(name: .appUsageUpdated, object: nil)
            }
            return true
        }
    }
    
    private func writeDailyBackupInternal(force: Bool, at now: Date) -> Bool {
        guard let url = self.resolvedBackupFileURL else { return false }
        let todayKey = Self.backupDayString(for: now)
        let existing = self.readBackupSnapshot(from: url)
        
        self.persistDirtyToDisk()
        let (records, hourly, minute): ([App_Network_Record], [App_Network_Bucket], [App_Network_Bucket]) = self.queue.sync {
            (
                Array(self._records.values),
                self._hourlyBuckets.values.flatMap { $0.values },
                self._minuteBuckets.values.flatMap { $0.values }
            )
        }
        
        if !force {
            if let existing, existing.backupDay == todayKey {
                // Same-day backup already exists; only fill if disk snapshot was empty while store now has data
                if !existing.records.isEmpty || records.isEmpty {
                    return false
                }
            }
            if records.isEmpty, let existing, !existing.records.isEmpty {
                return false
            }
        } else if records.isEmpty, let existing, !existing.records.isEmpty {
            let resetTS = Self.usageResetTimestamp()
            if resetTS <= existing.backedUpAt.timeIntervalSince1970 {
                return false
            }
        }
        
        let snapshot = App_Network_BackupSnapshot(
            version: 1,
            backupDay: todayKey,
            backedUpAt: now,
            records: records,
            hourlyBuckets: hourly,
            minuteBuckets: minute
        )
        
        let folder = url.deletingLastPathComponent()
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: nil)
            let data = try JSONEncoder().encode(snapshot)
            try data.write(to: url, options: .atomic)
            return true
        } catch {
            return false
        }
    }
    
    public func pruneOldData() {
        self.dbQueue.async {
            self.pruneOldDataInternal()
        }
    }
    
    private func pruneOldDataInternal() {
        let cutoffHour = self.hourBoundary(Date().addingTimeInterval(-self.maxRetention))
        let cutoffMinute = self.minuteBoundary(Date().addingTimeInterval(-self.minuteRetention))
        
        let bundleIDs: [String] = self.queue.sync(flags: .barrier) {
            for bid in Array(self._hourlyBuckets.keys) {
                self._hourlyBuckets[bid] = self._hourlyBuckets[bid]?.filter { $0.key >= cutoffHour }
            }
            for bid in Array(self._minuteBuckets.keys) {
                self._minuteBuckets[bid] = self._minuteBuckets[bid]?.filter { $0.key >= cutoffMinute }
            }
            return Array(self._records.keys)
        }
        
        for bundleID in bundleIDs {
            let encoded = self.encodeBundleID(bundleID)
            
            let hPrefix = "\(self.hourlyPrefix)\(encoded)@"
            let hCutoff = "\(hPrefix)\(self.timestampKey(cutoffHour))"
            if let keys = self.lldb?.keys(hPrefix) as? [String] {
                let toDelete = keys.filter { $0 < hCutoff }
                if !toDelete.isEmpty { _ = self.lldb?.deleteMany(toDelete) }
            }
            
            let mPrefix = "\(self.minutePrefix)\(encoded)@"
            let mCutoff = "\(mPrefix)\(self.timestampKey(cutoffMinute))"
            if let keys = self.lldb?.keys(mPrefix) as? [String] {
                let toDelete = keys.filter { $0 < mCutoff }
                if !toDelete.isEmpty { _ = self.lldb?.deleteMany(toDelete) }
            }
        }
    }
    
    // MARK: - Helpers
    
    private func collectMinuteMap(bundleID: String?, from startMin: Date, to endMin: Date, includeDeleted: Bool) -> [Date: (up: Int64, down: Int64)] {
        self.queue.sync {
            var map: [Date: (up: Int64, down: Int64)] = [:]
            if let targetID = bundleID {
                for (ts, b) in self._minuteBuckets[targetID] ?? [:] where ts >= startMin && ts < endMin {
                    var cur = map[ts, default: (0, 0)]
                    cur.up += b.upload
                    cur.down += b.download
                    map[ts] = cur
                }
            } else {
                for (bid, buckets) in self._minuteBuckets {
                    if !includeDeleted && (self._records[bid]?.isDeleted == true) { continue }
                    for (ts, b) in buckets where ts >= startMin && ts < endMin {
                        var cur = map[ts, default: (0, 0)]
                        cur.up += b.upload
                        cur.down += b.download
                        map[ts] = cur
                    }
                }
            }
            return map
        }
    }
    
    private func hourBoundary(_ date: Date) -> Date {
        if let localHour = Calendar.current.dateInterval(of: .hour, for: date)?.start {
            return localHour
        }
        let ti = date.timeIntervalSince1970
        return Date(timeIntervalSince1970: floor(ti / 3600) * 3600)
    }
    
    private func minuteBoundary(_ date: Date) -> Date {
        if let localMin = Calendar.current.dateInterval(of: .minute, for: date)?.start {
            return localMin
        }
        let ti = date.timeIntervalSince1970
        return Date(timeIntervalSince1970: floor(ti / 60) * 60)
    }
    
    private func timestampKey(_ date: Date) -> String {
        let seconds = Int64(date.timeIntervalSince1970)
        let sortable = UInt64(bitPattern: seconds) ^ (UInt64(1) << 63)
        return String(format: "%020llu", sortable)
    }
    
    private func encodeBundleID(_ bundleID: String) -> String {
        Data(bundleID.utf8).base64EncodedString()
    }
}

/// Watches a filesystem path (such as the running `.app` bundle) and triggers a one-shot
/// callback when it is moved to Trash, renamed away, or deleted.
public final class PathRemovalMonitor {
    private let targetPath: String
    private let queue: DispatchQueue
    private let onRemoved: () -> Void
    private var fd: Int32 = -1
    private var source: DispatchSourceFileSystemObject?
    private let lock = NSLock()
    private var didTrigger = false
    
    public init?(url: URL, queue: DispatchQueue = DispatchQueue.global(qos: .userInitiated), onRemoved: @escaping () -> Void) {
        let path = url.standardizedFileURL.path
        let fd = Darwin.open(path, O_EVTONLY)
        guard fd >= 0 else { return nil }
        
        self.targetPath = path
        self.queue = queue
        self.onRemoved = onRemoved
        self.fd = fd
        
        let src = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd,
            eventMask: [.delete, .rename, .revoke],
            queue: queue
        )
        src.setEventHandler { [weak self] in
            guard let self else { return }
            let flags = src.data
            let disappeared = !FileManager.default.fileExists(atPath: self.targetPath)
            if flags.contains(.delete) || flags.contains(.revoke) || disappeared {
                self.triggerOnce()
            }
        }
        src.setCancelHandler { [weak self] in
            guard let self else { return }
            self.lock.lock()
            let openedFD = self.fd
            self.fd = -1
            self.lock.unlock()
            if openedFD >= 0 {
                Darwin.close(openedFD)
            }
        }
        self.source = src
        src.resume()
    }
    
    private func triggerOnce() {
        self.lock.lock()
        let shouldFire = !self.didTrigger
        self.didTrigger = true
        let src = self.source
        self.source = nil
        self.lock.unlock()
        
        guard shouldFire else { return }
        self.onRemoved()
        src?.cancel()
    }
    
    public func stop() {
        self.lock.lock()
        let src = self.source
        self.source = nil
        self.didTrigger = true
        self.lock.unlock()
        src?.cancel()
    }
    
    deinit {
        self.stop()
    }
}
