//
//  TacticalColors.swift
//  Claude Profiles
//
//  Tactical Utilitarian Design System
//  Style: Sovereign Grid
//

import SwiftUI

/// Tactical Utilitarian Color Palette
/// Philosophy: High contrast, monochromatic with restrained accent use
struct TacticalColors {

    // MARK: - Canvas (Background)
    /// Off-white paper texture, not pure white
    static let canvasPrimary = Color(red: 0.957, green: 0.957, blue: 0.945) // #F4F4F1
    static let canvasSecondary = Color(red: 0.937, green: 0.937, blue: 0.937) // #EFEFEF
    static let canvasDark = Color(red: 0.85, green: 0.85, blue: 0.85) // #D9D9D9

    // MARK: - Ink (Text & Lines)
    /// Deep black, maximum contrast
    static let inkPrimary = Color(red: 0.067, green: 0.067, blue: 0.067) // #111111
    static let inkSecondary = Color(red: 0.04, green: 0.04, blue: 0.04) // #0A0A0A
    static let inkMuted = Color(red: 0.2, green: 0.2, blue: 0.2) // #333333
    static let inkLight = Color(red: 0.4, green: 0.4, blue: 0.4) // #666666

    // MARK: - Accent (Alert/Action)
    /// Safety Orange / Rust - use sparingly for CTAs and status only
    static let accentPrimary = Color(red: 1.0, green: 0.302, blue: 0.0) // #FF4D00
    static let accentSecondary = Color(red: 0.8, green: 0.267, blue: 0.133) // #CC4422
    static let accentMuted = Color(red: 0.95, green: 0.35, blue: 0.05) // #F05A00

    // MARK: - Status Colors (Utilitarian variants)
    static let statusSuccess = Color(red: 0.2, green: 0.6, blue: 0.2) // Muted green
    static let statusError = Color(red: 0.8, green: 0.15, blue: 0.15) // Deep red
    static let statusWarning = Color(red: 0.85, green: 0.5, blue: 0.0) // Amber
    static let statusInfo = Color(red: 0.2, green: 0.4, blue: 0.7) // Steel blue

    // MARK: - Profile Color Palette (Wireframe aesthetic)
    static let profileColors: [Color] = [
        Color(red: 0.0, green: 0.467, blue: 1.0), // Blue
        Color(red: 1.0, green: 0.302, blue: 0.0), // Orange
        Color(red: 0.2, green: 0.7, blue: 0.35), // Green
        Color(red: 0.6, green: 0.2, blue: 0.8), // Purple
        Color(red: 0.9, green: 0.5, blue: 0.0), // Amber
        Color(red: 0.3, green: 0.3, blue: 0.3), // Charcoal
        Color(red: 0.5, green: 0.35, blue: 0.2), // Brown
        Color(red: 0.3, green: 0.5, blue: 0.6), // Teal
    ]
}

// MARK: - Semantic Color Accessors
extension TacticalColors {
    /// Background for main content areas
    static var background: Color { canvasPrimary }

    /// Background for secondary/panel areas
    static var backgroundSecondary: Color { canvasSecondary }

    /// Primary text color
    static var textPrimary: Color { inkPrimary }

    /// Secondary text color
    static var textSecondary: Color { inkLight }

    /// Border/separator color
    static var border: Color { inkMuted.opacity(0.3) }

    /// CTA button background
    static var buttonBackground: Color { accentPrimary }

    /// CTA button text
    static var buttonText: Color { canvasPrimary }
}
