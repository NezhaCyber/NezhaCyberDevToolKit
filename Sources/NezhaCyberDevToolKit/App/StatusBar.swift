import AppKit

/// Everything the menu bar status item displays, kept free of AppKit so the
/// wording and states can be unit-tested.
struct StatusBarPresentation: Equatable {
    enum Phase: Equatable {
        case idle
        case scanning(completed: Int, total: Int, itemsFound: Int)
    }

    var phase: Phase
    var title: String
    var tooltip: String
    var accessibilityLabel: String
    var menuHeader: String
    var menuDetail: String

    var isScanning: Bool {
        if case .scanning = phase { return true }
        return false
    }

    /// Fraction of providers already scanned, `0...1`; used by the progress glyph.
    var progress: Double {
        guard case let .scanning(completed, total, _) = phase, total > 0 else { return 0 }
        return min(max(Double(completed) / Double(total), 0), 1)
    }

    static func make(
        showSize: Bool,
        totalReclaimable: Int64,
        itemCount: Int,
        lastScanText: String,
        scanning: Bool,
        scanProgress: ScanProgress,
        language: ResolvedLanguage
    ) -> StatusBarPresentation {
        let size = ByteFormat.compact(totalReclaimable)
        let exact = ByteFormat.exact(totalReclaimable)
        let showEllipsis = scanning && itemCount == 0

        let phase: Phase = scanning
            ? .scanning(
                completed: scanProgress.completed,
                total: scanProgress.total,
                itemsFound: scanProgress.itemsFound
            )
            : .idle

        let title: String
        if showSize {
            title = showEllipsis ? "…" : size
        } else {
            title = ""
        }

        let tooltip: String
        let menuDetail: String
        if scanning {
            tooltip = String(
                format: L10n.text(.statusBarScanningTooltip, language),
                scanProgress.completed,
                max(scanProgress.total, 1),
                scanProgress.itemsFound
            )
            menuDetail = String(
                format: L10n.text(.statusBarScanDetail, language),
                scanProgress.completed,
                max(scanProgress.total, 1)
            )
        } else if itemCount == 0 {
            tooltip = L10n.text(.statusBarEmpty, language)
            menuDetail = lastScanText
        } else {
            let summary = String(
                format: L10n.text(.statusBarSummary, language),
                size,
                itemCount,
                exact
            )
            tooltip = String(
                format: L10n.text(.statusBarTooltip, language),
                summary,
                lastScanText
            )
            menuDetail = String(
                format: L10n.text(.statusBarMenuDetail, language),
                itemCount,
                lastScanText
            )
        }

        let menuHeader = String(
            format: L10n.text(.statusBarMenuHeader, language),
            showEllipsis ? "…" : size
        )

        let accessibilityLabel = String(
            format: L10n.text(.statusBarAccessibility, language),
            showEllipsis ? "…" : size,
            itemCount,
            lastScanText
        )

        return StatusBarPresentation(
            phase: phase,
            title: title,
            tooltip: tooltip,
            accessibilityLabel: accessibilityLabel,
            menuHeader: menuHeader,
            menuDetail: menuDetail
        )
    }
}

/// Template artwork for the status item. The idle mark is an "N" monogram and
/// the scanning mark is a determinate ring, so progress is visible without text.
enum StatusBarGlyph {
    static let pointSize = NSSize(width: 18, height: 18)

    static func idle(dimmed: Bool = false) -> NSImage {
        draw { 
            NSColor.black.withAlphaComponent(dimmed ? 0.55 : 1).setStroke()
            let path = NSBezierPath()
            path.lineWidth = 2.1
            path.lineCapStyle = .round
            path.lineJoinStyle = .round
            path.move(to: NSPoint(x: 4.9, y: 4.1))
            path.line(to: NSPoint(x: 4.9, y: 13.9))
            path.line(to: NSPoint(x: 13.1, y: 4.1))
            path.line(to: NSPoint(x: 13.1, y: 13.9))
            path.stroke()
        }
    }

    static func scanning(progress: Double) -> NSImage {
        draw {
            let center = NSPoint(x: 9, y: 9)
            let radius: CGFloat = 6.4

            NSColor.black.withAlphaComponent(0.22).setStroke()
            let track = NSBezierPath()
            track.appendArc(withCenter: center, radius: radius, startAngle: 0, endAngle: 360)
            track.lineWidth = 1.9
            track.stroke()

            let clamped = min(max(progress, 0.02), 1)
            NSColor.black.setStroke()
            let arc = NSBezierPath()
            arc.appendArc(
                withCenter: center,
                radius: radius,
                startAngle: -90,
                endAngle: -90 + 360 * clamped,
                clockwise: false
            )
            arc.lineWidth = 1.9
            arc.lineCapStyle = .round
            arc.stroke()
        }
    }

    /// Draws a black, resolution-independent template image. AppKit tints the
    /// result for light and dark menu bars and for the selected state.
    private static func draw(_ body: () -> Void) -> NSImage {
        let scale: CGFloat = 2
        let pixels = Int(pointSize.width * scale)
        let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: pixels,
            pixelsHigh: pixels,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        )
        guard let rep else { return NSImage(size: pointSize) }
        rep.size = pointSize

        NSGraphicsContext.saveGraphicsState()
        guard let graphics = NSGraphicsContext(bitmapImageRep: rep) else {
            NSGraphicsContext.restoreGraphicsState()
            return NSImage(size: pointSize)
        }
        NSGraphicsContext.current = graphics
        graphics.cgContext.clear(CGRect(origin: .zero, size: pointSize))
        body()
        graphics.flushGraphics()
        NSGraphicsContext.restoreGraphicsState()

        let image = NSImage(size: pointSize)
        image.addRepresentation(rep)
        image.isTemplate = true
        return image
    }
}
