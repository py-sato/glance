//
//  VenturaCompat.swift
//  glance
//
//  Back-deployment shims so Glance runs on macOS 13 (Ventura).
//  Each helper uses the native API where it exists and a close
//  equivalent (or a no-op for purely cosmetic effects) on older systems.
//

import AppKit
import AVFoundation
import SwiftUI

// MARK: - onChange(of:initial:_:) — macOS 14+

extension View {
    /// Two-value `onChange` that also works on macOS 13.
    @ViewBuilder
    func onChangeCompat<V: Equatable>(
        of value: V,
        initial: Bool = false,
        _ action: @escaping (_ oldValue: V, _ newValue: V) -> Void
    ) -> some View {
        if #available(macOS 14.0, *) {
            onChange(of: value, initial: initial, action)
        } else {
            modifier(LegacyOnChangeModifier(value: value, initial: initial, action: action))
        }
    }

    /// Zero-argument `onChange` that also works on macOS 13.
    func onChangeCompat<V: Equatable>(
        of value: V,
        initial: Bool = false,
        _ action: @escaping () -> Void
    ) -> some View {
        onChangeCompat(of: value, initial: initial) { (_: V, _: V) in action() }
    }
}

/// macOS 13's `onChange(of:perform:)` only hands over the new value, so the
/// previous one is remembered here to keep the (old, new) signature.
private struct LegacyOnChangeModifier<V: Equatable>: ViewModifier {
    let value: V
    let initial: Bool
    let action: (V, V) -> Void

    @State private var previous: V?

    func body(content: Content) -> some View {
        content
            .onAppear {
                guard previous == nil else { return }
                previous = value
                if initial { action(value, value) }
            }
            .onChange(of: value) { newValue in
                let old = previous ?? newValue
                previous = newValue
                action(old, newValue)
            }
    }
}

// MARK: - SF Symbol effects — macOS 14+/15+ (cosmetic, skipped on 13)

extension View {
    /// `.symbolEffect(.bounce.up.byLayer, options: .repeating)` — indefinite bounce needs macOS 15.
    @ViewBuilder
    func repeatingBounceCompat() -> some View {
        if #available(macOS 15.0, *) {
            symbolEffect(.bounce.up.byLayer, options: .repeating)
        } else {
            self
        }
    }

    /// `.contentTransition(.symbolEffect(.replace))` on macOS 14+.
    @ViewBuilder
    func symbolReplaceTransitionCompat() -> some View {
        if #available(macOS 14.0, *) {
            contentTransition(.symbolEffect(.replace))
        } else {
            contentTransition(.opacity)
        }
    }

    /// `.contentTransition(.symbolEffect(.replace.magic(fallback: .replace)))` on macOS 15+,
    /// plain `.replace` on 14, crossfade on 13.
    @ViewBuilder
    func symbolMagicReplaceTransitionCompat() -> some View {
        if #available(macOS 15.0, *) {
            contentTransition(.symbolEffect(.replace.magic(fallback: .replace)))
        } else if #available(macOS 14.0, *) {
            contentTransition(.symbolEffect(.replace))
        } else {
            contentTransition(.opacity)
        }
    }
}

// MARK: - Settings window helpers (dismissWindow / defaultLaunchBehavior are 14+/15+)

enum SettingsWindowCompat {
    static let sceneID = "settings"

    /// SwiftUI names a `Window(id: "settings")`'s NSWindow "settings…" (e.g. "settings-AppWindow-1").
    static func windows() -> [NSWindow] {
        NSApp.windows.filter { $0.identifier?.rawValue.hasPrefix(sceneID) == true }
    }

    /// Stand-in for `dismissWindow(id: "settings")`.
    static func close() {
        windows().forEach { $0.close() }
    }

    /// Stand-in for `.defaultLaunchBehavior(.suppressed)` on macOS < 15: SwiftUI
    /// opens the first `Window` scene at launch there, so close it as soon as it exists.
    static func suppressAtLaunch() {
        if #available(macOS 15.0, *) { return }
        // Don't let AppKit restore the window on next launch either (`.restorationBehavior(.disabled)` is 15+).
        UserDefaults.standard.set(false, forKey: "NSQuitAlwaysKeepsWindows")
        var attempts = 0
        func sweep() {
            let found = windows()
            found.forEach { $0.orderOut(nil); $0.close() }
            attempts += 1
            if found.isEmpty && attempts < 20 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { sweep() }
            }
        }
        sweep()
    }
}

// MARK: - Animation.smooth — macOS 14+

extension Animation {
    static func smoothCompat(duration: TimeInterval) -> Animation {
        if #available(macOS 14.0, *) {
            return .smooth(duration: duration)
        }
        return .easeInOut(duration: duration)
    }
}

// MARK: - AVCaptureDevice.DeviceType.external / .continuityCamera — macOS 14+

extension AVCaptureDevice.DeviceType {
    /// Built-in + external + Continuity cameras. macOS 13 only has the older `.externalUnknown`
    /// (which also covers Continuity Camera there).
    static var videoDiscoveryTypesCompat: [AVCaptureDevice.DeviceType] {
        if #available(macOS 14.0, *) {
            return [.builtInWideAngleCamera, .external, .continuityCamera]
        }
        return [.builtInWideAngleCamera, .externalUnknown]
    }
}
