//
//  appUsage.swift
//  Net
//
//  Stitch macOS Liquid Glass UI + Little Snitch Network Analytics
//

import Cocoa
import Kit

// MARK: - Formatting & Palette

private func formattedTraffic(_ bytes: Int64) -> String {
    Units(bytes: bytes).getReadableMemory()
}

private let sharedRelativeFormatter: RelativeDateTimeFormatter = {
    let f = RelativeDateTimeFormatter()
    f.unitsStyle = .abbreviated
    return f
}()

private let sharedDateTimeFormatter: DateFormatter = {
    let f = DateFormatter()
    f.dateStyle = .medium
    f.timeStyle = .short
    return f
}()

private let sharedDateTimeSecondsFormatter: DateFormatter = {
    let f = DateFormatter()
    f.dateStyle = .medium
    f.timeStyle = .medium
    return f
}()

private enum StitchPalette {
    static let uploadPink = NSColor(srgbRed: 0.957, green: 0.447, blue: 0.714, alpha: 1.0)     // #f472b6
    static let uploadTipPink = NSColor(srgbRed: 0.984, green: 0.812, blue: 0.910, alpha: 1.0)  // #fbcfe8
    static let needlePink = NSColor(srgbRed: 0.957, green: 0.247, blue: 0.557, alpha: 1.0)     // #f43f8e
    static let popoverPink = NSColor(srgbRed: 1.000, green: 0.431, blue: 0.655, alpha: 1.0)    // #ff6ea7
    static let violetPillBg = NSColor(srgbRed: 0.486, green: 0.227, blue: 0.929, alpha: 0.44)  // #7c3aed
    static let violetPillBorder = NSColor(srgbRed: 0.659, green: 0.333, blue: 0.969, alpha: 0.46)
    static let violetPillText = NSColor(srgbRed: 0.847, green: 0.706, blue: 0.996, alpha: 1.0) // #d8b4fe
    
    static let downloadBlue = NSColor(srgbRed: 0.231, green: 0.510, blue: 0.965, alpha: 1.0)   // #3b82f6
    static let downloadCyan = NSColor(srgbRed: 0.220, green: 0.741, blue: 0.973, alpha: 1.0)   // #38bdf8
    static let downloadSoftBlue = NSColor(srgbRed: 0.576, green: 0.773, blue: 0.992, alpha: 1.0) // #93c5fd
    static let blueBadgeText = NSColor(srgbRed: 0.749, green: 0.859, blue: 0.996, alpha: 1.0)  // #bfdbfe
    static let bluePillBg = NSColor(srgbRed: 0.145, green: 0.388, blue: 0.922, alpha: 0.50)    // #2563eb
    
    static let activeBlueTop = NSColor(srgbRed: 0.231, green: 0.510, blue: 0.965, alpha: 0.96)
    static let activeBlueBottom = NSColor(srgbRed: 0.145, green: 0.388, blue: 0.922, alpha: 0.88)
    
    static let amber = NSColor(srgbRed: 0.961, green: 0.620, blue: 0.043, alpha: 1.0)          // #f59e0b
    static let amberGlow = NSColor(srgbRed: 0.984, green: 0.749, blue: 0.141, alpha: 1.0)      // #fbbf24
    static let amberText = NSColor(srgbRed: 0.992, green: 0.902, blue: 0.541, alpha: 1.0)      // #fde68a
    
    static func resolvedUpload(_ baseColor: NSColor) -> NSColor {
        let key = Store.shared.string(key: "Network_uploadColor", defaultValue: SColor.secondRed.key)
        return (key == SColor.secondRed.key) ? self.uploadPink : baseColor
    }
    
    static func resolvedDownload(_ baseColor: NSColor) -> NSColor {
        let key = Store.shared.string(key: "Network_downloadColor", defaultValue: SColor.secondBlue.key)
        return (key == SColor.secondBlue.key) ? self.downloadBlue : baseColor
    }
}

private extension NSView {
    var isDarkAppearance: Bool {
        self.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
    }
}

// MARK: - Native Apple Liquid Glass & Obsidian Surface

internal class LiquidGlassCard: NSView {
    public enum SurfaceStyle {
        case panel
        case well
        case pill
        case header
        case footer
    }
    
    private var glassView: NSView?
    private let contentContainer = NSView()
    private let useNativeGlass: Bool
    private let surfaceStyle: SurfaceStyle
    private let topHighlightLayer = CALayer()
    private let bottomHairlineLayer = CALayer()
    private let topHairlineLayer = CALayer()
    
    public override var wantsUpdateLayer: Bool { true }
    public override var mouseDownCanMoveWindow: Bool { false }
    
    public init(
        cornerRadius: CGFloat = 12,
        clear: Bool = false,
        tint: NSColor? = nil,
        interactive: Bool = false,
        useNativeGlass: Bool = false,
        surfaceStyle: SurfaceStyle = .panel
    ) {
        self.useNativeGlass = useNativeGlass
        self.surfaceStyle = surfaceStyle
        super.init(frame: .zero)
        self.wantsLayer = true
        self.layer?.cornerRadius = cornerRadius
        self.layer?.masksToBounds = !useNativeGlass
        
        self.contentContainer.translatesAutoresizingMaskIntoConstraints = false
        
        if useNativeGlass, #available(macOS 26.0, *) {
            let glass = NSGlassEffectView()
            glass.cornerRadius = cornerRadius
            glass.style = clear ? .clear : .regular
            glass.tintColor = tint
            if #available(macOS 27.0, *) {
                glass.effectIsInteractive = interactive
            }
            glass.contentView = self.contentContainer
            glass.translatesAutoresizingMaskIntoConstraints = false
            self.addSubview(glass)
            self.glassView = glass
            
            NSLayoutConstraint.activate([
                glass.leadingAnchor.constraint(equalTo: self.leadingAnchor),
                glass.trailingAnchor.constraint(equalTo: self.trailingAnchor),
                glass.topAnchor.constraint(equalTo: self.topAnchor),
                glass.bottomAnchor.constraint(equalTo: self.bottomAnchor)
            ])
        } else {
            self.addSubview(self.contentContainer)
            NSLayoutConstraint.activate([
                self.contentContainer.leadingAnchor.constraint(equalTo: self.leadingAnchor),
                self.contentContainer.trailingAnchor.constraint(equalTo: self.trailingAnchor),
                self.contentContainer.topAnchor.constraint(equalTo: self.topAnchor),
                self.contentContainer.bottomAnchor.constraint(equalTo: self.bottomAnchor)
            ])
        }
        
        if surfaceStyle == .header {
            self.layer?.addSublayer(self.bottomHairlineLayer)
        } else if surfaceStyle == .footer {
            self.layer?.addSublayer(self.topHairlineLayer)
        } else if surfaceStyle == .panel {
            self.layer?.addSublayer(self.topHighlightLayer)
        }
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    public override func layout() {
        super.layout()
        let w = self.bounds.width
        let h = self.bounds.height
        self.topHighlightLayer.frame = CGRect(x: 8, y: max(0, h - 1), width: max(0, w - 16), height: 0.75)
        self.topHairlineLayer.frame = CGRect(x: 0, y: max(0, h - 1), width: w, height: 0.75)
        self.bottomHairlineLayer.frame = CGRect(x: 0, y: 0, width: w, height: 0.75)
    }
    
    public override func updateLayer() {
        self.effectiveAppearance.performAsCurrentDrawingAppearance {
            let isDark = self.isDarkAppearance
            if self.useNativeGlass, #available(macOS 26.0, *) {
                if let glass = self.glassView as? NSGlassEffectView {
                    glass.tintColor = isDark ? NSColor(srgbRed: 0.07, green: 0.075, blue: 0.095, alpha: 0.55) : nil
                }
                return
            }
            
            switch self.surfaceStyle {
            case .panel:
                self.layer?.backgroundColor = (isDark ? NSColor(srgbRed: 0.071, green: 0.075, blue: 0.090, alpha: 0.78) : NSColor.black.withAlphaComponent(0.045)).cgColor
                self.layer?.borderWidth = 0.75
                self.layer?.borderColor = (isDark ? NSColor.white.withAlphaComponent(0.09) : NSColor.black.withAlphaComponent(0.09)).cgColor
                self.topHighlightLayer.backgroundColor = (isDark ? NSColor.white.withAlphaComponent(0.11) : NSColor.white.withAlphaComponent(0.45)).cgColor
            case .well:
                self.layer?.backgroundColor = (isDark ? NSColor.black.withAlphaComponent(0.40) : NSColor.black.withAlphaComponent(0.045)).cgColor
                self.layer?.borderWidth = 0.75
                self.layer?.borderColor = (isDark ? NSColor.white.withAlphaComponent(0.07) : NSColor.black.withAlphaComponent(0.08)).cgColor
            case .pill:
                self.layer?.backgroundColor = (isDark ? NSColor.white.withAlphaComponent(0.055) : NSColor.black.withAlphaComponent(0.05)).cgColor
                self.layer?.borderWidth = 0.75
                self.layer?.borderColor = (isDark ? NSColor.white.withAlphaComponent(0.095) : NSColor.black.withAlphaComponent(0.09)).cgColor
            case .header:
                self.layer?.backgroundColor = (isDark ? NSColor.white.withAlphaComponent(0.015) : NSColor.clear).cgColor
                self.layer?.borderWidth = 0
                self.bottomHairlineLayer.backgroundColor = (isDark ? NSColor.white.withAlphaComponent(0.08) : NSColor.black.withAlphaComponent(0.08)).cgColor
            case .footer:
                self.layer?.backgroundColor = (isDark ? NSColor.black.withAlphaComponent(0.42) : NSColor.black.withAlphaComponent(0.04)).cgColor
                self.layer?.borderWidth = 0
                self.topHairlineLayer.backgroundColor = (isDark ? NSColor.white.withAlphaComponent(0.08) : NSColor.black.withAlphaComponent(0.08)).cgColor
            }
        }
    }
    
    public var glassContentView: NSView {
        self.contentContainer
    }
}

// MARK: - Stitch Pill Tabs & Glass Controls

private class StitchPillTabButton: NSButton {
    public var isSelectedTab: Bool = false {
        didSet { self.needsDisplay = true }
    }
    private var hovered: Bool = false
    
    public override var wantsUpdateLayer: Bool { false }
    public override var mouseDownCanMoveWindow: Bool { false }
    
    public init(title: String, target: AnyObject?, action: Selector?, tag: Int = 0) {
        super.init(frame: .zero)
        self.title = title
        self.target = target
        self.action = action
        self.tag = tag
        self.isBordered = false
        self.bezelStyle = .regularSquare
        self.focusRingType = .none
        self.wantsLayer = true
        self.layer?.cornerRadius = 6
        self.font = .systemFont(ofSize: 11, weight: .medium)
        self.translatesAutoresizingMaskIntoConstraints = false
        self.setContentHuggingPriority(.required, for: .horizontal)
        self.setContentCompressionResistancePriority(.required, for: .horizontal)
        self.addTrackingArea(NSTrackingArea(rect: .zero, options: [.activeAlways, .mouseEnteredAndExited, .inVisibleRect], owner: self, userInfo: nil))
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    public override var intrinsicContentSize: NSSize {
        let base = super.intrinsicContentSize
        return NSSize(width: max(26, base.width + 10), height: 22)
    }
    
    public override func draw(_ dirtyRect: NSRect) {
        self.effectiveAppearance.performAsCurrentDrawingAppearance {
            let isDark = self.isDarkAppearance
            let rect = self.bounds
            let path = NSBezierPath(roundedRect: rect, xRadius: 6, yRadius: 6)
            
            if self.isSelectedTab {
                let grad = NSGradient(starting: StitchPalette.activeBlueBottom, ending: StitchPalette.activeBlueTop)
                grad?.draw(in: path, angle: 90)
                NSColor.white.withAlphaComponent(0.32).setStroke()
                let rim = NSBezierPath(roundedRect: rect.insetBy(dx: 0.5, dy: 0.5), xRadius: 5.5, yRadius: 5.5)
                rim.lineWidth = 0.75
                rim.stroke()
            } else if self.hovered {
                (isDark ? NSColor.white.withAlphaComponent(0.08) : NSColor.black.withAlphaComponent(0.07)).setFill()
                path.fill()
            }
            
            let textColor: NSColor
            if self.isSelectedTab {
                textColor = .white
            } else if self.hovered {
                textColor = .labelColor
            } else {
                textColor = .secondaryLabelColor
            }
            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 11, weight: self.isSelectedTab ? .semibold : .medium),
                .foregroundColor: textColor
            ]
            let sz = (self.title as NSString).size(withAttributes: attrs)
            let origin = NSPoint(x: (rect.width - sz.width) / 2, y: (rect.height - sz.height) / 2 + 0.5)
            (self.title as NSString).draw(at: origin, withAttributes: attrs)
        }
    }
    
    public override func mouseEntered(with event: NSEvent) {
        self.hovered = true
        self.needsDisplay = true
    }
    
    public override func mouseExited(with event: NSEvent) {
        self.hovered = false
        self.needsDisplay = true
    }
}

private class StitchSegmentedCapsule: NSView {
    private var primaryButtons: [StitchPillTabButton] = []
    private var extendedButtons: [StitchPillTabButton] = []
    private var toggleButton: NSButton?
    private let stack = NSStackView()
    
    public var selectedIndex: Int = 0 {
        didSet { self.syncSelection() }
    }
    public var isExtendedExpanded: Bool = false {
        didSet { self.syncExtendedVisibility() }
    }
    public var onSelect: ((Int) -> Void)?
    
    public override var wantsUpdateLayer: Bool { true }
    public override var mouseDownCanMoveWindow: Bool { false }
    
