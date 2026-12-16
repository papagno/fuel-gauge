import SwiftUI

struct MenuBarItem {
    let id: String
    let percents: [String]
    /// Shows a warning sign after the percentages (e.g. rate limited, values are stale).
    var warning = false
}

/// Renders icons + percentages into a template NSImage; MenuBarExtra labels only reliably display a single Image/Text.
struct MenuBarLabel: View {
    let items: [MenuBarItem]

    static let digitHeight = NSFont.systemFont(ofSize: 12, weight: .medium).capHeight.rounded()

    var body: some View {
        Image(nsImage: render())
    }

    @MainActor private func render() -> NSImage {
        let content = HStack(spacing: 8) {
            ForEach(items, id: \.id) { item in
                HStack(spacing: 3) {
                    ProviderIcon(providerID: item.id).frame(width: 14, height: 14)
                    // Session, then weekly, side by side.
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        ForEach(Array(item.percents.enumerated()), id: \.offset) { i, p in
                            if i > 0 {
                                // Drawn rather than "|", whose glyph dips below the baseline.
                                Rectangle().frame(width: 1, height: Self.digitHeight).opacity(0.3)
                                    .alignmentGuide(.firstTextBaseline) { $0[.bottom] }
                            }
                            Text(p)
                        }
                    }
                    .font(.system(size: 12, weight: .medium)).monospacedDigit()
                    if item.warning {
                        Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 10, weight: .semibold))
                    }
                }
            }
        }
        .fixedSize()
        .foregroundStyle(.black)
        .padding(.horizontal, 1)
        .frame(height: 18)

        // Measure first, then pad to whole points so no bitmap ends up resampled at half-point offsets.
        let measured = ImageRenderer(content: content)
        measured.scale = 2
        guard let probe = measured.cgImage else { return NSImage() }
        let size = NSSize(width: (CGFloat(probe.width) / 2).rounded(.up), height: 18)
        let sized = content.frame(width: size.width, height: size.height)

        // One bitmap per scale: AppKit picks the matching one for whichever screen shows the menu bar.
        let image = NSImage(size: size)
        for scale in [1.0, 2.0, 3.0] {
            let renderer = ImageRenderer(content: sized)
            renderer.scale = scale
            guard let cg = renderer.cgImage else { continue }
            let rep = NSBitmapImageRep(cgImage: cg)
            rep.size = size
            image.addRepresentation(rep)
        }
        image.isTemplate = true
        return image
    }
}
