//
//  TacticalComponents.swift
//  Claude Profiles
//
//  Tactical Utilitarian Design System
//  Components: Grid-based, sharp borders, wireframe aesthetic
//

import SwiftUI

// MARK: - Tactical Button

/// Utilitarian button with sharp edges and restrained accent color
struct TacticalButton: View {
    let title: String
    let style: ButtonStyle
    let action: () -> Void

    enum ButtonStyle {
        case primary   // Orange fill
        case secondary // Border only
        case text      // Underlined text
    }

    var body: some View {
        Button(action: action) {
            switch style {
            case .primary:
                Text(title.uppercased())
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(TacticalColors.canvasPrimary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(TacticalColors.accentPrimary)
                    .border(width: 1, edges: [.top, .bottom, .leading, .trailing], color: TacticalColors.accentPrimary)

            case .secondary:
                Text(title.uppercased())
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(TacticalColors.textPrimary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(TacticalColors.canvasSecondary)
                    .border(width: 1, edges: [.top, .bottom, .leading, .trailing], color: TacticalColors.border)

            case .text:
                Text(title.uppercased())
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(TacticalColors.textPrimary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .underline(pattern: .solid, color: TacticalColors.textPrimary)
            }
        }
        .buttonStyle(.plain)
        .cornerRadius(0) // Sharp edges only
    }
}

// MARK: - Tactical Card

/// Grid-based card with visible borders and technical aesthetics
struct TacticalCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            content
        }
        .background(TacticalColors.canvasPrimary)
        .border(width: 1, edges: [.top, .bottom, .leading, .trailing], color: TacticalColors.border)
        .cornerRadius(0)
    }
}

// MARK: - Tactical Section

/// Labeled section with micro typography header
struct TacticalSection<Content: View>: View {
    let label: String
    let content: Content

    init(_ label: String, @ViewBuilder content: () -> Content) {
        self.label = label
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Micro label header
            Text(label)
                .tacticalMicro()
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(TacticalColors.canvasSecondary)
                .border(width: 1, edges: [.bottom], color: TacticalColors.border)

            // Content area
            content
                .padding(12)
        }
        .border(width: 1, edges: [.top, .bottom, .leading, .trailing], color: TacticalColors.border)
    }
}

// MARK: - Tactical Grid Row

/// Data row with visible grid lines
struct TacticalGridRow: View {
    let label: String
    let value: String
    let isActive: Bool

    init(_ label: String, _ value: String, isActive: Bool = false) {
        self.label = label
        self.value = value
        self.isActive = isActive
    }

    var body: some View {
        HStack(spacing: 0) {
            // Label column
            Text(label)
                .tacticalMicro()
                .frame(width: 100, alignment: .leading)
                .padding(.leading, 12)
                .padding(.vertical, 8)
                .background(isActive ? TacticalColors.accentMuted.opacity(0.1) : Color.clear)

            // Divider
            Rectangle()
                .fill(TacticalColors.border)
                .frame(width: 1)

            // Value column
            Text(value)
                .font(TacticalTypography.Body.regular)
                .foregroundColor(TacticalColors.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 12)
                .padding(.vertical, 8)
                .background(isActive ? TacticalColors.accentMuted.opacity(0.1) : Color.clear)
        }
        .border(width: 1, edges: [.bottom], color: TacticalColors.border)
    }
}

// MARK: - Tactical Status Indicator

/// Small circular status dot with technical label
struct TacticalStatusIndicator: View {
    let status: Status
    let label: String

    enum Status {
        case active, error, warning, success, offline

        var color: Color {
            switch self {
            case .active: return TacticalColors.accentPrimary
            case .error: return TacticalColors.statusError
            case .warning: return TacticalColors.statusWarning
            case .success: return TacticalColors.statusSuccess
            case .offline: return TacticalColors.inkLight
            }
        }
    }

    var body: some View {
        HStack(spacing: 6) {
            // Status dot
            Circle()
                .fill(status.color)
                .frame(width: 6, height: 6)

            // Status label
            Text(label)
                .tacticalMicro()
        }
    }
}

// MARK: - Tactical Divider

/// Visible, emphasized divider line
struct TacticalDivider: View {
    var body: some View {
        Rectangle()
            .fill(TacticalColors.border)
            .frame(height: 1)
    }
}

// MARK: - Border Modifier

/// Add borders to specific edges
extension View {
    func border(width: CGFloat, edges: [Edge], color: Color) -> some View {
        overlay(EdgeBorder(width: width, edges: edges).foregroundColor(color))
    }
}

struct EdgeBorder: Shape {
    var width: CGFloat
    var edges: [Edge]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        for edge in edges {
            var x: CGFloat {
                switch edge {
                case .top, .leading, .trailing: return 0
                case .bottom: return 0
                }
            }

            var y: CGFloat {
                switch edge {
                case .top, .leading, .trailing: return 0
                case .bottom: return 0
                }
            }

            var w: CGFloat {
                switch edge {
                case .top, .bottom: return rect.width
                case .leading, .trailing: return width
                }
            }

            var h: CGFloat {
                switch edge {
                case .top, .bottom: return width
                case .leading, .trailing: return rect.height
                }
            }

            path.addRect(CGRect(x: x, y: y, width: w, height: h))
        }
        return path
    }
}

// MARK: - Tactical Input Field

/// Monospace input field with technical styling
struct TacticalInputField: View {
    @Binding var text: String
    let placeholder: String
    let isSecure: Bool

    init(_ placeholder: String, text: Binding<String>, isSecure: Bool = false) {
        self.placeholder = placeholder
        self._text = text
        self.isSecure = isSecure
    }

    var body: some View {
        Group {
            if isSecure {
                SecureField(placeholder, text: $text)
            } else {
                TextField(placeholder, text: $text)
            }
        }
        .font(TacticalTypography.Body.regular)
        .foregroundColor(TacticalColors.textPrimary)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(TacticalColors.canvasPrimary)
        .border(width: 1, edges: [.top, .bottom, .leading, .trailing], color: TacticalColors.border)
        .cornerRadius(0)
    }
}

// MARK: - Technical Decorations

/// Small decorative elements for wireframe aesthetic
struct TacticalDecorations {
    /// Crosshair decoration
    static func crosshair(size: CGFloat = 20) -> some View {
        ZStack {
            VerticalLine(size: size)
                .stroke(TacticalColors.border, lineWidth: 0.5)
            HorizontalLine(size: size)
                .stroke(TacticalColors.border, lineWidth: 0.5)
        }
    }

    /// Corner bracket decoration
    static func cornerBracket(size: CGFloat = 16) -> some View {
        Path { path in
            let inset: CGFloat = 2
            path.move(to: CGPoint(x: inset, y: size - inset))
            path.addLine(to: CGPoint(x: inset, y: inset))
            path.addLine(to: CGPoint(x: size - inset, y: inset))
        }
        .stroke(style: StrokeStyle(lineWidth: 1, lineCap: .square))
        .foregroundColor(TacticalColors.inkMuted.opacity(0.5))
    }
}

struct VerticalLine: Shape {
    let size: CGFloat
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: 0))
        path.addLine(to: CGPoint(x: rect.midX, y: size))
        return path
    }
}

struct HorizontalLine: Shape {
    let size: CGFloat
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: rect.midY))
        path.addLine(to: CGPoint(x: size, y: rect.midY))
        return path
    }
}