    public init(primaryTitles: [String], extendedTitles: [String] = [], expandable: Bool = false) {
        super.init(frame: .zero)
        self.wantsLayer = true
        self.layer?.cornerRadius = 8
        self.layer?.borderWidth = 0.75
        self.translatesAutoresizingMaskIntoConstraints = false
        
        self.stack.orientation = .horizontal
        self.stack.alignment = .centerY
        self.stack.spacing = 2
        self.stack.edgeInsets = NSEdgeInsets(top: 2, left: 2, bottom: 2, right: 2)
        self.stack.translatesAutoresizingMaskIntoConstraints = false
        self.addSubview(self.stack)
        NSLayoutConstraint.activate([
            self.stack.leadingAnchor.constraint(equalTo: self.leadingAnchor),
            self.stack.trailingAnchor.constraint(equalTo: self.trailingAnchor),
            self.stack.topAnchor.constraint(equalTo: self.topAnchor),
            self.stack.bottomAnchor.constraint(equalTo: self.bottomAnchor)
        ])
        
        for (i, title) in primaryTitles.enumerated() {
            let btn = StitchPillTabButton(title: title, target: self, action: #selector(self.tabClicked(_:)), tag: i)
            self.primaryButtons.append(btn)
            self.stack.addArrangedSubview(btn)
        }
        
        if expandable && !extendedTitles.isEmpty {
            let chev = NSButton()
            chev.isBordered = false
            chev.bezelStyle = .regularSquare
            chev.image = NSImage(systemSymbolName: "chevron.right", accessibilityDescription: "Toggle extended ranges")
            chev.contentTintColor = .secondaryLabelColor
            chev.focusRingType = .none
            chev.target = self
            chev.action = #selector(self.toggleClicked)
            chev.translatesAutoresizingMaskIntoConstraints = false
            chev.widthAnchor.constraint(equalToConstant: 18).isActive = true
            chev.heightAnchor.constraint(equalToConstant: 22).isActive = true
            self.toggleButton = chev
            self.stack.addArrangedSubview(chev)
        }
        
        let baseIdx = primaryTitles.count
        for (offset, title) in extendedTitles.enumerated() {
            let btn = StitchPillTabButton(title: title, target: self, action: #selector(self.tabClicked(_:)), tag: baseIdx + offset)
            self.extendedButtons.append(btn)
            self.stack.addArrangedSubview(btn)
        }
        
        self.syncSelection()
        self.syncExtendedVisibility()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    public override func updateLayer() {
        self.effectiveAppearance.performAsCurrentDrawingAppearance {
            let isDark = self.isDarkAppearance
            self.layer?.backgroundColor = (isDark ? NSColor.black.withAlphaComponent(0.45) : NSColor.black.withAlphaComponent(0.06)).cgColor
            self.layer?.borderColor = (isDark ? NSColor.white.withAlphaComponent(0.10) : NSColor.black.withAlphaComponent(0.10)).cgColor
        }
    }
    
    private func syncSelection() {
        for btn in (self.primaryButtons + self.extendedButtons) {
            btn.isSelectedTab = (btn.tag == self.selectedIndex)
        }
    }
    
    private func syncExtendedVisibility() {
        for btn in self.extendedButtons {
            btn.isHidden = !self.isExtendedExpanded
        }
        self.toggleButton?.image = NSImage(
            systemSymbolName: self.isExtendedExpanded ? "chevron.left" : "chevron.right",
            accessibilityDescription: nil
        )
        self.toggleButton?.contentTintColor = self.isExtendedExpanded ? .secondaryLabelColor : .tertiaryLabelColor
    }
    
    @objc private func tabClicked(_ sender: NSButton) {
        self.selectedIndex = sender.tag
        self.onSelect?(sender.tag)
    }
    
    @objc private func toggleClicked() {
        self.isExtendedExpanded.toggle()
    }
}

private class StitchIconButton: NSButton {
    private var hovered: Bool = false
    public override var wantsUpdateLayer: Bool { true }
    public override var mouseDownCanMoveWindow: Bool { false }
    
    public override var isEnabled: Bool {
        didSet {
            self.alphaValue = self.isEnabled ? 1.0 : 0.42
            self.needsDisplay = true
        }
    }
    
    public init(symbol: String, description: String, target: AnyObject?, action: Selector?) {
        super.init(frame: .zero)
        self.image = NSImage(systemSymbolName: symbol, accessibilityDescription: description)
        self.imageScaling = .scaleProportionallyDown
        self.contentTintColor = .labelColor
        self.isBordered = false
        self.bezelStyle = .regularSquare
        self.focusRingType = .none
        self.target = target
        self.action = action
        self.wantsLayer = true
        self.layer?.cornerRadius = 6
        self.layer?.borderWidth = 0.75
        self.translatesAutoresizingMaskIntoConstraints = false
        self.widthAnchor.constraint(equalToConstant: 28).isActive = true
        self.heightAnchor.constraint(equalToConstant: 24).isActive = true
        self.addTrackingArea(NSTrackingArea(rect: .zero, options: [.activeAlways, .mouseEnteredAndExited, .inVisibleRect], owner: self, userInfo: nil))
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    public override func updateLayer() {
        self.effectiveAppearance.performAsCurrentDrawingAppearance {
            let isDark = self.isDarkAppearance
            let alpha: CGFloat = (self.hovered && self.isEnabled) ? (isDark ? 0.14 : 0.11) : (isDark ? 0.065 : 0.05)
            self.layer?.backgroundColor = (isDark ? NSColor.white : NSColor.black).withAlphaComponent(alpha).cgColor
            self.layer?.borderColor = (isDark ? NSColor.white.withAlphaComponent(0.11) : NSColor.black.withAlphaComponent(0.10)).cgColor
        }
    }
    
    public override func mouseEntered(with event: NSEvent) {
        self.hovered = true
        self.needsDisplay = true
    }
    
    public override func mouseExited(with event: NSEvent) {
        self.hovered = false
        self.needsDisplay = true
    }
}

// MARK: - Bidirectional Traffic Chart (Columns + Live Needles)

internal class BidirectionalTrafficChartView: NSView {
    public enum RenderStyle {
        case columns
        case needles
    }
    
    public struct BarItem {
        public let startDate: Date
        public let endDate: Date
        public let upload: Int64
        public let download: Int64
        public let label: String
        public let shortAxisLabel: String
        
        public init(
            startDate: Date = Date(),
            endDate: Date = Date(),
            upload: Int64,
            download: Int64,
            label: String = "",
            shortAxisLabel: String = ""
        ) {
            self.startDate = startDate
            self.endDate = endDate
            self.upload = upload
            self.download = download
            self.label = label
            self.shortAxisLabel = shortAxisLabel
        }
    }
    
    private var items: [BarItem] = []
    private var slotCount: Int
    private var uploadColor: NSColor
    private var downloadColor: NSColor
    private var showPeakPills: Bool
    private var interactiveSelection: Bool
    private var renderStyle: RenderStyle
    private var leftAxisText: String?
    private var rightAxisText: String?
    
    private var hoveredIndex: Int? = nil
    private var dragAnchorIndex: Int? = nil
    private var didDrag: Bool = false
    private var initialSelectedRange: ClosedRange<Int>? = nil
    public private(set) var selectedRange: ClosedRange<Int>? = nil
    public var isDraggingSelection: Bool { self.dragAnchorIndex != nil }
    
    public var onHoverSlot: ((BarItem?) -> Void)?
    public var onSelectionChanged: ((ClosedRange<Int>?, [BarItem]) -> Void)?
    
    public override var mouseDownCanMoveWindow: Bool { !self.interactiveSelection }
    
    public override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        self.interactiveSelection
    }
    
    public init(
        slotCount: Int = 45,
        uploadColor: NSColor,
        downloadColor: NSColor,
        showPeakPills: Bool = true,
        interactiveSelection: Bool = false,
        renderStyle: RenderStyle = .columns
    ) {
        self.slotCount = slotCount
        self.uploadColor = uploadColor
        self.downloadColor = downloadColor
        self.showPeakPills = showPeakPills
        self.interactiveSelection = interactiveSelection
        self.renderStyle = renderStyle
        super.init(frame: .zero)
        self.wantsLayer = true
        self.layer?.cornerRadius = 11
        
        self.addTrackingArea(NSTrackingArea(
            rect: .zero,
            options: [.activeAlways, .mouseMoved, .mouseEnteredAndExited, .inVisibleRect],
            owner: self,
            userInfo: nil
        ))
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    public func clearSelection() {
        guard self.selectedRange != nil else { return }
        self.selectedRange = nil
        self.needsDisplay = true
    }
    
    public func update(
        items: [BarItem],
        slotCount: Int? = nil,
        uploadColor: NSColor? = nil,
        downloadColor: NSColor? = nil,
        leftAxis: String? = nil,
        rightAxis: String? = nil,
        preserveSelection: Bool = true
    ) {
        self.items = items
        if let slotCount { self.slotCount = slotCount }
        if let uploadColor { self.uploadColor = uploadColor }
        if let downloadColor { self.downloadColor = downloadColor }
        self.leftAxisText = leftAxis
        self.rightAxisText = rightAxis
        
        if !preserveSelection {
            self.selectedRange = nil
        } else if let sel = self.selectedRange {
            let maxIdx = max(0, (slotCount ?? self.slotCount) - 1)
            if sel.lowerBound > maxIdx {
                self.selectedRange = nil
            } else if sel.upperBound > maxIdx {
                self.selectedRange = sel.lowerBound...maxIdx
            }
        }
        self.needsDisplay = true
    }
    
    private func nearestBarIndex(at point: NSPoint) -> Int? {
        guard self.slotCount > 0 else { return nil }
        let rect = self.chartBounds()
        let clampedX = min(rect.maxX - 0.5, max(rect.minX, point.x))
        let step = rect.width / CGFloat(self.slotCount)
        return min(self.slotCount - 1, max(0, Int((clampedX - rect.minX) / step)))
    }
    
    private func barIndex(at point: NSPoint) -> Int? {
        let rect = self.chartBounds()
        guard self.bounds.contains(point), point.x >= rect.minX, point.x <= rect.maxX, self.slotCount > 0 else { return nil }
        return self.nearestBarIndex(at: point)
    }
    
    public override func mouseMoved(with event: NSEvent) {
        let pt = self.convert(event.locationInWindow, from: nil)
        guard let idx = self.barIndex(at: pt) else {
            if self.hoveredIndex != nil {
                self.hoveredIndex = nil
                self.onHoverSlot?(nil)
                self.needsDisplay = true
            }
            return
        }
        if self.hoveredIndex != idx {
            self.hoveredIndex = idx
            let padded = self.paddedItems()
            self.onHoverSlot?(padded.indices.contains(idx) ? padded[idx] : nil)
            self.needsDisplay = true
        }
    }
    
    public override func mouseExited(with event: NSEvent) {
        if self.hoveredIndex != nil {
            self.hoveredIndex = nil
            self.onHoverSlot?(nil)
            self.needsDisplay = true
        }
    }
    
    public override func mouseDown(with event: NSEvent) {
        guard self.interactiveSelection else {
            super.mouseDown(with: event)
            return
        }
        let pt = self.convert(event.locationInWindow, from: nil)
        guard self.bounds.contains(pt), let idx = self.nearestBarIndex(at: pt) else {
            self.selectedRange = nil
            self.notifySelection()
            self.needsDisplay = true
            return
        }
        self.initialSelectedRange = self.selectedRange
        self.dragAnchorIndex = idx
        self.didDrag = false
        self.selectedRange = idx...idx
        self.notifySelection()
        self.needsDisplay = true
    }
    
    public override func mouseDragged(with event: NSEvent) {
        guard self.interactiveSelection, let anchor = self.dragAnchorIndex else { return }
        let pt = self.convert(event.locationInWindow, from: nil)
        guard let idx = self.nearestBarIndex(at: pt) else { return }
        
        if idx != anchor { self.didDrag = true }
        let range = min(anchor, idx)...max(anchor, idx)
        if self.selectedRange != range {
            self.selectedRange = range
            self.notifySelection()
            self.needsDisplay = true
        }
    }
    
    public override func mouseUp(with event: NSEvent) {
        guard self.interactiveSelection else { return }
        if !self.didDrag, let anchor = self.dragAnchorIndex, self.initialSelectedRange == (anchor...anchor) {
            self.selectedRange = nil
            self.notifySelection()
            self.needsDisplay = true
        }
        self.dragAnchorIndex = nil
        self.initialSelectedRange = nil
    }
    
    private func notifySelection() {
        let padded = self.paddedItems()
        guard let sel = self.selectedRange else {
            self.onSelectionChanged?(nil, [])
            return
        }
        let clampedLower = max(0, min(padded.count - 1, sel.lowerBound))
        let clampedUpper = max(clampedLower, min(padded.count - 1, sel.upperBound))
        let slice = padded.isEmpty ? [] : Array(padded[clampedLower...clampedUpper])
        self.onSelectionChanged?(sel, slice)
    }
    
    private func chartBounds() -> NSRect {
        let hasBottomLabels = (self.leftAxisText != nil || self.rightAxisText != nil || self.items.contains(where: { !$0.shortAxisLabel.isEmpty }))
        let bottomMargin: CGFloat = hasBottomLabels ? 19 : 8
        let sidePad: CGFloat = (self.renderStyle == .needles) ? 10 : 12
        return NSRect(x: sidePad, y: bottomMargin, width: max(10, self.bounds.width - sidePad * 2), height: max(10, self.bounds.height - bottomMargin - 8))
    }
    
    private func paddedItems() -> [BarItem] {
        let count = max(1, self.slotCount)
        if self.items.count >= count {
            return Array(self.items.suffix(count))
        }
        let pad = Array(repeating: BarItem(upload: 0, download: 0), count: count - self.items.count)
        return pad + self.items
    }
    
    public override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        self.effectiveAppearance.performAsCurrentDrawingAppearance {
            if self.renderStyle == .needles {
                self.drawNeedlesChart()
            } else {
                self.drawColumnsChart()
            }
        }
    }
    
    private func drawNeedlesChart() {
        let isDark = self.isDarkAppearance
        let rect = self.chartBounds()
        let count = max(1, self.slotCount)
        let padded = self.paddedItems()
        let midY = rect.midY
        let halfH = max(6, rect.height / 2 - 3)
        
        let maxUpload = max(1, padded.map { $0.upload }.max() ?? 0)
        let maxDownload = max(1, padded.map { $0.download }.max() ?? 0)
        let sharedScale = max(maxUpload, maxDownload)
        
        let step = rect.width / CGFloat(count)
        let needleW: CGFloat = min(4.0, max(2.4, step * 0.42))
        let guideW: CGFloat = max(2.0, needleW - 0.4)
        
        for i in 0..<count {
            let centerX = rect.minX + (CGFloat(i) + 0.5) * step
            let x = centerX - needleW / 2
            let guideX = centerX - guideW / 2
            
            // Background vertical guide needle
            NSColor.labelColor.withAlphaComponent(isDark ? 0.08 : 0.06).setFill()
            NSBezierPath(roundedRect: NSRect(x: guideX, y: rect.minY, width: guideW, height: rect.height), xRadius: guideW / 2, yRadius: guideW / 2).fill()
            
            let item = padded[i]
            if item.upload > 0 {
                let ratio = CGFloat(pow(Double(item.upload) / Double(sharedScale), 0.56))
                let h = max(3.5, halfH * ratio)
                StitchPalette.needlePink.withAlphaComponent(0.95).setFill()
                NSBezierPath(roundedRect: NSRect(x: x, y: midY + 1.0, width: needleW, height: h), xRadius: 1.2, yRadius: 1.2).fill()
            } else {
                StitchPalette.needlePink.withAlphaComponent(0.28).setFill()
                NSBezierPath(roundedRect: NSRect(x: x, y: midY + 1.0, width: needleW, height: 2.0), xRadius: 1.0, yRadius: 1.0).fill()
            }
            
            if item.download > 0 {
                let ratio = CGFloat(pow(Double(item.download) / Double(sharedScale), 0.56))
                let h = max(3.5, halfH * ratio)
                self.downloadColor.withAlphaComponent(0.95).setFill()
                NSBezierPath(roundedRect: NSRect(x: x, y: midY - 1.0 - h, width: needleW, height: h), xRadius: 1.2, yRadius: 1.2).fill()
            } else {
                self.downloadColor.withAlphaComponent(0.28).setFill()
                NSBezierPath(roundedRect: NSRect(x: x, y: midY - 3.0, width: needleW, height: 2.0), xRadius: 1.0, yRadius: 1.0).fill()
            }
        }
        
        // Floating total pills for visible window: pink upload total (`↑`) / blue download total (`↓`)
        if self.showPeakPills {
            let totalUp = padded.reduce(Int64(0)) { $0 + $1.upload }
            let totalDown = padded.reduce(Int64(0)) { $0 + $1.download }
            if totalUp > 0 {
                self.drawPopoverPeakBadge(
                    text: "↑ \(formattedTraffic(totalUp))",
                    bg: StitchPalette.needlePink.withAlphaComponent(0.32),
                    border: StitchPalette.needlePink.withAlphaComponent(0.55),
                    textColor: StitchPalette.uploadTipPink,
                    origin: NSPoint(x: rect.minX, y: rect.maxY - 19)
                )
            }
            if totalDown > 0 {
                self.drawPopoverPeakBadge(
                    text: "↓ \(formattedTraffic(totalDown))",
                    bg: StitchPalette.bluePillBg,
                    border: StitchPalette.downloadBlue.withAlphaComponent(0.45),
                    textColor: StitchPalette.downloadSoftBlue,
                    origin: NSPoint(x: rect.minX, y: rect.minY + 1)
                )
            }
        }
        
        self.drawFallbackAxisLabels(rect: rect, padded: padded)
    }
    
    private func drawColumnsChart() {
        let isDark = self.isDarkAppearance
        let rect = self.chartBounds()
        let count = max(1, self.slotCount)
        let padded = self.paddedItems()
        let midY = rect.midY
        let halfH = max(8, rect.height / 2 - 4)
        
        // 5 horizontal Stitch reference grid lines
        for step in 0...4 {
            let frac = CGFloat(step) / 4.0
            let y = rect.minY + rect.height * frac
            let alpha: CGFloat = (step == 2) ? (isDark ? 0.11 : 0.14) : (isDark ? 0.045 : 0.06)
            NSColor.labelColor.withAlphaComponent(alpha).setFill()
            NSBezierPath(rect: NSRect(x: rect.minX, y: y - 0.5, width: rect.width, height: 1)).fill()
        }
        
        let maxUpload = max(1, padded.map { $0.upload }.max() ?? 0)
        let maxDownload = max(1, padded.map { $0.download }.max() ?? 0)
        let sharedScale = max(maxUpload, maxDownload)
        let hasSelection = (self.selectedRange != nil)
        
        let slotStep = rect.width / CGFloat(count)
        let gap: CGFloat = count > 36 ? 2 : (count > 16 ? 3.5 : 8)
        let barW = min(14.0, max(3.0, slotStep - gap))
        
        // Highlight selected/hovered bars cleanly
        for i in 0..<count {
            let slotX = rect.minX + CGFloat(i) * slotStep
            let isSelected = self.selectedRange?.contains(i) ?? false
            let isHovered = (self.hoveredIndex == i)
            
            if isSelected && hasSelection {
                // Single-column backdrop highlight is drawn inside unified selection capsule below
            } else if isHovered {
                let colRect = NSRect(x: slotX + 1, y: 2, width: max(4, slotStep - 2), height: rect.maxY - 2)
                NSColor.labelColor.withAlphaComponent(isDark ? 0.05 : 0.05).setFill()
                NSBezierPath(roundedRect: colRect, xRadius: 7, yRadius: 7).fill()
            }
            
            let item = padded[i]
            let cx = slotX + (slotStep - barW) / 2
            let isEmphasized = hasSelection ? isSelected : (isHovered || (item.upload == maxUpload && item.upload > 0) || (item.download == maxDownload && item.download > 0))
            let alphaScale: CGFloat = hasSelection ? (isSelected ? 1.0 : 0.34) : (isEmphasized ? 1.0 : 0.85)
            let radius = min(barW / 2, 5.0)
            
            // Upload column (Stitch gradient pink -> bright top highlight)
            if item.upload > 0 {
                let ratio = CGFloat(pow(Double(item.upload) / Double(sharedScale), 0.58))
                let h = max(5.0, halfH * ratio)
                let barRect = NSRect(x: cx, y: midY + 1.5, width: barW, height: h)
                let path = self.outerRoundedBarPath(rect: barRect, roundTop: true, radius: radius)
                if isEmphasized {
                    let grad = NSGradient(starting: self.uploadColor.withAlphaComponent(0.75 * alphaScale), ending: StitchPalette.uploadTipPink.withAlphaComponent(alphaScale))
                    grad?.draw(in: path, angle: 90)
                    NSColor.white.withAlphaComponent(0.55 * alphaScale).setFill()
                    NSBezierPath(roundedRect: NSRect(x: cx, y: barRect.maxY - 2, width: barW, height: 2), xRadius: 1, yRadius: 1).fill()
                } else {
                    self.uploadColor.withAlphaComponent(0.45 * alphaScale).setFill()
                    path.fill()
                }
            } else {
                NSColor.labelColor.withAlphaComponent(isDark ? 0.10 : 0.08).setFill()
                self.outerRoundedBarPath(rect: NSRect(x: cx, y: midY + 1.5, width: barW, height: 2.5), roundTop: true, radius: min(1.5, radius)).fill()
            }
            
            // Download column (Stitch blue -> bright cyan bottom tip)
            if item.download > 0 {
                let ratio = CGFloat(pow(Double(item.download) / Double(sharedScale), 0.58))
                let h = max(5.0, halfH * ratio)
                let barRect = NSRect(x: cx, y: midY - 1.5 - h, width: barW, height: h)
                let path = self.outerRoundedBarPath(rect: barRect, roundTop: false, radius: radius)
                if isEmphasized {
                    let grad = NSGradient(starting: self.downloadColor.withAlphaComponent(0.95 * alphaScale), ending: StitchPalette.downloadCyan.withAlphaComponent(alphaScale))
                    grad?.draw(in: path, angle: 270)
                    NSColor.white.withAlphaComponent(0.40 * alphaScale).setFill()
                    NSBezierPath(roundedRect: NSRect(x: cx, y: barRect.minY, width: barW, height: 2), xRadius: 1, yRadius: 1).fill()
                } else {
                    self.downloadColor.withAlphaComponent(0.45 * alphaScale).setFill()
                    path.fill()
                }
            } else {
                self.downloadColor.withAlphaComponent(isDark ? 0.16 : 0.12).setFill()
                self.outerRoundedBarPath(rect: NSRect(x: cx, y: midY - 4.0, width: barW, height: 2.5), roundTop: false, radius: min(1.5, radius)).fill()
            }
            
            if !item.shortAxisLabel.isEmpty {
                let highlighted = (isSelected && hasSelection) || (!hasSelection && isHovered)
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: NSFont.monospacedDigitSystemFont(ofSize: 10, weight: highlighted ? .bold : .regular),
                    .foregroundColor: highlighted ? NSColor.labelColor : NSColor.secondaryLabelColor
                ]
                let sz = (item.shortAxisLabel as NSString).size(withAttributes: attrs)
                let lx = min(rect.maxX - sz.width, max(rect.minX, slotX + (slotStep - sz.width) / 2))
                (item.shortAxisLabel as NSString).draw(at: NSPoint(x: lx, y: 3), withAttributes: attrs)
            }
        }
        
        // Stitch Glass Selection Capsule across clicked / dragged bar(s)
        if let sel = self.selectedRange {
            let lo = max(0, min(count - 1, sel.lowerBound))
            let hi = max(lo, min(count - 1, sel.upperBound))
            let selX = rect.minX + CGFloat(lo) * slotStep + 1
            let selW = CGFloat(hi - lo + 1) * slotStep - 2
            let wrapsLabels = padded.contains(where: { !$0.shortAxisLabel.isEmpty })
            let selRect = NSRect(x: selX, y: wrapsLabels ? 1 : (rect.minY - 1), width: max(8, selW), height: wrapsLabels ? rect.maxY : (rect.height + 2))
            let pill = NSBezierPath(roundedRect: selRect, xRadius: 8, yRadius: 8)
            NSColor.white.withAlphaComponent(isDark ? 0.06 : 0.18).setFill()
            pill.fill()
            StitchPalette.downloadBlue.withAlphaComponent(isDark ? 0.16 : 0.10).setFill()
            pill.fill()
            NSColor.white.withAlphaComponent(isDark ? 0.34 : 0.65).setStroke()
            pill.lineWidth = 1.25
            pill.stroke()
        }
        
        // Floating Liquid Glass Peak Pills (`2.87 GB SENT`, `811.4 MB RECV`)
        if self.showPeakPills {
            let source = hasSelection ? Array(padded[max(0, self.selectedRange!.lowerBound)...min(padded.count - 1, self.selectedRange!.upperBound)]) : padded
            let peakUp = source.map { $0.upload }.max() ?? 0
            let peakDown = source.map { $0.download }.max() ?? 0
            if peakUp > 0 {
                self.drawMonitorPeakPill(
                    value: formattedTraffic(peakUp),
                    tag: localizedString("sent").uppercased(),
                    dotColor: self.uploadColor,
                    bg: self.uploadColor.withAlphaComponent(isDark ? 0.16 : 0.12),
                    border: self.uploadColor.withAlphaComponent(0.32),
                    tagColor: self.uploadColor,
                    origin: NSPoint(x: rect.minX + 2, y: rect.maxY - 21)
                )
            }
            if peakDown > 0 {
                self.drawMonitorPeakPill(
                    value: formattedTraffic(peakDown),
                    tag: "RECV",
                    dotColor: StitchPalette.downloadSoftBlue,
                    bg: self.downloadColor.withAlphaComponent(isDark ? 0.14 : 0.10),
                    border: self.downloadColor.withAlphaComponent(0.28),
                    tagColor: StitchPalette.downloadSoftBlue,
                    origin: NSPoint(x: rect.minX + 2, y: rect.minY + 3)
                )
            }
        }
        
        self.drawFallbackAxisLabels(rect: rect, padded: padded)
    }
    
    private func drawFallbackAxisLabels(rect: NSRect, padded: [BarItem]) {
        guard !padded.contains(where: { !$0.shortAxisLabel.isEmpty }) else { return }
        let axisAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 10, weight: .medium),
            .foregroundColor: NSColor.secondaryLabelColor
        ]
        if let leftText = self.leftAxisText {
            (leftText as NSString).draw(at: NSPoint(x: rect.minX, y: 2), withAttributes: axisAttrs)
        }
        if let rightText = self.rightAxisText {
            let size = (rightText as NSString).size(withAttributes: axisAttrs)
            (rightText as NSString).draw(at: NSPoint(x: rect.maxX - size.width, y: 2), withAttributes: axisAttrs)
        }
    }
    
