//
//  TacticalTypography.swift
//  Claude Profiles
//
//  Tactical Utilitarian Design System
//  Typography: Classic Serif headlines + Technical Monospace body
//

import SwiftUI

/// Tactical Utilitarian Typography System
/// Philosophy: Contrast between authoritative serif and technical monospace
struct TacticalTypography {

    // MARK: - Font Families

    /// Headings: Classic, authoritative serif
    /// References: Caslon, Garamond, New York Times style
    enum Heading {
        static let large = Font.system(size: 32, weight: .regular, design: .serif)
        static let title = Font.system(size: 24, weight: .regular, design: .serif)
        static let subtitle = Font.system(size: 18, weight: .regular, design: .serif)
        static let section = Font.system(size: 14, weight: .semibold, design: .serif)
    }

    /// Body & UI: Dry, functional monospace
    /// References: IBM Plex Mono, Roboto Mono, SF Mono
    enum Body {
        static let large = Font.system(size: 14, weight: .regular, design: .monospaced)
        static let regular = Font.system(size: 12, weight: .regular, design: .monospaced)
        static let small = Font.system(size: 10, weight: .regular, design: .monospaced)
        static let caption = Font.system(size: 9, weight: .regular, design: .monospaced)
    }

    /// UI Elements: Sans-serif for readability
    enum UI {
        static let button = Font.system(size: 11, weight: .medium)
        static let label = Font.system(size: 10, weight: .medium)
        static let textField = Font.system(size: 12, weight: .regular)
    }

    // MARK: - Micro Typography (Data labels)

    /// Very small caps text for technical labels
    /// Usage: "FIG 2.1", "LAT: 40.23", "SYSTEM_READY"
    static func micro(_ text: String) -> Text {
        Text(text.uppercased())
            .font(Font.system(size: 8, weight: .medium, design: .monospaced))
            .tracking(0.5)
            .foregroundColor(TacticalColors.inkLight)
    }

    /// Technical data display with formatting
    static func data(_ text: String) -> Text {
        Text(text)
            .font(Body.small)
            .foregroundColor(TacticalColors.textPrimary)
    }

    /// Section label with border styling
    static func sectionLabel(_ text: String) -> some View {
        Text(text.uppercased())
            .font(Heading.section)
            .foregroundColor(TacticalColors.textPrimary)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(TacticalColors.canvasSecondary)
            .overlay(
                Rectangle()
                    .stroke(TacticalColors.border, lineWidth: 1)
            )
    }
}

// MARK: - Text Styles
extension Text {
    /// Apply heading style
    func tacticalHeading(_ size: Font) -> some View {
        self.font(size)
    }

    /// Apply body style
    func tacticalBody() -> some View {
        self.font(TacticalTypography.Body.regular)
    }

    /// Apply micro label style (all caps, small)
    func tacticalMicro() -> some View {
        self
            .font(Font.system(size: 8, weight: .medium, design: .monospaced))
            .tracking(0.5)
            .textCase(.uppercase)
            .foregroundColor(TacticalColors.inkLight)
    }

    /// Apply technical data style
    func tacticalData() -> Text {
        self
            .font(TacticalTypography.Body.small)
            .foregroundColor(TacticalColors.textPrimary)
    }
}

// MARK: - View Modifiers
struct TacticalHeadingStyle: ViewModifier {
    let size: Font

    func body(content: Content) -> some View {
        content
            .font(size)
            .foregroundColor(TacticalColors.textPrimary)
            .tracking(-0.2)
    }
}

struct TacticalBodyStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(TacticalTypography.Body.regular)
            .foregroundColor(TacticalColors.textPrimary)
            .lineSpacing(2)
    }
}

struct TacticalMicroStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(Font.system(size: 8, weight: .medium, design: .monospaced))
            .tracking(0.5)
            .textCase(.uppercase)
            .foregroundColor(TacticalColors.inkLight)
    }
}

extension View {
    /// Apply tactical heading style
    func tacticalHeading(_ size: Font) -> some View {
        self.modifier(TacticalHeadingStyle(size: size))
    }

    /// Apply tactical body style
    func tacticalBody() -> some View {
        self.modifier(TacticalBodyStyle())
    }

    /// Apply tactical micro label style
    func tacticalMicro() -> some View {
        self.modifier(TacticalMicroStyle())
    }
}
