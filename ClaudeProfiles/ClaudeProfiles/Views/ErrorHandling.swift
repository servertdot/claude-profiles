//
//  ErrorHandling.swift
//  Claude Profiles
//
//  Error handling, alerts, and recovery UI
//  Design: Tactical Utilitarian / Sovereign Grid
//

import SwiftUI

// MARK: - Error Alert View

struct ErrorAlert: View {
    let error: ProfileError
    let onDismiss: () -> Void
    let onRetry: (() -> Void)?

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 14))
                    .foregroundColor(TacticalColors.statusError)

                Text("ERROR")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(TacticalColors.statusError)

                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(TacticalColors.statusError.opacity(0.1))
            .border(width: 1, edges: [.bottom], color: TacticalColors.border)

            // Error message
            VStack(alignment: .leading, spacing: 12) {
                Text(errorMessage)
                    .font(TacticalTypography.Body.regular)
                    .foregroundColor(TacticalColors.textPrimary)

                if let suggestion = recoverySuggestion {
                    HStack(spacing: 8) {
                        Image(systemName: "lightbulb")
                            .font(.system(size: 10))
                            .foregroundColor(TacticalColors.accentPrimary)

                        Text(suggestion)
                            .font(TacticalTypography.Body.small)
                            .foregroundColor(TacticalColors.textSecondary)
                    }
                }
            }
            .padding(16)

            // Actions
            HStack(spacing: 12) {
                if let onRetry = onRetry {
                    TacticalButton(title: "RETRY", style: .primary, action: onRetry)
                }

                TacticalButton(title: "DISMISS", style: .secondary, action: onDismiss)

                Spacer()
            }
            .padding(16)
            .background(TacticalColors.canvasSecondary)
            .border(width: 1, edges: [.top], color: TacticalColors.border)
        }
        .frame(width: 400)
        .background(TacticalColors.canvasPrimary)
        .border(width: 2, edges: [.top, .bottom, .leading, .trailing], color: TacticalColors.statusError)
    }

    private var errorMessage: String {
        error.errorDescription ?? "An unknown error occurred"
    }

    private var recoverySuggestion: String? {
        switch error {
        case .notFound:
            return "The profile may have been deleted or moved."
        case .invalidJSON:
            return "Check the JSON syntax in the Editor tab."
        case .fileOperationFailed:
            return "Ensure you have write permissions for the config directory."
        case .alreadyExists:
            return "Choose a different name for the profile."
        case .deleteFailed:
            return "The profile may be in use or protected."
        case .switchFailed:
            return "Try switching again or restart the application."
        case .validationError:
            return "Review your input and try again."
        case .configDirectoryNotFound:
            return "Select a valid config directory in Settings."
        }
    }
}

// MARK: - Safe Mode Recovery View

struct SafeModeView: View {
    let configPath: String
    let onReset: () -> Void
    let onSelectBackup: () -> Void
    let onCreateNew: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            // Warning header
            HStack(spacing: 12) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 24))
                    .foregroundColor(TacticalColors.statusWarning)

                VStack(alignment: .leading, spacing: 4) {
                    Text("SAFE MODE")
                        .font(.system(size: 14, weight: .bold, design: .serif))
                        .foregroundColor(TacticalColors.statusWarning)

                    Text("Configuration recovery required")
                        .font(TacticalTypography.Body.small)
                        .foregroundColor(TacticalColors.textSecondary)
                }

                Spacer()
            }
            .padding(20)
            .background(TacticalColors.statusWarning.opacity(0.1))
            .border(width: 1, edges: [.bottom], color: TacticalColors.border)

            // Explanation
            VStack(alignment: .leading, spacing: 16) {
                Text("The main configuration file (settings.json) is corrupted or invalid.")
                    .font(TacticalTypography.Body.regular)
                    .foregroundColor(TacticalColors.textPrimary)

                Text("Path: \(configPath)")
                    .font(TacticalTypography.Body.small)
                    .foregroundColor(TacticalColors.inkLight)
            }
            .padding(20)

            // Recovery options
            VStack(spacing: 0) {
                recoveryOption(
                    title: "Restore from backup",
                    description: "Use the last known good configuration",
                    icon: "clock.arrow.circlepath",
                    action: onSelectBackup
                )

                TacticalDivider()

                recoveryOption(
                    title: "Create new configuration",
                    description: "Start fresh with default settings",
                    icon: "plus.circle",
                    action: onCreateNew
                )

                TacticalDivider()

                recoveryOption(
                    title: "Reset to defaults",
                    description: "Restore Claude Code default configuration",
                    icon: "arrow.counterclockwise",
                    action: onReset,
                    isDestructive: true
                )
            }
            .border(width: 1, edges: [.top, .bottom, .leading, .trailing], color: TacticalColors.border)
            .padding(.horizontal, 20)

            Spacer()
        }
        .frame(width: 500, height: 450)
        .background(TacticalColors.canvasPrimary)
        .border(width: 2, edges: [.top, .bottom, .leading, .trailing], color: TacticalColors.statusWarning)
    }

    private func recoveryOption(
        title: String,
        description: String,
        icon: String,
        action: @escaping () -> Void,
        isDestructive: Bool = false
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.system(size: 20))
                    .foregroundColor(isDestructive ? TacticalColors.statusError : TacticalColors.textPrimary)
                    .frame(width: 32)

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(isDestructive ? TacticalColors.statusError : TacticalColors.textPrimary)

                    Text(description)
                        .font(TacticalTypography.Body.small)
                        .foregroundColor(TacticalColors.textSecondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 10))
                    .foregroundColor(TacticalColors.inkLight)
            }
            .padding(16)
            .background(isDestructive ? TacticalColors.statusError.opacity(0.05) : Color.clear)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Confirmation Dialog

