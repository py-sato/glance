# Glance — macOS 13 (Ventura) build

Unofficial back-port of Glance 1.2.0 to macOS 13+.

What changed vs. upstream v1.2.0:
- Deployment target 15.0 → 13.0.
- Observation (`@Observable`, macOS 14+) → [swift-perception](https://github.com/pointfreeco/swift-perception) (`@Perceptible`), view bodies wrapped in `WithPerceptionTracking`.
- `onChange(of:initial:_:)`, symbol effects, `.smooth`, `UnevenRoundedRectangle`, `.external` camera type, `dismissWindow`,
  `defaultLaunchBehavior`/`restorationBehavior` → shims in `glance/Compat/VenturaCompat.swift` (native API on 14/15+).
- `ArcFace.mlpackage` re-exported for Core ML spec 7 / opset CoreML6 (macOS 13). Same graph; PReLU slopes stored as fp16.
- Sparkle automatic update checks off by default (the official feed ships macOS 15-only builds).
- CI (`.github/workflows/build-ventura.yml`) builds an ad-hoc-signed universal app + DMG. Ad-hoc builds drop the
  `keychain-access-groups` entitlement (needs an Apple team + provisioning profile).

Install: open the DMG, drag Glance to Applications, then `xattr -cr /Applications/Glance.app` (not notarized).