    private func drawPopoverPeakBadge(text: String, bg: NSColor, border: NSColor, textColor: NSColor, origin: NSPoint) {
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 10, weight: .bold),
            .foregroundColor: textColor
        ]
        let sz = (text as NSString).size(withAttributes: attrs)
        let pillRect = NSRect(x: origin.x, y: origin.y, width: sz.width + 14, height: 17)
        let path = NSBezierPath(roundedRect: pillRect, xRadius: 5, yRadius: 5)
        bg.setFill()
        path.fill()
        border.setStroke()
        path.lineWidth = 0.85
        path.stroke()
        (text as NSString).draw(at: NSPoint(x: origin.x + 7, y: origin.y + (17 - sz.height) / 2), withAttributes: attrs)
    }
    
    private func drawMonitorPeakPill(value: String, tag: String, dotColor: NSColor, bg: NSColor, border: NSColor, tagColor: NSColor, origin: NSPoint) {
        let valAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 10, weight: .semibold),
            .foregroundColor: NSColor.labelColor
        ]
        let tagAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 9, weight: .bold),
            .foregroundColor: tagColor
        ]
        let vSz = (value as NSString).size(withAttributes: valAttrs)
        let tSz = (tag as NSString).size(withAttributes: tagAttrs)
        let width = 8 + 6 + 5 + vSz.width + 4 + tSz.width + 8
        let height: CGFloat = 18
        let pillRect = NSRect(x: origin.x, y: origin.y, width: width, height: height)
        let path = NSBezierPath(roundedRect: pillRect, xRadius: height / 2, yRadius: height / 2)
        bg.setFill()
        path.fill()
        border.setStroke()
        path.lineWidth = 0.85
        path.stroke()
        
        dotColor.setFill()
        NSBezierPath(ovalIn: NSRect(x: origin.x + 7, y: origin.y + (height - 5) / 2, width: 5, height: 5)).fill()
        (value as NSString).draw(at: NSPoint(x: origin.x + 16, y: origin.y + (height - vSz.height) / 2), withAttributes: valAttrs)
        (tag as NSString).draw(at: NSPoint(x: origin.x + 16 + vSz.width + 4, y: origin.y + (height - tSz.height) / 2), withAttributes: tagAttrs)
    }
    
    private func outerRoundedBarPath(rect: NSRect, roundTop: Bool, radius: CGFloat) -> NSBezierPath {
        let r = min(radius, min(rect.width / 2, rect.height))
        guard r > 0.5 else { return NSBezierPath(rect: rect) }
        let path = NSBezierPath()
        if roundTop {
            path.move(to: NSPoint(x: rect.minX, y: rect.minY))
            path.line(to: NSPoint(x: rect.minX, y: rect.maxY - r))
            path.appendArc(withCenter: NSPoint(x: rect.minX + r, y: rect.maxY - r), radius: r, startAngle: 180, endAngle: 90, clockwise: true)
            path.line(to: NSPoint(x: rect.maxX - r, y: rect.maxY))
            path.appendArc(withCenter: NSPoint(x: rect.maxX - r, y: rect.maxY - r), radius: r, startAngle: 90, endAngle: 0, clockwise: true)
            path.line(to: NSPoint(x: rect.maxX, y: rect.minY))
        } else {
            path.move(to: NSPoint(x: rect.minX, y: rect.maxY))
            path.line(to: NSPoint(x: rect.minX, y: rect.minY + r))
            path.appendArc(withCenter: NSPoint(x: rect.minX + r, y: rect.minY + r), radius: r, startAngle: 180, endAngle: 270, clockwise: false)
            path.line(to: NSPoint(x: rect.maxX - r, y: rect.minY))
            path.appendArc(withCenter: NSPoint(x: rect.maxX - r, y: rect.minY + r), radius: r, startAngle: 270, endAngle: 360, clockwise: false)
            path.line(to: NSPoint(x: rect.maxX, y: rect.maxY))
        }
        path.close()
        return path
    }
}

// MARK: - 5-Bar Spark Equalizer (Stitch Activity Indicator)

internal class MiniTrafficMeterView: NSView {
    private var samples: [App_Network_TrafficSample] = []
    private var uploadColor: NSColor
    private var downloadColor: NSColor
    private var amberAccent: Bool = false
    private let columns = 5
    
    public init(uploadColor: NSColor, downloadColor: NSColor) {
        self.uploadColor = uploadColor
        self.downloadColor = downloadColor
        super.init(frame: .zero)
        self.translatesAutoresizingMaskIntoConstraints = false
        self.widthAnchor.constraint(equalToConstant: 21).isActive = true
        self.heightAnchor.constraint(equalToConstant: 14).isActive = true
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    public func update(samples: [App_Network_TrafficSample], uploadColor: NSColor, downloadColor: NSColor, amberAccent: Bool = false) {
        self.samples = Array(samples.suffix(self.columns))
        self.uploadColor = uploadColor
        self.downloadColor = downloadColor
        self.amberAccent = amberAccent
        self.needsDisplay = true
    }
    
    public override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        self.effectiveAppearance.performAsCurrentDrawingAppearance {
            let colW: CGFloat = 2.5
            let gap: CGFloat = 2.0
            let maxH = self.bounds.height - 2
            let baseHeights: [CGFloat] = [0.42, 0.72, 0.50, 0.88, 0.36]
            
            let padCount = max(0, self.columns - self.samples.count)
            let padded = Array(repeating: App_Network_TrafficSample(), count: padCount) + self.samples
            
            for i in 0..<self.columns {
                let x = CGFloat(i) * (colW + gap)
                let s = padded[i]
                let total = s.upload + s.download
                
                let barColor: NSColor
                let h: CGFloat
                if self.amberAccent {
                    barColor = StitchPalette.amber.withAlphaComponent(total > 0 ? 0.95 : 0.72)
                    let norm = total > 0 ? min(1.0, log10(Double(total) + 1) / 6.5) : baseHeights[i]
                    h = max(3.5, maxH * CGFloat(norm))
                } else if total > 0 {
                    let norm = min(1.0, log10(Double(total) + 1) / 6.5)
                    h = max(4.0, maxH * CGFloat(norm))
                    barColor = (s.upload >= s.download ? self.uploadColor : StitchPalette.downloadCyan).withAlphaComponent(0.92)
                } else {
                    barColor = NSColor.labelColor.withAlphaComponent(0.24)
                    h = max(3.5, maxH * baseHeights[i] * 0.65)
                }
                
                let y = (self.bounds.height - h) / 2
                barColor.setFill()
                NSBezierPath(roundedRect: NSRect(x: x, y: y, width: colW, height: h), xRadius: colW / 2, yRadius: colW / 2).fill()
            }
        }
    }
}

// MARK: - Horizontal Stacked Usage Bar

internal class ProportionalBarView: NSView {
    private var uploadRatio: CGFloat = 0
    private var downloadRatio: CGFloat = 0
    private var uploadColor: NSColor
    private var downloadColor: NSColor
    