struct ConfirmationDialog: View {
    let title: String
    let message: String
    let confirmTitle: String
    let isDestructive: Bool
    let onConfirm: () -> Void
    let onDismiss: () -> Void

    init(
        _ title: String,
        message: String,
        confirmTitle: String = "Confirm",
        isDestructive: Bool = false,
        onConfirm: @escaping () -> Void,
        onDismiss: @escaping () -> Void
    ) {
        self.title = title
        self.message = message
        self.confirmTitle = confirmTitle
        self.isDestructive = isDestructive
        self.onConfirm = onConfirm
        self.onDismiss = onDismiss
    }

    var body: some View {
        VStack(spacing: 0) {
            // Title
            Text(title.uppercased())
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(TacticalColors.textPrimary)
                .padding(.top, 16)
                .padding(.horizontal, 20)

            // Message
            Text(message)
                .font(TacticalTypography.Body.regular)
                .foregroundColor(TacticalColors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.top, 12)
                .padding(.horizontal, 20)

            // Actions
            HStack(spacing: 12) {
                TacticalButton(title: confirmTitle, style: isDestructive ? .primary : .secondary) {
                    onConfirm()
                }

                TacticalButton(title: "CANCEL", style: .text) {
                    onDismiss()
                }

                Spacer()
            }
            .padding(20)
        }
        .frame(width: 350)
        .background(TacticalColors.canvasPrimary)
        .border(width: 2, edges: [.top, .bottom, .leading, .trailing], color: isDestructive ? TacticalColors.statusError : TacticalColors.border)
    }
}

// MARK: - Toast Notification

struct ToastNotification: View {
    let message: String
    let type: ToastType
    let onDismiss: () -> Void

    enum ToastType {
        case success, error, warning, info

        var color: Color {
            switch self {
            case .success: return TacticalColors.statusSuccess
            case .error: return TacticalColors.statusError
            case .warning: return TacticalColors.statusWarning
            case .info: return TacticalColors.statusInfo
            }
        }

        var icon: String {
            switch self {
            case .success: return "checkmark.circle.fill"
            case .error: return "xmark.circle.fill"
            case .warning: return "exclamationmark.triangle.fill"
            case .info: return "info.circle.fill"
            }
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: type.icon)
                .font(.system(size: 14))
                .foregroundColor(type.color)

            Text(message)
                .font(TacticalTypography.Body.regular)
                .foregroundColor(TacticalColors.textPrimary)

            Spacer()

            Button {
                onDismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 10))
                    .foregroundColor(TacticalColors.inkLight)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(TacticalColors.canvasPrimary)
        .border(width: 1, edges: [.top, .bottom, .leading, .trailing], color: type.color)
    }
}

// MARK: - Toast Container

struct ToastContainer: ViewModifier {
    @Binding var toasts: [ToastItem]

    func body(content: Content) -> some View {
        ZStack(alignment: .topTrailing) {
            content

            VStack(spacing: 8) {
                ForEach(toasts) { toast in
                    ToastNotification(
                        message: toast.message,
                        type: toast.type
                    ) {
                        dismiss(toast)
                    }
                    .transition(.move(edge: .trailing).combined(with: .opacity))
                }
            }
            .padding(16)
        }
    }

    private func dismiss(_ toast: ToastItem) {
        withAnimation {
            toasts.removeAll { $0.id == toast.id }
        }
    }
}

struct ToastItem: Identifiable {
    let id = UUID()
    let message: String
    let type: ToastNotification.ToastType
}

extension View {
    func toasts(_ toasts: Binding<[ToastItem]>) -> some View {
        self.modifier(ToastContainer(toasts: toasts))
    }
}

#Preview {
    VStack(spacing: 24) {
        ErrorAlert(
            error: .invalidJSON("Unexpected token at line 42"),
            onDismiss: {},
            onRetry: {}
        )

        SafeModeView(
            configPath: "~/.claude/settings.json",
            onReset: {},
            onSelectBackup: {},
            onCreateNew: {}
        )
    }
    .frame(width: 600)
}
