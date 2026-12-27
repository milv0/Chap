# Chap Color System

This document records the colors used by the macOS app and their website
counterparts. App source remains authoritative.

## Fixed App Colors

| Token | Value | Source | Use |
|---|---:|---|---|
| Accent | `#3664FF` (default; user-selectable) | `DS.accent` | Selection, primary actions, active controls |
| Accent soft | `rgba(54, 100, 255, 0.08)` | `DS.accentSoft` | Selected and hover backgrounds |
| Accent surface | `rgba(54, 100, 255, 0.12)` | `DS.accentSurface` | Emphasized fields and soft feature surfaces |
| Accent text | `#3664FF` light / `#89A3FF` dark | `DS.accentText`, `palette.accentText` | Accent-colored text; the lighter shade keeps small text readable on dark surfaces |
| Accent light | `#89A3FF` | `DS.accentLight` | Notch section icons on dark surfaces (dark Glass/Custom) |
| Danger | `#EB4444` | `DS.danger` | Destructive and error states |
| On-accent text | `#FFFFFF` | Primary button styling | Text and symbols on the accent color |

## Accent color

Settings → Appearance → Accent Color picks one of seven colors; blue is the default.
`DS.accent`, `accentSoft`, `accentSurface`, `accentNSColor`, and `accentLight` all
follow it (`AccentColorChoice` in ChapCore). The seal and water inks, the app icon,
Notch Glow palettes, and Quick Note page dots never change. Every color clears the
3:1 non-text contrast on white Settings and on the black notch (tested).

| Choice | Accent | Light (dark surfaces) |
|---|---:|---:|
| Blue | `#3664FF` | `#89A3FF` |
| Purple | `#8B5CF6` | `#B9A3FF` |
| Pink | `#E64C9A` | `#FF9CCB` |
| Crimson (`red`) | `#BE123C` | `#FF8FA3` |
| Orange | `#E8730C` | `#FFB46B` |
| Green | `#1F9D55` | `#6FD89A` |
| Graphite | `#6B7280` | `#B4BAC6` |

The Notch Glow "Accent" palette follows the same choice: six neighboring shades
around each accent (`AccentColorChoice.glowColors`), so the flowing ring never
shows a seam. Colorful stays the same for every accent.

## Notch icons

Notch icons carry a soft brand blue so Chap feels like one product without the
blue competing with content. Titles and labels stay neutral gray.

| Where | Color | Source |
|---|---|---|
| Section title icons on dark backgrounds | `#89A3FF` at 90% | `DS.notchIconColor(onDarkBackground: true)` |
| Section title icons on light backgrounds | `#3664FF` at 75% | `DS.notchIconColor(onDarkBackground: false)` |
| Black top strip widgets (Drop box, Mirror, Quick Note) | White at 85%, 100% on hover | `DS.notchStripIconColor` |
| Active strip tool, Keep Awake bolt when running | `#3664FF` | `DS.accent` |

## Mascot sprite

The seal is drawn from the `ChapMascot` character grid, one filled square per
pixel, at 1.5pt per pixel in the notch strip (3 Retina pixels, so edges stay crisp).
`ChapMascot.rgb(_:)` is the single source for these colors; SwiftUI (`Color`) and
AppKit (`NSColor`) both derive from it, and a test pins the table below.

| Ink | Hex | Grid symbol |
|---|---|---|
| Outline, eyes, mouth | `#161A30` | `o`, `e` |
| Body | `#FFFFFF` | `w` |
| Shade | `#B0BED8` | `s` |
| Keep Awake water | `#2440AA` | (overlay) |
| Keep Awake wave crest | `#6E91FF` | (overlay) |
| Keep Awake splash | `#A0B9FF` | (overlay) |

The seal lives on the black strip at 1.5pt per pixel. (The 2pt Keep Awake-slot size and
sleep z from 2.5.0 remain in `ChapMascot` but are not drawn.)

## Keep Awake HUD

The center HUD uses the same seal: awake with its tail up when Keep Awake starts,
eyes closed with a z when it ends. The seal sits on an accent `#3664FF` tile
(radius 16) because its white body would wash out on the light HUD material.

The sprite always reserves four rows above the seal
(`ChapMascotImage.sleepZRowSpan`), so the z fills that margin instead of pushing
the seal down: the two states differ only by the z and the eyes. The HUD is
shown on the built-in display with the notch and nowhere else, because the seal
belongs to the notch; on a notchless Mac the sound and the blue status icon
carry the feedback.