    public init(uploadColor: NSColor, downloadColor: NSColor) {
        self.uploadColor = uploadColor
        self.downloadColor = downloadColor
        super.init(frame: .zero)
        self.translatesAutoresizingMaskIntoConstraints = false
        self.widthAnchor.constraint(equalToConstant: 74).isActive = true
        self.heightAnchor.constraint(equalToConstant: 8).isActive = true
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    public func update(upload: Int64, download: Int64, maxTotal: Int64, uploadColor: NSColor, downloadColor: NSColor) {
        self.uploadColor = uploadColor
        self.downloadColor = downloadColor
        guard maxTotal > 0 else {
            self.uploadRatio = 0
            self.downloadRatio = 0
            self.needsDisplay = true
            return
        }
        self.uploadRatio = min(1, max(0, CGFloat(upload) / CGFloat(maxTotal)))
        self.downloadRatio = min(1 - self.uploadRatio, max(0, CGFloat(download) / CGFloat(maxTotal)))
        self.needsDisplay = true
    }
    
    public override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        let h = self.bounds.height
        let radius = h / 2
        
        NSColor.labelColor.withAlphaComponent(0.09).setFill()
        NSBezierPath(roundedRect: self.bounds, xRadius: radius, yRadius: radius).fill()
        
        let ulW = self.bounds.width * self.uploadRatio
        let dlW = self.bounds.width * self.downloadRatio
        let totalW = ulW + dlW
        guard totalW > 0.5 else { return }
        
        NSGraphicsContext.saveGraphicsState()
        NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: max(h, totalW), height: h), xRadius: radius, yRadius: radius).addClip()
        if ulW > 0 {
            self.uploadColor.withAlphaComponent(0.92).setFill()
            NSRect(x: 0, y: 0, width: max(2, ulW), height: h).fill()
        }
        if dlW > 0 {
            self.downloadColor.withAlphaComponent(0.92).setFill()
            NSRect(x: ulW, y: 0, width: max(2, dlW), height: h).fill()
        }
        NSGraphicsContext.restoreGraphicsState()
    }
}

// MARK: - Popup Compact Row (Stitch Popover App Row)

internal class PopupAppRowView: NSView {
    private let iconView = NSImageView()
    private let nameField = NSTextField(labelWithString: "")
    private let meterView: MiniTrafficMeterView
    private let usageField = NSTextField(labelWithString: "")
    
    private var aggregate: App_Network_Aggregate?
    private var hovered: Bool = false
    public var onClick: ((App_Network_Aggregate) -> Void)?
    
    public override var wantsUpdateLayer: Bool { true }
    public override var mouseDownCanMoveWindow: Bool { false }
    
    public init(uploadColor: NSColor, downloadColor: NSColor) {
        self.meterView = MiniTrafficMeterView(uploadColor: uploadColor, downloadColor: downloadColor)
        super.init(frame: .zero)
        
        self.wantsLayer = true
        self.layer?.cornerRadius = 9
        self.translatesAutoresizingMaskIntoConstraints = false
        
        self.iconView.translatesAutoresizingMaskIntoConstraints = false
        self.iconView.imageScaling = .scaleProportionallyUpOrDown
        self.iconView.wantsLayer = true
        self.iconView.layer?.cornerRadius = 4
        self.iconView.layer?.masksToBounds = true
        
        self.nameField.font = .systemFont(ofSize: 12, weight: .medium)
        self.nameField.textColor = .labelColor
        self.nameField.lineBreakMode = .byTruncatingTail
        self.nameField.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        
        self.usageField.font = .monospacedDigitSystemFont(ofSize: 11.5, weight: .medium)
        self.usageField.textColor = .secondaryLabelColor
        self.usageField.alignment = .right
        self.usageField.setContentHuggingPriority(.required, for: .horizontal)
        self.usageField.setContentCompressionResistancePriority(.required, for: .horizontal)
        
        [self.iconView, self.nameField, self.meterView, self.usageField].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            self.addSubview($0)
        }
        
        NSLayoutConstraint.activate([
            self.heightAnchor.constraint(equalToConstant: 27),
            self.iconView.leadingAnchor.constraint(equalTo: self.leadingAnchor, constant: 8),
            self.iconView.centerYAnchor.constraint(equalTo: self.centerYAnchor),
            self.iconView.widthAnchor.constraint(equalToConstant: 18),
            self.iconView.heightAnchor.constraint(equalToConstant: 18),
            
            self.nameField.leadingAnchor.constraint(equalTo: self.iconView.trailingAnchor, constant: 8),
            self.nameField.centerYAnchor.constraint(equalTo: self.centerYAnchor),
            self.nameField.trailingAnchor.constraint(lessThanOrEqualTo: self.meterView.leadingAnchor, constant: -8),
            
            self.meterView.centerYAnchor.constraint(equalTo: self.centerYAnchor),
            self.meterView.trailingAnchor.constraint(equalTo: self.usageField.leadingAnchor, constant: -10),
            
            self.usageField.trailingAnchor.constraint(equalTo: self.trailingAnchor, constant: -8),
            self.usageField.centerYAnchor.constraint(equalTo: self.centerYAnchor),
            self.usageField.widthAnchor.constraint(greaterThanOrEqualToConstant: 56)
        ])
        
        self.addTrackingArea(NSTrackingArea(
            rect: .zero,
            options: [.activeAlways, .mouseEnteredAndExited, .inVisibleRect],
            owner: self,
            userInfo: nil
        ))
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    public func configure(with item: App_Network_Aggregate, uploadColor: NSColor, downloadColor: NSColor, showBar: Bool) {
        self.aggregate = item
        self.iconView.image = item.icon
        self.iconView.alphaValue = item.record.isDeleted ? 0.55 : 1.0
        
        self.nameField.stringValue = item.record.name
        self.nameField.textColor = item.record.isDeleted ? .secondaryLabelColor : .labelColor
        
        self.meterView.isHidden = !showBar
        self.meterView.update(samples: item.recentSamples, uploadColor: uploadColor, downloadColor: downloadColor)
        
        self.usageField.stringValue = formattedTraffic(item.rangeTotal)
        self.usageField.textColor = self.hovered ? .labelColor : .secondaryLabelColor
        
        let rel = sharedRelativeFormatter.localizedString(for: item.record.lastSeen, relativeTo: Date())
        let status = item.record.isDeleted ? " [\(localizedString("Deleted"))]" : ""
        self.toolTip = "\(item.record.name)\(status)\n↓ \(formattedTraffic(item.rangeDownload))  ↑ \(formattedTraffic(item.rangeUpload))\n\(localizedString("Last used")): \(rel)"
    }
    
    public override func updateLayer() {
        self.effectiveAppearance.performAsCurrentDrawingAppearance {
            self.layer?.backgroundColor = self.hovered ? NSColor.labelColor.withAlphaComponent(0.08).cgColor : NSColor.clear.cgColor
        }
    }
    
    public override func mouseEntered(with event: NSEvent) {
        self.hovered = true
        self.usageField.textColor = .labelColor
        self.needsDisplay = true
    }
    
    public override func mouseExited(with event: NSEvent) {
        self.hovered = false
        self.usageField.textColor = .secondaryLabelColor
        self.needsDisplay = true
    }
    
    public override func mouseDown(with event: NSEvent) {
        if let aggregate = self.aggregate {
            self.onClick?(aggregate)
        }
    }
}

// MARK: - Popup App Activity Section (Stitch Status Bar Popover)

internal class AppListView: NSStackView {
    private static let popupRanges: [NetworkTimeRange] = NetworkTimeRange.summaryRanges
    
    private let chartCard = LiquidGlassCard(cornerRadius: 14, surfaceStyle: .well)
    private let trafficChart: BidirectionalTrafficChartView
    private let rangePill = LiquidGlassCard(cornerRadius: 7, surfaceStyle: .pill)
    private let rangeButton = NSPopUpButton()
    private let scrollView = NSScrollView()
    private let rowsStack = NSStackView()
    private var rowsHeightConstraint: NSLayoutConstraint?
    private let emptyLabel = NSTextField(labelWithString: "")
    private let monitorCard = LiquidGlassCard(cornerRadius: 11, surfaceStyle: .pill)
    private let monitorButton = NSButton()
    private var rowViews: [PopupAppRowView] = []
    
    private var selectedRange: NetworkTimeRange
    private var downloadColor: NSColor
    private var uploadColor: NSColor
    private var base: DataSizeBase = .byte
    private var speedUnit: String = NetworkSpeedUnitAuto
    private var observers: [NSObjectProtocol] = []
    
    public var onSizeChanged: (() -> Void)?
    
    private var numberOfApps: Int {
        Store.shared.int(key: "Network_appUsageCount", defaultValue: 8)
    }
    private var showDeletedApps: Bool {
        Store.shared.bool(key: "Network_showDeletedApps", defaultValue: true)
    }
    private var showBandwidthBars: Bool {
        Store.shared.bool(key: "Network_showBandwidthBars", defaultValue: true)
    }
    
    public init(width: CGFloat, downloadColor: NSColor, uploadColor: NSColor) {
        let appRaw = Store.shared.string(key: "Network_appTimeRange", defaultValue: NetworkTimeRange.last24h.rawValue)
        let appRange = NetworkTimeRange(rawValue: appRaw)
        let initialSummary: NetworkTimeRange
        if let appRange, Self.popupRanges.contains(appRange) {
            initialSummary = appRange
            Store.shared.set(key: "Network_popupSummaryRange", value: appRange.rawValue)
        } else {
            let sumRaw = Store.shared.string(key: "Network_popupSummaryRange", defaultValue: NetworkTimeRange.last24h.rawValue)
            let loaded = NetworkTimeRange(rawValue: sumRaw) ?? .last24h
            initialSummary = Self.popupRanges.contains(loaded) ? loaded : .last24h
        }
        self.selectedRange = initialSummary
        self.downloadColor = StitchPalette.resolvedDownload(downloadColor)
        self.uploadColor = StitchPalette.resolvedUpload(uploadColor)
        self.trafficChart = BidirectionalTrafficChartView(
            slotCount: 58,
            uploadColor: self.uploadColor,
            downloadColor: self.downloadColor,
            showPeakPills: true,
            interactiveSelection: false,
            renderStyle: .needles
        )
        
        super.init(frame: NSRect(x: 0, y: 0, width: width, height: 0))
        
        self.orientation = .vertical
        self.alignment = .leading
        self.spacing = 8
        self.edgeInsets = NSEdgeInsets(top: 2, left: 4, bottom: 4, right: 4)
        
        // Stitch Live 5-minute vertical needle graph inside frosted well
        self.chartCard.translatesAutoresizingMaskIntoConstraints = false
        self.trafficChart.translatesAutoresizingMaskIntoConstraints = false
        self.chartCard.glassContentView.addSubview(self.trafficChart)
        NSLayoutConstraint.activate([
            self.trafficChart.leadingAnchor.constraint(equalTo: self.chartCard.glassContentView.leadingAnchor),
            self.trafficChart.trailingAnchor.constraint(equalTo: self.chartCard.glassContentView.trailingAnchor),
            self.trafficChart.topAnchor.constraint(equalTo: self.chartCard.glassContentView.topAnchor),
            self.trafficChart.bottomAnchor.constraint(equalTo: self.chartCard.glassContentView.bottomAnchor),
            self.chartCard.heightAnchor.constraint(equalToConstant: 108)
        ])
        self.addArrangedSubview(self.chartCard)
        self.chartCard.widthAnchor.constraint(equalTo: self.widthAnchor, constant: -8).isActive = true
        
        // Section header with Stitch glass pill dropdown
        self.rangeButton.bezelStyle = .inline
        self.rangeButton.isBordered = false
        self.rangeButton.controlSize = .small
        self.rangeButton.font = .systemFont(ofSize: 10.5, weight: .semibold)
        self.rangeButton.target = self
        self.rangeButton.action = #selector(self.rangeChanged(_:))
        self.rangeButton.toolTip = localizedString("Filter Recent Network Activity by time range")
        self.rangeButton.translatesAutoresizingMaskIntoConstraints = false
        for range in Self.popupRanges {
            let item = NSMenuItem(title: range.shortLabel, action: nil, keyEquivalent: "")
            item.representedObject = range.rawValue
            self.rangeButton.menu?.addItem(item)
        }
        if let idx = Self.popupRanges.firstIndex(of: self.selectedRange) {
            self.rangeButton.selectItem(at: idx)
        }
        
        self.rangePill.translatesAutoresizingMaskIntoConstraints = false
        self.rangePill.glassContentView.addSubview(self.rangeButton)
        NSLayoutConstraint.activate([
            self.rangeButton.leadingAnchor.constraint(equalTo: self.rangePill.glassContentView.leadingAnchor, constant: 6),
            self.rangeButton.trailingAnchor.constraint(equalTo: self.rangePill.glassContentView.trailingAnchor, constant: -4),
            self.rangeButton.topAnchor.constraint(equalTo: self.rangePill.glassContentView.topAnchor, constant: 1),
            self.rangeButton.bottomAnchor.constraint(equalTo: self.rangePill.glassContentView.bottomAnchor, constant: -1)
        ])
        
        let headerRow = NSStackView()
        headerRow.orientation = .horizontal
        headerRow.alignment = .centerY
        headerRow.edgeInsets = NSEdgeInsets(top: 2, left: 4, bottom: 0, right: 2)
        
        let headerTitle = NSTextField(labelWithString: localizedString("Recent Network Activity"))
        headerTitle.font = .systemFont(ofSize: 11.5, weight: .medium)
        headerTitle.textColor = .secondaryLabelColor
        
        headerRow.addArrangedSubview(headerTitle)
        headerRow.addArrangedSubview(NSView())
        headerRow.addArrangedSubview(self.rangePill)
        self.addArrangedSubview(headerRow)
        headerRow.widthAnchor.constraint(equalTo: self.widthAnchor, constant: -8).isActive = true
        
        // Clean borderless scrollable app rows directly over popup glass (matches Stitch screen4_popover)
        self.rowsStack.orientation = .vertical
        self.rowsStack.alignment = .leading
        self.rowsStack.spacing = 2
        self.rowsStack.edgeInsets = NSEdgeInsets(top: 0, left: 0, bottom: 0, right: 2)
        self.rowsStack.translatesAutoresizingMaskIntoConstraints = false
        
        let clipView = FlippedClipView()
        clipView.drawsBackground = false
        self.scrollView.contentView = clipView
        self.scrollView.documentView = self.rowsStack
        self.scrollView.hasVerticalScroller = true
        self.scrollView.autohidesScrollers = true
        self.scrollView.drawsBackground = false
        self.scrollView.translatesAutoresizingMaskIntoConstraints = false
        self.rowsHeightConstraint = self.scrollView.heightAnchor.constraint(equalToConstant: 28)
        self.rowsHeightConstraint?.isActive = true
        self.rowsStack.widthAnchor.constraint(equalTo: clipView.widthAnchor).isActive = true
        
        self.emptyLabel.stringValue = localizedString("Waiting for app network activity...")
        self.emptyLabel.font = .systemFont(ofSize: 11)
        self.emptyLabel.textColor = .tertiaryLabelColor
        self.emptyLabel.alignment = .center
        self.emptyLabel.isHidden = true
        self.rowsStack.addArrangedSubview(self.emptyLabel)
        self.emptyLabel.widthAnchor.constraint(equalTo: self.rowsStack.widthAnchor).isActive = true
        
        self.addArrangedSubview(self.scrollView)
        self.scrollView.widthAnchor.constraint(equalTo: self.widthAnchor, constant: -8).isActive = true
        
        // Full-width "Open Network Monitor..." Stitch glass pill button
        self.monitorCard.translatesAutoresizingMaskIntoConstraints = false
        self.monitorButton.title = localizedString("Open Network Monitor...")
        self.monitorButton.isBordered = false
        self.monitorButton.font = .systemFont(ofSize: 12, weight: .medium)
        self.monitorButton.target = self
        self.monitorButton.action = #selector(self.openMonitorClicked)
        self.monitorButton.translatesAutoresizingMaskIntoConstraints = false
        self.monitorCard.glassContentView.addSubview(self.monitorButton)
        NSLayoutConstraint.activate([
            self.monitorCard.heightAnchor.constraint(equalToConstant: 32),
            self.monitorButton.leadingAnchor.constraint(equalTo: self.monitorCard.glassContentView.leadingAnchor),
            self.monitorButton.trailingAnchor.constraint(equalTo: self.monitorCard.glassContentView.trailingAnchor),
            self.monitorButton.topAnchor.constraint(equalTo: self.monitorCard.glassContentView.topAnchor),
            self.monitorButton.bottomAnchor.constraint(equalTo: self.monitorCard.glassContentView.bottomAnchor)
        ])
        self.addArrangedSubview(self.monitorCard)
        self.monitorCard.widthAnchor.constraint(equalTo: self.widthAnchor, constant: -8).isActive = true
        
        self.observers.append(NotificationCenter.default.addObserver(forName: .appUsageMidnightReset, object: nil, queue: .main) { [weak self] _ in
            self?.reloadData()
        })
        self.observers.append(NotificationCenter.default.addObserver(forName: .appUsageUpdated, object: nil, queue: .main) { [weak self] _ in
            self?.reloadData()
        })
        self.observers.append(NotificationCenter.default.addObserver(forName: .appUsageRangeChanged, object: nil, queue: .main) { [weak self] _ in
            self?.reloadData()
        })
        
        self.reloadData()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    deinit {
        self.observers.forEach { NotificationCenter.default.removeObserver($0) }
    }
    
    public func updateAppearance(downloadColor: NSColor, uploadColor: NSColor, base: DataSizeBase, speedUnit: String) {
        self.downloadColor = StitchPalette.resolvedDownload(downloadColor)
        self.uploadColor = StitchPalette.resolvedUpload(uploadColor)
        self.base = base
        self.speedUnit = speedUnit
        self.reloadData()
    }
    
    public func reloadData() {
        let savedRaw = Store.shared.string(key: "Network_popupSummaryRange", defaultValue: NetworkTimeRange.last24h.rawValue)
        if let saved = NetworkTimeRange(rawValue: savedRaw), Self.popupRanges.contains(saved), saved != self.selectedRange {
            self.selectedRange = saved
            if let idx = Self.popupRanges.firstIndex(of: saved) {
                self.rangeButton.selectItem(at: idx)
            }
        }
        
        let range = self.selectedRange
        let includeDeleted = self.showDeletedApps
        let showBars = self.showBandwidthBars
        let limit = max(1, self.numberOfApps)
        
        // Stitch Status Bar Popover: dynamic 1m -> 2m -> 3m -> 4m -> 5m scrolling vertical needles ("1..5 minutes ago" ... "now")
        let maxMins = (range == .last1min) ? 1 : 5
        let dyn = AppUsageStore.shared.dynamicRecentWindowInfo(maxMinutes: maxMins)
        let samples = AppUsageStore.shared.getRecentGlobalNeedleSlots(count: dyn.needleSlotCount, windowSeconds: dyn.windowSeconds)
        let barItems = samples.map { BidirectionalTrafficChartView.BarItem(upload: $0.upload, download: $0.download) }
        self.trafficChart.update(
            items: barItems,
            slotCount: dyn.needleSlotCount,
            uploadColor: self.uploadColor,
            downloadColor: self.downloadColor,
            leftAxis: dyn.leftAxisLabel,
            rightAxis: localizedString("now"),
            preserveSelection: false
        )
        
        let allItems = AppUsageStore.shared.getUsage(range: range, offset: 0, includeDeleted: includeDeleted)
        let visibleItems = Array(allItems.prefix(limit))
        
        let previousCount = self.rowViews.count
        let previousEmpty = self.emptyLabel.isHidden
        
        self.emptyLabel.isHidden = !visibleItems.isEmpty
        
        while self.rowViews.count > visibleItems.count {
            let last = self.rowViews.removeLast()
            self.rowsStack.removeArrangedSubview(last)
            last.removeFromSuperview()
        }
        while self.rowViews.count < visibleItems.count {
            let row = PopupAppRowView(uploadColor: self.uploadColor, downloadColor: self.downloadColor)
            row.onClick = { [weak self] item in
                guard let self else { return }
                (self.window as? PopupWindow)?.dismissIfUnlocked()
                NetworkMonitorWindowController.shared.show(selectingBundleID: item.record.bundleID, range: self.selectedRange)
            }
            self.rowsStack.addArrangedSubview(row)
            row.widthAnchor.constraint(equalTo: self.rowsStack.widthAnchor).isActive = true
            self.rowViews.append(row)
        }
        
        for (idx, item) in visibleItems.enumerated() {
            self.rowViews[idx].configure(with: item, uploadColor: self.uploadColor, downloadColor: self.downloadColor, showBar: showBars)
        }
        
        let targetH: CGFloat = visibleItems.isEmpty ? 28 : min(188, CGFloat(visibleItems.count) * 29 - 2)
        if abs((self.rowsHeightConstraint?.constant ?? 0) - targetH) > 0.5 {
            self.rowsHeightConstraint?.constant = targetH
            self.onSizeChanged?()
        } else if previousCount != self.rowViews.count || previousEmpty != self.emptyLabel.isHidden {
            self.onSizeChanged?()
        }
    }
    
    @objc private func rangeChanged(_ sender: NSPopUpButton) {
        guard let raw = sender.selectedItem?.representedObject as? String,
              let range = NetworkTimeRange(rawValue: raw) else { return }
        self.selectedRange = range
        Store.shared.set(key: "Network_popupSummaryRange", value: range.rawValue)
        Store.shared.set(key: "Network_appTimeRange", value: range.rawValue)
        NotificationCenter.default.post(name: .appUsageRangeChanged, object: self)
        self.reloadData()
    }
    
    @objc private func openMonitorClicked() {
        (self.window as? PopupWindow)?.dismissIfUnlocked()
        NetworkMonitorWindowController.shared.show(selectingBundleID: nil, range: self.selectedRange)
    }
}

// MARK: - Stitch Liquid Glass Network Monitor View

internal class NetworkMonitorView: NSStackView, NSMenuDelegate {
    private enum FilterMode: Int {
        case all = 0
        case active = 1
        case deleted = 2
    }
    
    private let embeddedInPreview: Bool
    
    // Top Header + Toolbar
    private let headerCard = LiquidGlassCard(cornerRadius: 0, useNativeGlass: false, surfaceStyle: .header)
    private let searchField = NSSearchField()
    private let filterTabs = StitchSegmentedCapsule(
        primaryTitles: [localizedString("All"), localizedString("Active"), localizedString("Deleted")]
    )
    
    // Scrollable App List
    private let scrollView = NSScrollView()
    private let listStack = NSStackView()
    private let emptyLabel = NSTextField(labelWithString: "")
    private var rowViews: [MonitorAppRowView] = []
    
    // Stitch Analytics Card (`liquid-panel`)
    private let inspectorCard: LiquidGlassCard
    private let inspectorTitleField = NSTextField(labelWithString: "")
    private let inspectorMetaField = NSTextField(labelWithString: "")
    private let clearSelectionBtn = NSButton()
    private let rangeTabsControl = StitchSegmentedCapsule(
        primaryTitles: ["1m", "5m", "1h", "24h"],
        extendedTitles: ["1d", "7d", "1mo", "3mo", "6mo", "1y"],
        expandable: true
    )
    private let sentBadge = LiquidGlassCard(cornerRadius: 11, surfaceStyle: .pill)
    private let receivedBadge = LiquidGlassCard(cornerRadius: 11, surfaceStyle: .pill)
    private let sentCircleView = NSView()
    private let receivedCircleView = NSView()
    private let sentTitleLabel = NSTextField(labelWithString: "SENT")
    private let receivedTitleLabel = NSTextField(labelWithString: "RECEIVED")
    private let sentPillValue = NSTextField(labelWithString: "0 B")
    private let receivedPillValue = NSTextField(labelWithString: "0 B")
    private let chartWell = LiquidGlassCard(cornerRadius: 11, surfaceStyle: .well)
    private let timelineChart: BidirectionalTrafficChartView
    private let timestampDivider = NSView()
    private let hoverLabel = NSTextField(labelWithString: "")
    
    // Bottom Navigation Glass Bar
    private let navCard = LiquidGlassCard(cornerRadius: 0, useNativeGlass: false, surfaceStyle: .footer)
    private var prevPeriodBtn: StitchIconButton!
    private var zoomOutBtn: StitchIconButton!
    private let rangePillWrap = LiquidGlassCard(cornerRadius: 7, surfaceStyle: .pill)
    private let rangePopup = NSPopUpButton()
    private var zoomInBtn: StitchIconButton!
    private var nextPeriodBtn: StitchIconButton!
    private var nowPeriodBtn: StitchIconButton!
    
    // State
    private var selectedRange: NetworkTimeRange
    private var periodOffset: Int = 0
    private var selectedBundleID: String? = nil
    private var expandedBundleIDs: Set<String> = []
    private var draggedBarWindow: (start: Date, end: Date, count: Int, label: String)? = nil
    private var lastTimelineSnapshotDate: Date? = nil
    private var frozenChartDate: Date? = nil
    private var filterMode: FilterMode = .all
    private var searchQuery: String = ""
    
    private var downloadColor: NSColor
    private var uploadColor: NSColor
    private var observers: [NSObjectProtocol] = []
    
    private var showDeletedApps: Bool {
        Store.shared.bool(key: "Network_showDeletedApps", defaultValue: true)
    }
    private var showBandwidthBars: Bool {
        Store.shared.bool(key: "Network_showBandwidthBars", defaultValue: true)
    }
    