### Extra screens

When more than one screen is covered, the built-in screen keeps the napping seal
and clock, and every other screen shows the strip's awake seal in the middle at
8pt per sprite pixel and 0.6 opacity. It blinks and flicks its tail now and then
every 2–4 s, more often than the notch strip (7–12 s) because it is the only thing on screen.

## App icon

The app icon is the same sprite, so the icon and the seal on the strip are one
drawing. It is generated, not hand-drawn: `assets/icons/make-app-icon.swift`
renders the resting pose at 30px per sprite pixel on the standard macOS icon
grid (an 824px tile inside the 1024px canvas, continuous-curve corners, a drop
shadow below) and bakes `Resources/AppIcon.icns` plus the website favicon.

| Layer | Value |
|---|---|
| Tile | `#F7F8FC`, flat |
| Tile drop shadow | black at 35%, blur 28, 12px down |
| Ground shadow | `#D5DCEA`, one row under the seal, sprite columns 4–20 |
| Seal | mascot inks above (outline `#161A30`, body `#FFFFFF`, shade `#B0BED8`) |

At 16px the sprite becomes a blur; that is accepted because the menu bar uses
its own Seal status icon, not this file.

## Notch panel presets

Custom style offers two one-click panel colors; the color picker covers the rest.

| Preset | Hex | Notes |
|---|---|---|
| Black | `#000000` | Extends the hardware notch (default) |
| Mist | `#E8ECF8` | Soft blue-gray light; light-background text and icon contrast applies |

## Guide Window

`GuideWindow` follows the user's current macOS accent color, so it does not
have one fixed HEX value.

| Layer | App value | Website fallback |
|---|---|---|
| Border | `NSColor.controlAccentColor` at 60% | `rgba(54, 100, 255, 0.60)` |
| Fill | `NSColor.controlAccentColor` at 5% | `rgba(54, 100, 255, 0.05)` |

The website fallback uses Chap's fixed `#3664FF` accent because a web page
cannot read the user's macOS accent setting.

## Dynamic macOS Colors

These colors intentionally have no fixed HEX value. AppKit resolves them for
the active appearance, contrast settings, and macOS version.

| App token | AppKit source | Use |
|---|---|---|
| `DS.surfaceBg` | `NSColor.windowBackgroundColor` | Window and form background |
| `DS.cardBg` | `NSColor.controlBackgroundColor` | Cards and grouped controls |
| `DS.textPrimary` | `NSColor.labelColor` | Primary text |
| `DS.textSecondary` | `NSColor.secondaryLabelColor` | Supporting text |
| `DS.textTertiary` | `NSColor.tertiaryLabelColor` | Low-emphasis text |
| `DS.border` | `NSColor.separatorColor` | Dividers and control outlines |
| Warning | SwiftUI `.orange` | Display migration warnings |

Do not replace these semantic colors with sampled HEX values in the app.

## Website Mapping

The Chap 2 website uses a hardware-native dark stage rather than the previous
light settings-window composition. It keeps the same fixed Chap accent and uses
an ice-neutral contrast layer for the Mac display and trust sections.

| CSS token | Value |
|---|---:|
| `--blue` | `#3664FF` |
| `--blue-deep` | `#244CDC` |
| `--blue-light` | `#89A3FF` |
| `--ice` | `#DFE6FF` |
| `--night` | `#05070B` |
| `--night-soft` | `#0B0E15` |
| `--panel` | `#11151E` |
| `--panel-light` | `#181E2A` |
| `--ink` | `#F7F8FC` |
| `--muted` | `#9EA7B7` |
| `--muted-strong` | `#C5CAD4` |
| `--paper` | `#EEF1F7` |
| `--paper-ink` | `#141722` |
| `--paper-muted` | `#60697A` |
| `--line` | `rgba(255, 255, 255, 0.11)` |
| `--line-strong` | `rgba(255, 255, 255, 0.20)` |

The guided-tour coachmark tip and the `nudge` pulse reuse the fixed Chap
accent (`--blue` / `#3664FF`) rather than a dedicated token.

The interactive hero is a CSS-rendered Mac display and notch dock; it uses no
product screenshot or user data. Dark sections make the hardware notch the
visual anchor, while light Chap Drop and trust sections create contrast without
changing the app's `#3664FF` brand color.