    public init(embeddedInPreview: Bool = false) {
        self.embeddedInPreview = embeddedInPreview
        let savedRaw = Store.shared.string(key: "Network_appTimeRange", defaultValue: NetworkTimeRange.last7d.rawValue)
        self.selectedRange = NetworkTimeRange(rawValue: savedRaw) ?? .last7d
        
        let rawDown = (SColor.fromString(Store.shared.string(key: "Network_downloadColor", defaultValue: SColor.secondBlue.key)).additional as? NSColor) ?? .systemBlue
        let rawUp = (SColor.fromString(Store.shared.string(key: "Network_uploadColor", defaultValue: SColor.secondRed.key)).additional as? NSColor) ?? .systemRed
        self.downloadColor = StitchPalette.resolvedDownload(rawDown)
        self.uploadColor = StitchPalette.resolvedUpload(rawUp)
        
        self.inspectorCard = LiquidGlassCard(cornerRadius: 13, clear: false, useNativeGlass: !embeddedInPreview, surfaceStyle: .panel)
        self.timelineChart = BidirectionalTrafficChartView(
            slotCount: 7,
            uploadColor: self.uploadColor,
            downloadColor: self.downloadColor,
            showPeakPills: true,
            interactiveSelection: true,
            renderStyle: .columns
        )
        
        super.init(frame: .zero)
        self.orientation = .vertical
        self.alignment = .leading
        self.spacing = 0
        self.edgeInsets = NSEdgeInsets(top: 0, left: 0, bottom: 0, right: 0)
        
        self.setupHeader()
        self.setupAppList()
        self.setupAnalyticsCard()
        self.setupBottomNavBar()
        
        self.observers.append(NotificationCenter.default.addObserver(forName: .appUsageMidnightReset, object: nil, queue: .main) { [weak self] _ in
            self?.reloadData()
        })
        self.observers.append(NotificationCenter.default.addObserver(forName: .appUsageUpdated, object: nil, queue: .main) { [weak self] _ in
            self?.reloadData(preserveChartSelection: true, isLiveTick: true)
        })
        self.observers.append(NotificationCenter.default.addObserver(forName: .appUsageRangeChanged, object: nil, queue: .main) { [weak self] note in
            guard let self else { return }
            if (note.object as? AnyObject) === self { return }
            let savedRaw = Store.shared.string(key: "Network_appTimeRange", defaultValue: NetworkTimeRange.last7d.rawValue)
            if let saved = NetworkTimeRange(rawValue: savedRaw), saved != self.selectedRange {
                self.selectedRange = saved
                self.periodOffset = 0
                self.draggedBarWindow = nil
                self.frozenChartDate = nil
                self.timelineChart.clearSelection()
                self.reloadData(preserveChartSelection: false)
            }
        })
        
        self.reloadData()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    deinit {
        self.observers.forEach { NotificationCenter.default.removeObserver($0) }
    }
    
    public func selectApp(_ bundleID: String?, range: NetworkTimeRange? = nil) {
        self.selectedBundleID = bundleID
        if let range {
            self.selectedRange = range
            Store.shared.set(key: "Network_appTimeRange", value: range.rawValue)
            if let idx = NetworkTimeRange.allCases.firstIndex(of: range) {
                self.rangePopup.selectItem(at: idx)
                self.rangeTabsControl.selectedIndex = idx
            }
        }
        self.periodOffset = 0
        self.draggedBarWindow = nil
        self.frozenChartDate = nil
        self.timelineChart.clearSelection()
        self.reloadData()
    }
    
    public func refreshColors() {
        let rawDown = (SColor.fromString(Store.shared.string(key: "Network_downloadColor", defaultValue: SColor.secondBlue.key)).additional as? NSColor) ?? .systemBlue
        let rawUp = (SColor.fromString(Store.shared.string(key: "Network_uploadColor", defaultValue: SColor.secondRed.key)).additional as? NSColor) ?? .systemRed
        self.downloadColor = StitchPalette.resolvedDownload(rawDown)
        self.uploadColor = StitchPalette.resolvedUpload(rawUp)
        self.styleMetricBadges()
        self.reloadData()
    }
    
    // MARK: - Setup Sections
    
    private func setupHeader() {
        self.headerCard.translatesAutoresizingMaskIntoConstraints = false
        let h: CGFloat = self.embeddedInPreview ? 38 : 44
        self.headerCard.heightAnchor.constraint(equalToConstant: h).isActive = true
        self.headerCard.setContentHuggingPriority(.required, for: .vertical)
        
        let bar = NSStackView()
        bar.orientation = .horizontal
        bar.alignment = .centerY
        bar.spacing = 8
        bar.edgeInsets = NSEdgeInsets(top: 0, left: self.embeddedInPreview ? 6 : 78, bottom: 0, right: 12)
        bar.translatesAutoresizingMaskIntoConstraints = false
        
        if !self.embeddedInPreview {
            let titleIcon = NSImageView()
            titleIcon.image = NSImage(systemSymbolName: "arrow.up.arrow.down", accessibilityDescription: nil)
            titleIcon.contentTintColor = StitchPalette.amberGlow
            titleIcon.translatesAutoresizingMaskIntoConstraints = false
            titleIcon.widthAnchor.constraint(equalToConstant: 14).isActive = true
            titleIcon.heightAnchor.constraint(equalToConstant: 14).isActive = true
            
            let titleLabel = NSTextField(labelWithString: localizedString("Network Monitor"))
            titleLabel.font = .systemFont(ofSize: 13, weight: .semibold)
            titleLabel.textColor = .labelColor
            titleLabel.setContentHuggingPriority(.required, for: .horizontal)
            
            bar.addArrangedSubview(titleIcon)
            bar.addArrangedSubview(titleLabel)
            bar.addArrangedSubview(NSView())
        }
        
        self.searchField.placeholderString = localizedString("Search")
        self.searchField.controlSize = .small
        self.searchField.target = self
        self.searchField.action = #selector(self.searchChanged)
        self.searchField.sendsSearchStringImmediately = true
        self.searchField.translatesAutoresizingMaskIntoConstraints = false
        self.searchField.widthAnchor.constraint(greaterThanOrEqualToConstant: self.embeddedInPreview ? 110 : 170).isActive = true
        self.searchField.widthAnchor.constraint(lessThanOrEqualToConstant: 210).isActive = true
        
        self.filterTabs.selectedIndex = 0
        self.filterTabs.onSelect = { [weak self] idx in
            self?.filterMode = FilterMode(rawValue: idx) ?? .all
            self?.reloadData(preserveChartSelection: true)
        }
        
        bar.addArrangedSubview(self.searchField)
        bar.addArrangedSubview(self.filterTabs)
        self.headerCard.glassContentView.addSubview(bar)
        
        NSLayoutConstraint.activate([
            bar.leadingAnchor.constraint(equalTo: self.headerCard.glassContentView.leadingAnchor),
            bar.trailingAnchor.constraint(equalTo: self.headerCard.glassContentView.trailingAnchor),
            bar.topAnchor.constraint(equalTo: self.headerCard.glassContentView.topAnchor),
            bar.bottomAnchor.constraint(equalTo: self.headerCard.glassContentView.bottomAnchor)
        ])
        
        self.addArrangedSubview(self.headerCard)
        self.headerCard.widthAnchor.constraint(equalTo: self.widthAnchor).isActive = true
    }
    
    private func setupAppList() {
        self.listStack.orientation = .vertical
        self.listStack.alignment = .leading
        self.listStack.spacing = 2
        self.listStack.edgeInsets = NSEdgeInsets(top: 6, left: 8, bottom: 6, right: 8)
        self.listStack.translatesAutoresizingMaskIntoConstraints = false
        
        let clipView = FlippedClipView()
        clipView.drawsBackground = false
        self.scrollView.contentView = clipView
        self.scrollView.documentView = self.listStack
        self.scrollView.hasVerticalScroller = true
        self.scrollView.autohidesScrollers = true
        self.scrollView.drawsBackground = false
        self.scrollView.translatesAutoresizingMaskIntoConstraints = false
        
        let minHeight: CGFloat = self.embeddedInPreview ? 190 : 230
        self.scrollView.heightAnchor.constraint(greaterThanOrEqualToConstant: minHeight).isActive = true
        self.scrollView.setContentHuggingPriority(.defaultLow, for: .vertical)
        self.scrollView.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        self.listStack.widthAnchor.constraint(equalTo: clipView.widthAnchor).isActive = true
        
        self.emptyLabel.stringValue = localizedString("No applications recorded in this window")
        self.emptyLabel.font = .systemFont(ofSize: 12)
        self.emptyLabel.textColor = .tertiaryLabelColor
        self.emptyLabel.alignment = .center
        self.emptyLabel.isHidden = true
        self.listStack.addArrangedSubview(self.emptyLabel)
        self.emptyLabel.widthAnchor.constraint(equalTo: self.listStack.widthAnchor, constant: -16).isActive = true
        
        self.addArrangedSubview(self.scrollView)
        self.scrollView.widthAnchor.constraint(equalTo: self.widthAnchor).isActive = true
    }
    
    private func setupAnalyticsCard() {
        let cardMargin: CGFloat = self.embeddedInPreview ? 6 : 12
        let outerWrap = NSView()
        outerWrap.translatesAutoresizingMaskIntoConstraints = false
        self.inspectorCard.translatesAutoresizingMaskIntoConstraints = false
        outerWrap.addSubview(self.inspectorCard)
        NSLayoutConstraint.activate([
            self.inspectorCard.leadingAnchor.constraint(equalTo: outerWrap.leadingAnchor, constant: cardMargin),
            self.inspectorCard.trailingAnchor.constraint(equalTo: outerWrap.trailingAnchor, constant: -cardMargin),
            self.inspectorCard.topAnchor.constraint(equalTo: outerWrap.topAnchor, constant: 4),
            self.inspectorCard.bottomAnchor.constraint(equalTo: outerWrap.bottomAnchor, constant: -cardMargin)
        ])
        
        let container = NSStackView()
        container.orientation = .vertical
        container.alignment = .leading
        container.spacing = 10
        container.edgeInsets = NSEdgeInsets(top: 10, left: 12, bottom: 12, right: 12)
        container.translatesAutoresizingMaskIntoConstraints = false
        
        // 1. Sub-header: Application title + counts on left, Stitch timeframe tabs on right
        let subHeader = NSStackView()
        subHeader.orientation = .horizontal
        subHeader.alignment = .centerY
        subHeader.spacing = 6
        
        self.inspectorTitleField.font = .systemFont(ofSize: 12, weight: .semibold)
        self.inspectorTitleField.textColor = .labelColor
        self.inspectorTitleField.setContentHuggingPriority(.required, for: .horizontal)
        
        self.inspectorMetaField.font = .systemFont(ofSize: 11.5)
        self.inspectorMetaField.textColor = .secondaryLabelColor
        self.inspectorMetaField.lineBreakMode = .byTruncatingTail
        
        self.clearSelectionBtn.title = localizedString("Show All")
        self.clearSelectionBtn.bezelStyle = .rounded
        self.clearSelectionBtn.controlSize = .mini
        self.clearSelectionBtn.target = self
        self.clearSelectionBtn.action = #selector(self.clearSelectionClicked)
        self.clearSelectionBtn.isHidden = true
        
        if let idx = NetworkTimeRange.allCases.firstIndex(of: self.selectedRange) {
            self.rangeTabsControl.selectedIndex = idx
        }
        self.rangeTabsControl.isExtendedExpanded = false
        self.rangeTabsControl.onSelect = { [weak self] idx in
            let all = NetworkTimeRange.allCases
            guard all.indices.contains(idx) else { return }
            self?.applyRange(all[idx])
        }
        
        subHeader.addArrangedSubview(self.inspectorTitleField)
        subHeader.addArrangedSubview(self.inspectorMetaField)
        subHeader.addArrangedSubview(self.clearSelectionBtn)
        subHeader.addArrangedSubview(NSView())
        subHeader.addArrangedSubview(self.rangeTabsControl)
        container.addArrangedSubview(subHeader)
        subHeader.widthAnchor.constraint(equalTo: container.widthAnchor, constant: -24).isActive = true
        
        // 2. Sent / Received Glass Gradient Badges
        let pillsRow = NSStackView()
        pillsRow.orientation = .horizontal
        pillsRow.distribution = .fillEqually
        pillsRow.spacing = 10
        
        self.configureBadge(
            card: self.sentBadge,
            circle: self.sentCircleView,
            symbol: "arrow.up",
            titleField: self.sentTitleLabel,
            valueField: self.sentPillValue
        )
        self.configureBadge(
            card: self.receivedBadge,
            circle: self.receivedCircleView,
            symbol: "arrow.down",
            titleField: self.receivedTitleLabel,
            valueField: self.receivedPillValue
        )
        self.styleMetricBadges()
        
        pillsRow.addArrangedSubview(self.sentBadge)
        pillsRow.addArrangedSubview(self.receivedBadge)
        container.addArrangedSubview(pillsRow)
        pillsRow.widthAnchor.constraint(equalTo: container.widthAnchor, constant: -24).isActive = true
        
        // 3. Chart Well containing Mirrored Histogram + Date Footer
        self.chartWell.translatesAutoresizingMaskIntoConstraints = false
        let wellStack = NSStackView()
        wellStack.orientation = .vertical
        wellStack.alignment = .leading
        wellStack.spacing = 6
        wellStack.edgeInsets = NSEdgeInsets(top: 8, left: 8, bottom: 8, right: 8)
        wellStack.translatesAutoresizingMaskIntoConstraints = false
        
        self.timelineChart.translatesAutoresizingMaskIntoConstraints = false
        self.timelineChart.heightAnchor.constraint(equalToConstant: self.embeddedInPreview ? 112 : 132).isActive = true
        self.timelineChart.onHoverSlot = { [weak self] item in
            guard let self else { return }
            if let item, !item.label.isEmpty {
                self.hoverLabel.stringValue = "\(item.label)   ↑ \(formattedTraffic(item.upload))   ↓ \(formattedTraffic(item.download))"
            } else {
                self.updateTimestampFooter()
            }
        }
        self.timelineChart.onSelectionChanged = { [weak self] range, slice in
            guard let self else { return }
            if let range, let first = slice.first, let last = slice.last {
                if self.frozenChartDate == nil {
                    self.frozenChartDate = self.lastTimelineSnapshotDate ?? Date()
                }
                let count = range.upperBound - range.lowerBound + 1
                let label = self.selectionTitle(count: count, first: first, last: last)
                self.draggedBarWindow = (start: first.startDate, end: last.endDate, count: count, label: label)
            } else {
                self.draggedBarWindow = nil
                self.frozenChartDate = nil
            }
            self.reloadData(preserveChartSelection: true)
        }
        wellStack.addArrangedSubview(self.timelineChart)
        self.timelineChart.widthAnchor.constraint(equalTo: wellStack.widthAnchor, constant: -16).isActive = true
        
        self.timestampDivider.wantsLayer = true
        self.timestampDivider.layer?.backgroundColor = NSColor.white.withAlphaComponent(0.06).cgColor
        self.timestampDivider.translatesAutoresizingMaskIntoConstraints = false
        self.timestampDivider.heightAnchor.constraint(equalToConstant: 0.75).isActive = true
        wellStack.addArrangedSubview(self.timestampDivider)
        self.timestampDivider.widthAnchor.constraint(equalTo: wellStack.widthAnchor, constant: -16).isActive = true
        
        self.hoverLabel.font = .monospacedDigitSystemFont(ofSize: 10.5, weight: .regular)
        self.hoverLabel.alignment = .center
        wellStack.addArrangedSubview(self.hoverLabel)
        self.hoverLabel.widthAnchor.constraint(equalTo: wellStack.widthAnchor, constant: -16).isActive = true
        
        self.chartWell.glassContentView.addSubview(wellStack)
        NSLayoutConstraint.activate([
            wellStack.leadingAnchor.constraint(equalTo: self.chartWell.glassContentView.leadingAnchor),
            wellStack.trailingAnchor.constraint(equalTo: self.chartWell.glassContentView.trailingAnchor),
            wellStack.topAnchor.constraint(equalTo: self.chartWell.glassContentView.topAnchor),
            wellStack.bottomAnchor.constraint(equalTo: self.chartWell.glassContentView.bottomAnchor)
        ])
        container.addArrangedSubview(self.chartWell)
        self.chartWell.widthAnchor.constraint(equalTo: container.widthAnchor, constant: -24).isActive = true
        
        self.inspectorCard.glassContentView.addSubview(container)
        NSLayoutConstraint.activate([
            container.leadingAnchor.constraint(equalTo: self.inspectorCard.glassContentView.leadingAnchor),
            container.trailingAnchor.constraint(equalTo: self.inspectorCard.glassContentView.trailingAnchor),
            container.topAnchor.constraint(equalTo: self.inspectorCard.glassContentView.topAnchor),
            container.bottomAnchor.constraint(equalTo: self.inspectorCard.glassContentView.bottomAnchor)
        ])
        
        outerWrap.setContentHuggingPriority(.required, for: .vertical)
        self.addArrangedSubview(outerWrap)
        outerWrap.widthAnchor.constraint(equalTo: self.widthAnchor).isActive = true
    }
    
    private func configureBadge(card: LiquidGlassCard, circle: NSView, symbol: String, titleField: NSTextField, valueField: NSTextField) {
        card.translatesAutoresizingMaskIntoConstraints = false
        card.heightAnchor.constraint(equalToConstant: 42).isActive = true
        
        circle.wantsLayer = true
        circle.layer?.cornerRadius = 11
        circle.layer?.borderWidth = 0.75
        circle.translatesAutoresizingMaskIntoConstraints = false
        
        let icon = NSImageView()
        icon.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
        icon.translatesAutoresizingMaskIntoConstraints = false
        circle.addSubview(icon)
        
        titleField.font = .systemFont(ofSize: 11.5, weight: .semibold)
        titleField.translatesAutoresizingMaskIntoConstraints = false
        
        valueField.font = .monospacedDigitSystemFont(ofSize: 16, weight: .bold)
        valueField.textColor = .labelColor
        valueField.alignment = .right
        valueField.translatesAutoresizingMaskIntoConstraints = false
        
        let content = card.glassContentView
        [circle, titleField, valueField].forEach { content.addSubview($0) }
        NSLayoutConstraint.activate([
            circle.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 12),
            circle.centerYAnchor.constraint(equalTo: content.centerYAnchor),
            circle.widthAnchor.constraint(equalToConstant: 22),
            circle.heightAnchor.constraint(equalToConstant: 22),
            
            icon.centerXAnchor.constraint(equalTo: circle.centerXAnchor),
            icon.centerYAnchor.constraint(equalTo: circle.centerYAnchor),
            icon.widthAnchor.constraint(equalToConstant: 11),
            icon.heightAnchor.constraint(equalToConstant: 11),
            
            titleField.leadingAnchor.constraint(equalTo: circle.trailingAnchor, constant: 9),
            titleField.centerYAnchor.constraint(equalTo: content.centerYAnchor),
            
            valueField.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -12),
            valueField.centerYAnchor.constraint(equalTo: content.centerYAnchor),
            valueField.leadingAnchor.constraint(greaterThanOrEqualTo: titleField.trailingAnchor, constant: 8)
        ])
    }
    
    private func styleMetricBadges() {
        self.sentBadge.layer?.backgroundColor = self.uploadColor.withAlphaComponent(0.13).cgColor
        self.sentBadge.layer?.borderColor = self.uploadColor.withAlphaComponent(0.28).cgColor
        self.sentCircleView.layer?.backgroundColor = self.uploadColor.withAlphaComponent(0.22).cgColor
        self.sentCircleView.layer?.borderColor = self.uploadColor.withAlphaComponent(0.38).cgColor
        (self.sentCircleView.subviews.first as? NSImageView)?.contentTintColor = StitchPalette.uploadTipPink
        self.sentTitleLabel.textColor = self.uploadColor
        
        self.receivedBadge.layer?.backgroundColor = self.downloadColor.withAlphaComponent(0.08).cgColor
        self.receivedBadge.layer?.borderColor = NSColor.white.withAlphaComponent(0.12).cgColor
        self.receivedCircleView.layer?.backgroundColor = self.downloadColor.withAlphaComponent(0.15).cgColor
        self.receivedCircleView.layer?.borderColor = self.downloadColor.withAlphaComponent(0.28).cgColor
        (self.receivedCircleView.subviews.first as? NSImageView)?.contentTintColor = StitchPalette.blueBadgeText
        self.receivedTitleLabel.textColor = StitchPalette.blueBadgeText
    }
    
    private func setupBottomNavBar() {
        self.navCard.translatesAutoresizingMaskIntoConstraints = false
        self.navCard.heightAnchor.constraint(equalToConstant: 40).isActive = true
        self.navCard.setContentHuggingPriority(.required, for: .vertical)
        
        let navBar = NSStackView()
        navBar.orientation = .horizontal
        navBar.alignment = .centerY
        navBar.spacing = 6
        navBar.edgeInsets = NSEdgeInsets(top: 0, left: 12, bottom: 0, right: 12)
        navBar.translatesAutoresizingMaskIntoConstraints = false
        
        self.prevPeriodBtn = StitchIconButton(symbol: "chevron.left", description: "Previous", target: self, action: #selector(self.prevClicked))
        self.zoomOutBtn = StitchIconButton(symbol: "minus.magnifyingglass", description: "Zoom Out", target: self, action: #selector(self.zoomOutClicked))
        
        self.rangePopup.bezelStyle = .inline
        self.rangePopup.isBordered = false
        self.rangePopup.controlSize = .small
        self.rangePopup.font = .systemFont(ofSize: 11.5, weight: .medium)
        self.rangePopup.target = self
        self.rangePopup.action = #selector(self.rangeChanged(_:))
        self.rangePopup.menu?.delegate = self
        self.rangePopup.translatesAutoresizingMaskIntoConstraints = false
        for range in NetworkTimeRange.allCases {
            let item = NSMenuItem(title: range.displayName, action: nil, keyEquivalent: "")
            item.representedObject = range.rawValue
            self.rangePopup.menu?.addItem(item)
        }
        if let idx = NetworkTimeRange.allCases.firstIndex(of: self.selectedRange) {
            self.rangePopup.selectItem(at: idx)
        }
        
        self.rangePillWrap.translatesAutoresizingMaskIntoConstraints = false
        self.rangePillWrap.glassContentView.addSubview(self.rangePopup)
        NSLayoutConstraint.activate([
            self.rangePopup.leadingAnchor.constraint(equalTo: self.rangePillWrap.glassContentView.leadingAnchor, constant: 10),
            self.rangePopup.trailingAnchor.constraint(equalTo: self.rangePillWrap.glassContentView.trailingAnchor, constant: -6),
            self.rangePopup.topAnchor.constraint(equalTo: self.rangePillWrap.glassContentView.topAnchor, constant: 2),
            self.rangePopup.bottomAnchor.constraint(equalTo: self.rangePillWrap.glassContentView.bottomAnchor, constant: -2)
        ])
        
        self.zoomInBtn = StitchIconButton(symbol: "plus.magnifyingglass", description: "Zoom In", target: self, action: #selector(self.zoomInClicked))
        self.nextPeriodBtn = StitchIconButton(symbol: "chevron.right", description: "Next", target: self, action: #selector(self.nextClicked))
        self.nowPeriodBtn = StitchIconButton(symbol: "chevron.right.2", description: "Now", target: self, action: #selector(self.nowClicked))
        self.nowPeriodBtn.toolTip = localizedString("Jump to current period")
        
        navBar.addArrangedSubview(self.prevPeriodBtn)
        navBar.addArrangedSubview(self.zoomOutBtn)
        navBar.addArrangedSubview(NSView())
        navBar.addArrangedSubview(self.rangePillWrap)
        navBar.addArrangedSubview(NSView())
        navBar.addArrangedSubview(self.zoomInBtn)
        navBar.addArrangedSubview(self.nextPeriodBtn)
        navBar.addArrangedSubview(self.nowPeriodBtn)
        self.navCard.glassContentView.addSubview(navBar)
        
        NSLayoutConstraint.activate([
            navBar.leadingAnchor.constraint(equalTo: self.navCard.glassContentView.leadingAnchor),
            navBar.trailingAnchor.constraint(equalTo: self.navCard.glassContentView.trailingAnchor),
            navBar.topAnchor.constraint(equalTo: self.navCard.glassContentView.topAnchor),
            navBar.bottomAnchor.constraint(equalTo: self.navCard.glassContentView.bottomAnchor)
        ])
        
        self.addArrangedSubview(self.navCard)
        self.navCard.widthAnchor.constraint(equalTo: self.widthAnchor).isActive = true
    }
    
    // MARK: - Reload & Render
    
    public func reloadData(preserveChartSelection: Bool = true, isLiveTick: Bool = false) {
        if isLiveTick && (self.draggedBarWindow != nil || self.timelineChart.isDraggingSelection) {
            return
        }
        let snapshotDate = self.frozenChartDate ?? Date()
        self.lastTimelineSnapshotDate = snapshotDate
        let includeDeleted = self.showDeletedApps
        
        let allItems: [App_Network_Aggregate]
        if let dragged = self.draggedBarWindow {
            let granularity: NetworkBucketGranularity
            switch self.selectedRange {
            case .last1min, .last5min:
                granularity = (self.periodOffset == 0) ? .samples : .minutes
            case .last1h:
                granularity = .minutes
            case .last24h, .last1d:
                granularity = (self.periodOffset >= -1) ? .minutes : .hours
            default:
                granularity = .hours
            }
            allItems = AppUsageStore.shared.getUsage(from: dragged.start, to: dragged.end, includeDeleted: includeDeleted, granularity: granularity)
        } else {
            allItems = AppUsageStore.shared.getUsage(range: self.selectedRange, offset: self.periodOffset, includeDeleted: includeDeleted)
        }
        
        let query = self.searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let filtered = allItems.filter { item in
            switch self.filterMode {
            case .all: break
            case .active:
                if item.liveTotal < 1024 { return false }
            case .deleted:
                if !item.record.isDeleted { return false }
            }
            if !query.isEmpty {
                return item.record.name.lowercased().contains(query) || item.record.bundleID.lowercased().contains(query)
            }
            return true
        }
        
        self.emptyLabel.isHidden = !filtered.isEmpty
        
        while self.rowViews.count > filtered.count {
            let last = self.rowViews.removeLast()
            self.listStack.removeArrangedSubview(last)
            last.removeFromSuperview()
        }
        while self.rowViews.count < filtered.count {
            let row = MonitorAppRowView(uploadColor: self.uploadColor, downloadColor: self.downloadColor)
            row.onSelect = { [weak self] bundleID in
                guard let self else { return }
                self.selectedBundleID = (self.selectedBundleID == bundleID) ? nil : bundleID
                self.reloadData(preserveChartSelection: true)
            }
            row.onToggleExpand = { [weak self] bundleID in
                guard let self else { return }
                if self.expandedBundleIDs.contains(bundleID) {
                    self.expandedBundleIDs.remove(bundleID)
                } else {
                    self.expandedBundleIDs.insert(bundleID)
                }
                self.reloadData(preserveChartSelection: true)
            }
            self.listStack.addArrangedSubview(row)
            row.widthAnchor.constraint(equalTo: self.listStack.widthAnchor, constant: -16).isActive = true
            self.rowViews.append(row)
        }
        
        let maxRowTotal = filtered.first?.rangeTotal ?? 0
        let showProportionalBars = (self.draggedBarWindow != nil) || (self.periodOffset != 0)
        
        for (idx, item) in filtered.enumerated() {
            let isSelected = (item.record.bundleID == self.selectedBundleID)
            let isExpanded = self.expandedBundleIDs.contains(item.record.bundleID)
            self.rowViews[idx].configure(
                with: item,
                maxTotal: maxRowTotal,
                selected: isSelected,
                expanded: isExpanded,
                showProportionalBar: showProportionalBars,
                uploadColor: self.uploadColor,
                downloadColor: self.downloadColor,
                showBar: self.showBandwidthBars
            )
        }
        
        // Update Inspector header & metric badges
        let selectedItem = self.selectedBundleID.flatMap { bid in allItems.first(where: { $0.record.bundleID == bid }) }
        let inspectedUpload: Int64
        let inspectedDownload: Int64
        if let selectedItem {
            inspectedUpload = selectedItem.rangeUpload
            inspectedDownload = selectedItem.rangeDownload
            let status = selectedItem.record.isDeleted ? localizedString("Deleted") : (selectedItem.liveTotal >= 1024 ? localizedString("Live") : localizedString("Installed"))
            let rel = sharedRelativeFormatter.localizedString(for: selectedItem.record.lastSeen, relativeTo: Date())
            self.inspectorTitleField.stringValue = selectedItem.record.name
            self.inspectorMetaField.stringValue = "· \(status) · \(localizedString("Last used")): \(rel)"
            self.clearSelectionBtn.isHidden = false
        } else {
            inspectedUpload = allItems.reduce(0) { $0 + $1.rangeUpload }
            inspectedDownload = allItems.reduce(0) { $0 + $1.rangeDownload }
            let deletedCount = allItems.filter { $0.record.isDeleted }.count
            self.inspectorTitleField.stringValue = self.draggedBarWindow?.label ?? localizedString("All Applications")
            self.inspectorMetaField.stringValue = deletedCount > 0
                ? "· \(allItems.count) apps (\(deletedCount) deleted)"
                : "· \(allItems.count) apps"
            self.clearSelectionBtn.isHidden = (self.selectedBundleID == nil && self.draggedBarWindow == nil)
        }
        
        self.sentPillValue.stringValue = formattedTraffic(inspectedUpload)
        self.receivedPillValue.stringValue = formattedTraffic(inspectedDownload)
        
        // Update Interactive Chart
        let slots = AppUsageStore.shared.getTimelineSlots(
            bundleID: self.selectedBundleID,
            range: self.selectedRange,
            offset: self.periodOffset,
            includeDeleted: includeDeleted,
            at: snapshotDate
        )
        let barItems = slots.map {
            BidirectionalTrafficChartView.BarItem(
                startDate: $0.startDate,
                endDate: $0.endDate,
                upload: $0.upload,
                download: $0.download,
                label: $0.label,
                shortAxisLabel: $0.shortAxisLabel
            )
        }
        self.timelineChart.update(
            items: barItems,
            slotCount: max(1, barItems.count),
            uploadColor: self.uploadColor,
            downloadColor: self.downloadColor,
            leftAxis: slots.first?.label,
            rightAxis: slots.last?.label,
            preserveSelection: preserveChartSelection
        )
        
        // Sync range controls without corrupting menu item titles
        for (i, r) in NetworkTimeRange.allCases.enumerated() {
            self.rangePopup.item(at: i)?.title = r.displayName
        }
        if let idx = NetworkTimeRange.allCases.firstIndex(of: self.selectedRange) {
            self.rangePopup.selectItem(at: idx)
            self.rangeTabsControl.selectedIndex = idx
        }
        if let dragged = self.draggedBarWindow {
            self.rangePopup.selectedItem?.title = dragged.label
        }
        
        self.updateTimestampFooter(at: snapshotDate)
        self.nextPeriodBtn.isEnabled = (self.periodOffset < 0)
        self.nowPeriodBtn.isEnabled = (self.periodOffset < 0)
        let allRanges = NetworkTimeRange.allCases
        if let idx = allRanges.firstIndex(of: self.selectedRange) {
            self.zoomInBtn.isEnabled = idx > 0
            self.zoomOutBtn.isEnabled = idx < allRanges.count - 1
        }
    }
    
    private func updateTimestampFooter(at snapshotDate: Date = Date()) {
        let resetNote = self.selectedRange.isRolling ? "(rolling)" : "(00:00 reset)"
        let fmt = (self.selectedRange == .last1min || self.selectedRange == .last5min)
            ? sharedDateTimeSecondsFormatter
            : sharedDateTimeFormatter
        let mainText: String
        if let dragged = self.draggedBarWindow {
            mainText = "\(fmt.string(from: dragged.start))  →  \(fmt.string(from: dragged.end))  "
        } else if self.selectedRange == .last5min && self.periodOffset == 0 {
            let dyn = AppUsageStore.shared.dynamicRecentWindowInfo(maxMinutes: 5, at: snapshotDate)
            mainText = "\(fmt.string(from: snapshotDate.addingTimeInterval(-dyn.windowSeconds)))  →  \(fmt.string(from: snapshotDate))  "
        } else {
            let w = self.selectedRange.dateWindow(offset: self.periodOffset, at: snapshotDate)
            mainText = "\(fmt.string(from: w.start))  →  \(fmt.string(from: w.end))  "
        }
        
        let attributed = NSMutableAttributedString(string: mainText, attributes: [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 10.5, weight: .regular),
            .foregroundColor: NSColor.secondaryLabelColor
        ])
        attributed.append(NSAttributedString(string: resetNote, attributes: [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 10.5, weight: .medium),
            .foregroundColor: StitchPalette.amberGlow
        ]))
        self.hoverLabel.attributedStringValue = attributed
    }
    
    public func menuNeedsUpdate(_ menu: NSMenu) {
        for (i, r) in NetworkTimeRange.allCases.enumerated() {
            menu.item(at: i)?.title = r.displayName
        }
    }
    
    private func selectionTitle(count: Int, first: BidirectionalTrafficChartView.BarItem, last: BidirectionalTrafficChartView.BarItem) -> String {
        switch self.selectedRange {
        case .last1min:
            return count == 1 ? first.label : "\(count * 2) \(localizedString("seconds"))"
        case .last5min:
            if count == 1 { return first.label }
            if self.periodOffset == 0 {
                let secs = max(1, Int(round(last.endDate.timeIntervalSince(first.startDate))))
                if secs >= 60 && secs % 60 == 0 {
                    return "\(secs / 60) \(localizedString("minutes"))"
                }
                return "\(secs) \(localizedString("seconds"))"
            }
            return "\(count) \(localizedString("minutes"))"
        case .last1h:
            return count == 1 ? first.label : "\(count) \(localizedString("minutes"))"
        case .last24h, .last1d:
            if count == 1 { return first.label }
            let endFmt = DateFormatter()
            endFmt.dateFormat = "HH:mm"
            return "\(count) \(localizedString("hours")) (\(first.label)–\(endFmt.string(from: last.endDate)))"
        case .last7d, .last1m:
            if count == 1 {
                let cal = Calendar.current
                if cal.isDateInToday(first.startDate) { return localizedString("Today") }
                if cal.isDateInYesterday(first.startDate) { return localizedString("Yesterday") }
                return first.label
            }
            return "\(count) \(localizedString("days"))"
        case .last3m, .last6m, .last1y:
            return count == 1 ? first.label : "\(first.label) – \(last.label)"
        }
    }
    
    // MARK: - Actions
    
    @objc private func searchChanged() {
        self.searchQuery = self.searchField.stringValue
        self.reloadData(preserveChartSelection: true)
    }
    
    @objc private func clearSelectionClicked() {
        self.selectedBundleID = nil
        self.draggedBarWindow = nil
        self.frozenChartDate = nil
        self.timelineChart.clearSelection()
        self.reloadData(preserveChartSelection: false)
    }
    
    @objc private func prevClicked() {
        self.periodOffset -= 1
        self.draggedBarWindow = nil
        self.frozenChartDate = nil
        self.reloadData(preserveChartSelection: false)
    }
    
    @objc private func nextClicked() {
        if self.periodOffset < 0 {
            self.periodOffset += 1
            self.draggedBarWindow = nil
            self.frozenChartDate = nil
            self.reloadData(preserveChartSelection: false)
        }
    }
    
    @objc private func nowClicked() {
        self.periodOffset = 0
        self.draggedBarWindow = nil
        self.frozenChartDate = nil
        self.reloadData(preserveChartSelection: false)
    }
    
    @objc private func zoomInClicked() {
        let all = NetworkTimeRange.allCases
        if let idx = all.firstIndex(of: self.selectedRange), idx > 0 {
            self.applyRange(all[idx - 1])
        }
    }
    
    @objc private func zoomOutClicked() {
        let all = NetworkTimeRange.allCases
        if let idx = all.firstIndex(of: self.selectedRange), idx < all.count - 1 {
            self.applyRange(all[idx + 1])
        }
    }
    
    @objc private func rangeChanged(_ sender: NSPopUpButton) {
        guard let raw = sender.selectedItem?.representedObject as? String,
              let range = NetworkTimeRange(rawValue: raw) else { return }
        self.applyRange(range)
    }
    
    private func applyRange(_ range: NetworkTimeRange) {
        self.selectedRange = range
        self.periodOffset = 0
        self.draggedBarWindow = nil
        self.frozenChartDate = nil
        Store.shared.set(key: "Network_appTimeRange", value: range.rawValue)
        if NetworkTimeRange.summaryRanges.contains(range) {
            Store.shared.set(key: "Network_popupSummaryRange", value: range.rawValue)
        }
        NotificationCenter.default.post(name: .appUsageRangeChanged, object: self)
        for (i, r) in NetworkTimeRange.allCases.enumerated() {
            self.rangePopup.item(at: i)?.title = r.displayName
        }
        if let idx = NetworkTimeRange.allCases.firstIndex(of: range) {
            self.rangePopup.selectItem(at: idx)
            self.rangeTabsControl.selectedIndex = idx
        }
        self.reloadData(preserveChartSelection: false)
    }
}

// MARK: - Stitch Monitor Row View (Warm Amber Expandable Card)

private class MonitorAppRowView: NSStackView {
    private let mainRow = NSView()
    private let chevronBtn = NSButton()
    private let iconView = NSImageView()
    private let nameField = NSTextField(labelWithString: "")
    private let rightBar: ProportionalBarView
    private let meterView: MiniTrafficMeterView
    private let totalField = NSTextField(labelWithString: "")
    
    private let detailsDrawer = NSView()
    private let detailsLabel = NSTextField(labelWithString: "")
    private let bottomDivider = NSView()
    
    private var bundleID: String = ""
    private var appURL: URL?
    private var isSelectedRow: Bool = false
    private var isExpandedRow: Bool = false
    private var hovered: Bool = false
    
    public var onSelect: ((String) -> Void)?
    public var onToggleExpand: ((String) -> Void)?
    
    public override var wantsUpdateLayer: Bool { true }
    public override var mouseDownCanMoveWindow: Bool { false }
    
    public init(uploadColor: NSColor, downloadColor: NSColor) {
        self.rightBar = ProportionalBarView(uploadColor: uploadColor, downloadColor: downloadColor)
        self.meterView = MiniTrafficMeterView(uploadColor: uploadColor, downloadColor: downloadColor)
        super.init(frame: .zero)
        
        self.orientation = .vertical
        self.alignment = .leading
        self.spacing = 0
        self.wantsLayer = true
        self.layer?.cornerRadius = 8
        self.translatesAutoresizingMaskIntoConstraints = false
        
        self.mainRow.translatesAutoresizingMaskIntoConstraints = false
        self.mainRow.heightAnchor.constraint(equalToConstant: 30).isActive = true
        self.addArrangedSubview(self.mainRow)
        self.mainRow.widthAnchor.constraint(equalTo: self.widthAnchor).isActive = true
        
        self.chevronBtn.bezelStyle = .inline
        self.chevronBtn.isBordered = false
        self.chevronBtn.image = NSImage(systemSymbolName: "chevron.right", accessibilityDescription: nil)
        self.chevronBtn.contentTintColor = .tertiaryLabelColor
        self.chevronBtn.target = self
        self.chevronBtn.action = #selector(self.chevronClicked)
        
        self.iconView.imageScaling = .scaleProportionallyUpOrDown
        self.iconView.wantsLayer = true
        self.iconView.layer?.cornerRadius = 4
        self.iconView.layer?.masksToBounds = true
        
        self.nameField.font = .systemFont(ofSize: 12, weight: .medium)
        self.nameField.lineBreakMode = .byTruncatingTail
        self.nameField.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        
        self.totalField.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        self.totalField.alignment = .right
        self.totalField.setContentHuggingPriority(.required, for: .horizontal)
        self.totalField.setContentCompressionResistancePriority(.required, for: .horizontal)
        
        [self.chevronBtn, self.iconView, self.nameField, self.rightBar, self.meterView, self.totalField].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            self.mainRow.addSubview($0)
        }
        
        NSLayoutConstraint.activate([
            self.chevronBtn.leadingAnchor.constraint(equalTo: self.mainRow.leadingAnchor, constant: 6),
            self.chevronBtn.centerYAnchor.constraint(equalTo: self.mainRow.centerYAnchor),
            self.chevronBtn.widthAnchor.constraint(equalToConstant: 16),
            self.chevronBtn.heightAnchor.constraint(equalToConstant: 18),
            
            self.iconView.leadingAnchor.constraint(equalTo: self.chevronBtn.trailingAnchor, constant: 6),
            self.iconView.centerYAnchor.constraint(equalTo: self.mainRow.centerYAnchor),
            self.iconView.widthAnchor.constraint(equalToConstant: 18),
            self.iconView.heightAnchor.constraint(equalToConstant: 18),
            
            self.nameField.leadingAnchor.constraint(equalTo: self.iconView.trailingAnchor, constant: 9),
            self.nameField.centerYAnchor.constraint(equalTo: self.mainRow.centerYAnchor),
            self.nameField.trailingAnchor.constraint(lessThanOrEqualTo: self.rightBar.leadingAnchor, constant: -10),
            
            self.rightBar.centerYAnchor.constraint(equalTo: self.mainRow.centerYAnchor),
            self.rightBar.trailingAnchor.constraint(equalTo: self.totalField.leadingAnchor, constant: -12),
            
            self.meterView.centerYAnchor.constraint(equalTo: self.mainRow.centerYAnchor),
            self.meterView.trailingAnchor.constraint(equalTo: self.totalField.leadingAnchor, constant: -12),
            
            self.totalField.centerYAnchor.constraint(equalTo: self.mainRow.centerYAnchor),
            self.totalField.trailingAnchor.constraint(equalTo: self.mainRow.trailingAnchor, constant: -10),
            self.totalField.widthAnchor.constraint(greaterThanOrEqualToConstant: 62)
        ])
        
        // Stitch warm amber expanded sub-details row (`Last used • ↑ sent • ↓ recv • status`)
        self.detailsDrawer.translatesAutoresizingMaskIntoConstraints = false
        self.detailsDrawer.heightAnchor.constraint(equalToConstant: 24).isActive = true
        self.detailsDrawer.isHidden = true
        self.detailsLabel.lineBreakMode = .byTruncatingMiddle
        self.detailsLabel.translatesAutoresizingMaskIntoConstraints = false
        self.detailsDrawer.addSubview(self.detailsLabel)
        NSLayoutConstraint.activate([
            self.detailsLabel.leadingAnchor.constraint(equalTo: self.detailsDrawer.leadingAnchor, constant: 54),
            self.detailsLabel.trailingAnchor.constraint(equalTo: self.detailsDrawer.trailingAnchor, constant: -10),
            self.detailsLabel.centerYAnchor.constraint(equalTo: self.detailsDrawer.centerYAnchor, constant: -2)
        ])
        self.addArrangedSubview(self.detailsDrawer)
        self.detailsDrawer.widthAnchor.constraint(equalTo: self.widthAnchor).isActive = true
        
        self.bottomDivider.wantsLayer = true
        self.bottomDivider.layer?.backgroundColor = NSColor.white.withAlphaComponent(0.035).cgColor
        self.bottomDivider.translatesAutoresizingMaskIntoConstraints = false
        self.bottomDivider.heightAnchor.constraint(equalToConstant: 0.75).isActive = true
        self.addArrangedSubview(self.bottomDivider)
        self.bottomDivider.widthAnchor.constraint(equalTo: self.widthAnchor).isActive = true
        
        self.addTrackingArea(NSTrackingArea(
            rect: .zero,
            options: [.activeAlways, .mouseEnteredAndExited, .inVisibleRect],
            owner: self,
            userInfo: nil
        ))
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    public func configure(
        with item: App_Network_Aggregate,
        maxTotal: Int64,
        selected: Bool,
        expanded: Bool,
        showProportionalBar: Bool,
        uploadColor: NSColor,
        downloadColor: NSColor,
        showBar: Bool
    ) {
        self.bundleID = item.record.bundleID
        self.isSelectedRow = selected
        self.isExpandedRow = expanded
        self.appURL = (item.record.bundleID.hasPrefix("pid.") || item.record.bundleID == "apple.system.macos")
            ? nil
            : NSWorkspace.shared.urlForApplication(withBundleIdentifier: item.record.bundleID)
        
        self.chevronBtn.image = NSImage(systemSymbolName: expanded ? "chevron.down" : "chevron.right", accessibilityDescription: nil)
        self.chevronBtn.contentTintColor = expanded ? StitchPalette.amber : (selected ? .white : .tertiaryLabelColor)
        
        self.iconView.image = item.icon
        self.iconView.alphaValue = item.record.isDeleted ? 0.58 : 1.0
        
        self.nameField.stringValue = item.record.name
        self.nameField.font = .systemFont(ofSize: 12, weight: expanded ? .semibold : .medium)
        self.nameField.textColor = selected ? .white : (item.record.isDeleted && !expanded ? .secondaryLabelColor : .labelColor)
        
        self.rightBar.isHidden = !showBar || !showProportionalBar
        self.meterView.isHidden = !showBar || showProportionalBar
        
        self.rightBar.update(
            upload: item.rangeUpload,
            download: item.rangeDownload,
            maxTotal: maxTotal,
            uploadColor: selected ? NSColor.white.withAlphaComponent(0.78) : uploadColor,
            downloadColor: selected ? NSColor.white : downloadColor
        )
        self.meterView.update(
            samples: item.recentSamples,
            uploadColor: selected ? .white : uploadColor,
            downloadColor: selected ? .white : downloadColor,
            amberAccent: expanded && !selected
        )
        
        self.totalField.stringValue = formattedTraffic(item.rangeTotal)
        self.totalField.font = .monospacedDigitSystemFont(ofSize: 12, weight: expanded ? .semibold : .medium)
        self.totalField.textColor = selected ? .white : (expanded ? StitchPalette.amberText : .secondaryLabelColor)
        
        self.detailsDrawer.isHidden = !expanded
        self.bottomDivider.isHidden = expanded
        if expanded {
            let rel = sharedRelativeFormatter.localizedString(for: item.record.lastSeen, relativeTo: Date())
            let status = item.record.isDeleted ? localizedString("Deleted (data preserved)") : localizedString("Installed")
            let baseColor: NSColor = selected ? NSColor.white.withAlphaComponent(0.9) : NSColor.secondaryLabelColor
            let attr = NSMutableAttributedString(string: "\(localizedString("Last used")): \(rel)   •   ", attributes: [
                .font: NSFont.systemFont(ofSize: 11),
                .foregroundColor: baseColor
            ])
            attr.append(NSAttributedString(string: "↑ \(formattedTraffic(item.rangeUpload))", attributes: [
                .font: NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .medium),
                .foregroundColor: selected ? NSColor.white : uploadColor
            ]))
            attr.append(NSAttributedString(string: "   •   ", attributes: [
                .font: NSFont.systemFont(ofSize: 11),
                .foregroundColor: baseColor
            ]))
            attr.append(NSAttributedString(string: "↓ \(formattedTraffic(item.rangeDownload))", attributes: [
                .font: NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .medium),
                .foregroundColor: selected ? NSColor.white : StitchPalette.downloadSoftBlue
            ]))
            attr.append(NSAttributedString(string: "   •   \(status)", attributes: [
                .font: item.record.isDeleted ? NSFont.systemFont(ofSize: 11) : NSFont.systemFont(ofSize: 11),
                .foregroundColor: baseColor
            ]))
            self.detailsLabel.attributedStringValue = attr
        }
        
        self.needsDisplay = true
    }
    
    public override func updateLayer() {
        self.effectiveAppearance.performAsCurrentDrawingAppearance {
            if self.isSelectedRow {
                self.layer?.backgroundColor = StitchPalette.activeBlueBottom.withAlphaComponent(0.75).cgColor
                self.layer?.borderWidth = 0.75
                self.layer?.borderColor = NSColor.white.withAlphaComponent(0.28).cgColor
            } else if self.isExpandedRow {
                self.layer?.backgroundColor = StitchPalette.amber.withAlphaComponent(0.09).cgColor
                self.layer?.borderWidth = 0.75
                self.layer?.borderColor = StitchPalette.amber.withAlphaComponent(0.26).cgColor
            } else if self.hovered {
                self.layer?.backgroundColor = NSColor.labelColor.withAlphaComponent(0.05).cgColor
                self.layer?.borderWidth = 0
            } else {
                self.layer?.backgroundColor = NSColor.clear.cgColor
                self.layer?.borderWidth = 0
            }
        }
    }
    
    public override func mouseEntered(with event: NSEvent) {
        self.hovered = true
        self.needsDisplay = true
    }
    
    public override func mouseExited(with event: NSEvent) {
        self.hovered = false
        self.needsDisplay = true
    }
    
    public override func mouseDown(with event: NSEvent) {
        self.onSelect?(self.bundleID)
    }
    
    @objc private func chevronClicked() {
        self.onToggleExpand?(self.bundleID)
    }
    
    public override func menu(for event: NSEvent) -> NSMenu? {
        guard let url = self.appURL else { return nil }
        let menu = NSMenu()
        let reveal = NSMenuItem(title: localizedString("Reveal in Finder"), action: #selector(self.revealClicked), keyEquivalent: "")
        reveal.target = self
        reveal.representedObject = url
        menu.addItem(reveal)
        return menu
    }
    
    @objc private func revealClicked(_ sender: NSMenuItem) {
        if let url = sender.representedObject as? URL {
            NSWorkspace.shared.activateFileViewerSelecting([url])
        }
    }
}

private class FlippedClipView: NSClipView {
    override var isFlipped: Bool { true }
}

// MARK: - Standalone Stitch Obsidian Liquid Glass Window Controller

private class StitchWindowBackdropView: NSVisualEffectView {
    override var wantsUpdateLayer: Bool { true }
    
    override func updateLayer() {
        super.updateLayer()
        self.effectiveAppearance.performAsCurrentDrawingAppearance {
            let isDark = self.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            self.layer?.backgroundColor = (isDark ? NSColor(srgbRed: 0.086, green: 0.090, blue: 0.106, alpha: 0.86) : NSColor.clear).cgColor
            self.layer?.borderWidth = 0.75
            self.layer?.borderColor = (isDark ? NSColor.white.withAlphaComponent(0.12) : NSColor.black.withAlphaComponent(0.10)).cgColor
        }
    }
}

internal class NetworkMonitorWindowController: NSWindowController {
    public static let shared = NetworkMonitorWindowController()
    
    private let monitorView = NetworkMonitorView(embeddedInPreview: false)
    
    private init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 760, height: 700),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = localizedString("Network Monitor")
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isOpaque = false
        window.backgroundColor = .clear
        window.isMovableByWindowBackground = true
        window.minSize = NSSize(width: 600, height: 540)
        window.center()
        window.isReleasedWhenClosed = false
        
        let backdrop = StitchWindowBackdropView()
        backdrop.material = .underWindowBackground
        backdrop.blendingMode = .behindWindow
        backdrop.state = .active
        
        if #available(macOS 26.0, *) {
            let wrapper = NSView()
            self.monitorView.translatesAutoresizingMaskIntoConstraints = false
            wrapper.addSubview(self.monitorView)
            NSLayoutConstraint.activate([
                self.monitorView.leadingAnchor.constraint(equalTo: wrapper.leadingAnchor),
                self.monitorView.trailingAnchor.constraint(equalTo: wrapper.trailingAnchor),
                self.monitorView.topAnchor.constraint(equalTo: wrapper.topAnchor),
                self.monitorView.bottomAnchor.constraint(equalTo: wrapper.bottomAnchor)
            ])
            
            let glassContainer = NSGlassEffectContainerView()
            glassContainer.spacing = 10
            glassContainer.contentView = wrapper
            glassContainer.translatesAutoresizingMaskIntoConstraints = false
            backdrop.addSubview(glassContainer)
            NSLayoutConstraint.activate([
                glassContainer.leadingAnchor.constraint(equalTo: backdrop.leadingAnchor),
                glassContainer.trailingAnchor.constraint(equalTo: backdrop.trailingAnchor),
                glassContainer.topAnchor.constraint(equalTo: backdrop.topAnchor),
                glassContainer.bottomAnchor.constraint(equalTo: backdrop.bottomAnchor)
            ])
        } else {
            self.monitorView.translatesAutoresizingMaskIntoConstraints = false
            backdrop.addSubview(self.monitorView)
            NSLayoutConstraint.activate([
                self.monitorView.leadingAnchor.constraint(equalTo: backdrop.leadingAnchor),
                self.monitorView.trailingAnchor.constraint(equalTo: backdrop.trailingAnchor),
                self.monitorView.topAnchor.constraint(equalTo: backdrop.topAnchor),
                self.monitorView.bottomAnchor.constraint(equalTo: backdrop.bottomAnchor)
            ])
        }
        window.contentView = backdrop
        
        super.init(window: window)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    public func show(selectingBundleID: String? = nil, range: NetworkTimeRange? = nil) {
        self.monitorView.refreshColors()
        self.monitorView.selectApp(selectingBundleID, range: range)
        self.window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    
    public func refreshIfVisible() {
        guard self.window?.isVisible == true else { return }
        self.monitorView.reloadData(preserveChartSelection: true)
    }
}
