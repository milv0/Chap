# Changelog

All notable changes to Chap are documented in this file.

## [2.35.6] — 2026-12-31

### Added

- **Screen recordings in Screenshots** — Recordings saved to your screenshot
  folder now appear beside your screenshots, with a play mark on the first
  frame. The notch says Recording when a new one is saved. Other videos in the
  folder stay out.

## [2.35.5] — 2026-12-27

### Changed

- **Easier to read in dark mode** — Accent-colored text, such as On in Keep
  Awake and the shortcuts in Launchers, uses a brighter shade of your color.
- **Whole pictures in Downloads** — Very wide or tall images show in full
  instead of a cropped middle.
- **Clearer directions** — Settings and Q&A now use the current names and
  places, and the Wag With CPU answer says it checks memory as well as CPU.

## [2.35.4] — 2026-12-27

### Changed

- **Tidier Settings** — Text Tools time zones now sit in Notch, next to the
  slot they belong to, and Menu Bar options moved to Appearance. Tools keeps
  just the Option-key features, and Settings opens at a height that fits every
  tab.

## [2.35.3] — 2026-12-27

### Fixed

- **Easier to read in dark Glass** — The dock sits a little darker behind its
  glass, and dates, headings, and hints are brighter, so a bright wallpaper no
  longer washes them out.
- **Download thumbnails stay in their slot** — A wide image no longer runs into
  its file name.

## [2.35.2] — 2026-12-27

### Changed

- **Activity Monitor from the notch** — Click CPU or Memory in the dock's
  bottom line to open Activity Monitor and see what's busy. Storage still opens
  Storage in System Settings.

## [2.35.1] — 2026-12-27

### Changed

- **A smaller notch activity** — It now unfolds only as wide as what it
  shows, so it covers less of the menu bar. Volume and brightness slide
  smoothly as you move. Point at a screenshot or download for Open and Show in
  Finder; it stays while you point at it.
- **Less beside the notch** — The Keep Awake time no longer sits left of the
  notch, and plugging in a full battery shows just the battery and percent.
- **Lighter Text Tools** — The field is an underline and the hint fits on one
  line.

## [2.35.0] — 2026-12-27

### Added

- **Text Tools** — A new notch slot: paste a time or JSON into its field and
  click a result to copy it. Times show in the zones you pick in Settings →
  Tools → Text Tools (KST and UTC, for example), even when loosely written
  like `2026 1226 05:00`, and Unix timestamps turn into dates. JSON comes out
  pretty or compact. Place it from the Add row in Settings → Notch → Slots.
  Offline; Chap never reads your clipboard and keeps nothing.

## [2.34.0] — 2026-12-26

### Added

- **Notch activity** — The notch now unfolds to both sides for a moment to
  show what just happened: plugging in or unplugging, a new screenshot or
  download in a shelf you placed, or volume and brightness changed from the
  trackpad edge. Click a screenshot or download to see it in Finder. Turn each
  kind off in Settings → Notch → Notch Activity. No permission needed.
- **Keep Awake beside the notch** — With Keep Awake on and no timer running, a
  bolt and the time left sit to the left of the notch.
- **Storage settings from the notch** — Click Storage in the dock's bottom
  line to open Storage in System Settings. Chap never deletes files.

## [2.33.0] — 2026-12-26

### Added

- **Storage in the bottom line** — The thin line under the notch dock now
  shows how full your startup disk is and how much space is free, next to CPU
  and memory. In a narrow dock it shortens itself to stay on one line. The
  setting is now called CPU, Memory & Storage in Settings → Notch.

## [2.32.1] — 2026-12-26

### Fixed

- **Steadier trackpad edges** — A finger you just lifted no longer stops the
  next slide from starting, one stray reading no longer ends a slide or wakes
  a resting palm, and the haptic tick now lands on every tenth.

## [2.32.0] — 2026-12-16

### Added

- **Trackpad edge controls** — In Settings → Trackpad, slide a finger in from
  the left or right edge of the built-in trackpad, then up or down, to change
  brightness or volume. Click an edge in the trackpad picture to choose its
  job. It's off until you pick Always, or Hold ⌥ so it only starts while you
  hold Option. No permission needed; Chap reads finger positions only and keeps
  nothing. It uses an interface Apple doesn't publish, so on a Mac where it
  isn't available, the tab says so and the rest of Chap is unchanged.

## [2.31.0] — 2026-12-14

### Changed

- **An Appearance tab** — Accent Color, Notch Style, and Notch Glow now live
  together in Settings → Appearance. General keeps App and Launching, and the
  Menu Bar options (Wag With CPU, Menu Sections) moved to Tools.
- **The notch launcher is always on** — There's no switch to turn it off
  anymore, so if you had it off, the dock is back after this update. Hover
  the notch to open it; on a screen without a notch, point at the middle of
  the menu bar. The menu bar menu and Option shortcuts work as before.

## [2.30.1] — 2026-12-14

### Changed

- **Glass is always Regular** — The Clear material is gone, because the
  wallpaper showed through and made dock text hard to read. If you used
  Clear, the dock now uses Regular; Glass only asks for an appearance
  (System, Light, or Dark).
- **Glass comes first** — In Settings → Notch → Notch Style, the Style
  choice lists Glass before Custom.

## [2.30.0] — 2026-12-14

### Changed

- **A calmer Notch tab** — Settings → Notch is now three sections: Dock
  (slots, CPU & Memory, screenshot folder), Notch Strip (the Mirror, Quick
  Note, and Cover Screens icons, in one row), and Notch Style. Glass
  appearance and glow color are plain segmented choices, the extra glow
  moments are checkboxes, and they hide while Notch Glow is off.

## [2.29.2] — 2026-12-14

### Changed

- **Calmer keycaps** — Shortcut keys on Sites and Apps in the notch always
  show just the key. Holding Option no longer turns them blue; hover to see
  the full combination, such as ⌥1.

## [2.29.1] — 2026-12-14

### Fixed

- **Center Window moves fixed-size windows** — ⌥/ now centers windows that
  can't be resized, such as Calculator, at their own size. A window bigger
  than the screen lines up with the top left so its title bar stays visible.
- **To-dos are kept when the list can't be read** — If the to-do file is
  damaged, Chap sets it aside as `Todos.unreadable-<time>.json` before
  starting a fresh list, instead of writing over it.
- **No false key warning** — A launcher that already used ⌥/ no longer shows
  a red "already opens Center Window" warning; the launcher keeps the key.
- **The dock shrinks back after Mirror** — Turning Mirror off while its
  preview was open no longer leaves the dock stretched.

## [2.29.0] — 2026-12-14

### Changed

- **One menu bar icon** — The menu bar icon is always Chap the Seal; the
  lightning bolt option is gone. When Chap needs the Accessibility permission,
  the seal wears a warning triangle instead of turning into a bolt.
- **A dock that fits** — With fewer slots, or none, the notch dock narrows to
  fit them instead of staying 640 points wide. Opening Mirror in a short dock
  makes the dock tall enough to show the whole preview.
- **Accent glow** — The second Notch Glow choice, now called Accent, flows in
  shades of your accent color (blue keeps the old Chap Blue look).

## [2.28.0] — 2026-12-14

### Added

- **Center Window** — Press ⌥/ to snap the front window of any app to the
  middle of the screen under the pointer, keeping its size. It's also in the
  menu bar menu; change or turn off the key in Settings → Tools.

### Changed

- **A busier seal** — With Wag With CPU on, the menu bar seal wags faster as
  your Mac gets busy, up to ten flicks a second, and nearly full memory now
  speeds it up too.

## [2.27.0] — 2026-12-14

### Added

- **CPU & Memory line** — CPU and memory now sit in one thin line at the
  bottom of the notch dock, on by default, so they no longer take a slot. Turn
  it off in Settings → Notch → CPU & Memory. If you had the System slot, that
  slot is now free for another widget.

### Changed

- **Taller Settings** — Settings now opens 760 points tall so the Notch tab
  still fits without scrolling.

## [2.26.0] — 2026-12-14

### Added

- **Accent Color** — Pick Chap's color in Settings → General: blue (the
  default), purple, pink, crimson, orange, green, or graphite. Buttons, selections,
  notch icons, the Keep Awake dial, and the status bar icon follow it. Chap the
  Seal, the app icon, and Notch Glow keep their own colors.

### Changed

- **Taller Settings** — Settings now opens 720 points tall, so every tab fits
  without scrolling.

## [2.25.3] — 2026-12-14

### Changed

- **Smaller seal in the app icon** — The seal on the app icon is a little
  smaller, so the white tile has more room around it.
- **Two menu bar icons** — Status Bar Icon now offers Chap the Seal (the new
  default) and the lightning bolt. If you used the old default icon, Chap
  switches you to the seal.
- **Glass Material first** — In Notch Style, Glass Material now comes before
  Glass Appearance.

## [2.25.2] — 2026-12-14

### Changed

- **New app icon** — Chap the Seal now rests on a white tile with a soft
  shadow beneath it, sized to the standard macOS icon grid.
- **Original tail** — The menu bar seal's tail is back to its usual size
  while the body still bounces with CPU.

## [2.25.1] — 2026-12-13

### Changed

- **A livelier seal** — With Wag With CPU on, the menu bar seal now bounces
  its whole body and lifts its tail higher, so you can see it at a glance. It
  stays slow when your Mac is quiet and speeds up more when it's very busy.

## [2.25.0] — 2026-12-13

### Added

- **System slot** — A new notch slot shows CPU and memory usage as two bars,
  with the core count and memory in use. Chap reads it only while the notch is
  open, needs no permission, and records nothing. Add it under Settings →
  Notch → Slots; with five widgets, the one you don't place waits in the Add
  row.
- **Wag With CPU** — With the seal menu bar icon, turn this on in Settings →
  General and Chap's tail wags faster the busier your Mac is, like RunCat. It
  rests below 10% CPU and is off until you turn it on.

### Fixed

- **Glow chips read in full** — The Also Glow When choices in Settings →
  Notch no longer cut off to "New Fil…" and "On the…".

## [2.24.1] — 2026-12-11

### Changed

- **⌥N brings the note back** — Pressing ⌥N (or the notch icon) while Quick
  Note is already open now moves it back under the notch, instead of doing
  nothing.

## [2.24.0] — 2026-12-04

### Added

- **Quick Note pages** — Quick Note now has seven pages, one for each rainbow
  dot at the top of the note. Click a dot or press ⌘1–⌘7 to switch, and Chap
  reopens the last page you used. A solid dot means that page has text; an
  empty page shows just an outline. Your current note becomes the red page,
  and each page keeps its own backups.

### Changed

- **Cleaner note header** — The character count is gone from the top of the
  note, leaving just the page dots and the tools.

## [2.23.0] — 2026-12-02

### Added

- **Glow on the hour** — Under Settings → Notch → Notch Style → Also Glow
  When, turn on On the Hour and the notch glows once at the top of every hour.
  It's off until you turn it on.

### Removed

- **Layouts** — Capturing and restoring window layouts is gone from the menu
  bar, the notch Apps slot, and Settings. The Apps slot now shows just your app
  icons. Layout files saved by earlier versions stay on your Mac until you
  uninstall Chap.

## [2.22.3] — 2026-11-26

### Changed

- **Shorter start and end glow** — The notch glow when Keep Awake or a timer
  starts or ends is now briefer (1.4 and 1.1 seconds), since the sound and
  center message already confirm it. A finished timer still glows longest.
- **Preview matches the real glow** — Changing the glow color in Settings now
  shows the same length as a start glow, and goes around the Drop or timer
  badge when one sits beside the notch.
- **One glow per Drop** — Adding files to Chap Drop no longer glows the notch
  again after you let go. The dock already glows while you drag them in.

## [2.22.2] — 2026-11-24

### Changed

- **Updater refreshed** — Chap now ships Sparkle 2.10.1, which fixes a case
  where an update could install early and shows real progress when the server
  doesn't report a download size.
- **Tidier inside** — Removed leftover code and corrected the Q&A paths for
  shortcuts and Export. Nothing changes in how Chap behaves.

## [2.22.1] — 2026-11-24

### Changed

- **Glow on the open dock** — When the dock is open, the black strip at its top
  (where the notch, seal, and Drop box sit) now glows right away, instead of
  waiting for the dock to close. The glow stays inside the dock.

## [2.22.0] — 2026-11-23

### Added

- **Glow for new files** — The notch lights up once when a new screenshot or
  download lands in a shelf on the notch, or when you add files to Chap Drop.
- **Glow for windows** — The notch gives a short glow when a launcher or a
  layout puts a window in place.
- **Choose when it glows** — Turn either one off under Settings → Notch →
  Notch Style → Also Glow When.

### Changed

- **Notch Glow lights up and lets go** — The notch no longer stays lit while
  Keep Awake or a timer runs. It glows once when either starts or ends, and a
  little brighter and longer when a timer finishes. If the dock is open, the
  glow waits until it closes.

## [2.21.1] — 2026-11-23

### Changed

- **Notch Glow stays on while you work** — The glow now stays around the notch
  for as long as Keep Awake or a timer runs, and fades away when both end. It
  hides while the dock is open.
- **Easy on the battery** — The glow is drawn by the system, so Chap uses about
  1% CPU while it's on.

### Fixed

- **Glow wraps the badges** — When the Drop or timer badge sits beside the
  notch, the glow now goes around it too, with no cut corner or gap.
- **Smooth desktop switches** — The glow now moves with your desktop instead
  of showing up early on the next one.

## [2.21.0] — 2026-11-23

### Added

- **Notch Glow** — When Keep Awake or a timer starts, the notch lights up for a
  moment with soft, flowing color, even while the dock is closed. The dock
  glows the same way while you drag files onto it.
- **Pick the glow** — Choose Colorful or Chap Blue, or turn the glow off, in
  Settings → Notch → Notch Style. Changing it shows the glow once so you can
  see it. It stays off when Reduce Motion is on.

## [2.20.3] — 2026-11-11

### Changed

- **A Mac-style Settings window** — Launchers, General, Notch, and Tools now sit
  in the standard settings toolbar, each with its icon above its name, and the
  window title shows the tab you're on.
- **Help and app actions moved to General** — User Guide, Q&A, and More
  (import, export, Report Bug, Restart, Uninstall) now sit next to the version
  at the bottom of General. ⌘/ still opens the guide from any tab.

## [2.20.2] — 2026-11-09

### Fixed

- **No more shared launcher shortcuts** — When you give a launcher an ⌥ key
  that another launcher already uses, Chap now says so right away and keeps the
  old key, instead of failing when it saves.

## [2.20.1] — 2026-11-04

### Changed

- **Simpler launcher editing** — The editor no longer shows a URL, App, or
  Finder picker. The section title names the type, and App launchers show the
  app's own icon there.
- **Notch settings fit on one screen** — Notch Icons and the screenshot folder
  now share one group, so the tab no longer needs scrolling.
- **A tidier window size** — Settings opens a little shorter, sized to fit the
  longest tab.

## [2.20.0] — 2026-11-04

### Changed

- **A tidier Settings window** — Launchers, General, Notch, and Tools now sit in
  a centered bar at the top. The launcher list appears only on the Launchers
  tab, so the other tabs get the full width.
- **Resize Settings freely** — The window opens a little taller and can shrink
  to 720 × 560 or grow in any direction. The scroll bar sits at the right edge.
- **Launcher editing is calmer** — Type, name, target, shortcut, display, size,
  and preview now share one simple layout. Changes save as you type.
- **Notch settings are more compact** — Slots sit in one row in notch order.
  Notch icons are small buttons beside their title, and changing one shows the
  notch for a moment. Appearance is now called Notch Style.
- **Import brings everything back** — Importing a config restores all four tabs,
  and Chap asks before replacing changes you haven't saved.

### Fixed

- **Typed sizes stay put** — Picking a preset or another display no longer saves
  a width or height you were still typing.

## [2.19.7] — 2026-11-03

### Changed

- **Q&A moved into Settings** — The status menu stays focused on actions you use
  often. Open Settings and click the new Q&A button beside User Guide instead.
- **A little more room for Settings** — The minimum width is now 860 points so
  the four tabs, User Guide, Q&A, app actions, and Editing label never overlap.

## [2.19.6] — 2026-11-02

### Fixed

- **Follow Cursor makes the choice clear** — While Follow Cursor is on, the
  fixed Display picker is disabled. You can still click a screen in Preview to
  set that screen's window size.
- **Independent settings save independently** — An unfinished or invalid
  launcher draft no longer blocks changes made in General, Notch, or Tools, and
  those changes no longer save the draft by accident.
- **Layouts stay stable while updating** — A layout being opened or updated
  temporarily locks its name and window assignments until the operation ends.

### Changed

- **Set up the notch before turning it on** — Slots, screenshot folder, notch
  icons, and Appearance remain available while the Notch Launcher is off. Live
  appearance previews wait until you turn it on.

## [2.19.5] — 2026-11-02

### Fixed

- **External-drive files stay in Chap Drop** — Ejecting a drive now hides its
  items instead of forgetting them. Reconnect the drive and they return.
- **Status updates stay in step** — Timer, Keep Awake, Cover Screens, and layout
  changes no longer replace the status menu while it is open.

### Changed

- **App launches keep the UI responsive** — Chap now checks existing app windows
  away from the main thread before opening and positioning a new one.
- **Lighter shelf refreshes** — Screenshots and Downloads share one refresh
  cycle while the notch is open, avoiding duplicate folder scans.
- **Less work behind the scenes** — Unchanged shortcuts are no longer
  re-registered, and notch window helpers now share one implementation.

### Testing

- Quick Note and Cover Screens window tests no longer touch your note, saved
  window size, displays, or power state.

## [2.19.4] — 2026-10-22

### Fixed

- **Mirror turns off when it closes** — Closing the Mirror during its first
  camera connection can no longer let the camera start again in the background.
  Quickly reopening it also keeps the new preview running.
- **Quick Note saves what you see** — Opening a note no longer rewrites it, and
  rapid typing, deleting, or undoing cannot let an older save overwrite the
  latest text or show Saved too early.

### Changed

- **Lighter screenshot scans** — Chap filters files before reading their dates,
  reducing work when the screenshot folder contains many other files.
- **Clearer Settings controls** — Toolbar icons now have proper VoiceOver names
  and actions.
- **Housekeeping** — Removed unused design and website assets and brought the
  guide, architecture, flow, and permission copy in line with current behavior.

## [2.19.3] — 2026-10-21

### Added

- **Window sizes by shape** — Size presets are now a grid of window-shape
  thumbnails: a landscape row and a new portrait row with Sidebar, Tall,
  Document, and Half. Hover a shape to see it in the preview, click to use it.
  Focus left the list; items already using it keep the same size.

### Changed

- **Tidier launcher settings** — Display, Follow Cursor, Reuse Existing Window,
  and Size now sit together under Window, and the preview is a single box.
  Inputs are shorter, and layouts follow the same look.
- **Screenshot folder moved** — It now lives in Settings → Notch → Screenshots,
  next to the shelf that uses it.

### Fixed

- **Settings tabs no longer overlap** — Shrinking the Settings window stops
  before the bottom tabs cover the ? and ⋯ buttons.

## [2.19.2] — 2026-10-20

### Added

- **Find your screenshot folder** — Settings → Tools → Screenshots shows which
  folder the shelf reads. **Change…** opens the macOS Screenshot app; pick
  Options → Other Location… to choose or make a folder, and Chap follows along.
  Chap only reads that setting. If screenshots land on the Desktop, Chap lets
  you know other images there join the shelf too.
- **A seal that wanders** — During Cover Screens, the seal on your other
  displays drifts slowly around the screen like a screensaver and bounces off
  the edges. With Reduce Motion on, it stays put in the middle.

### Changed

- **Simpler Glass settings** — System, Light, and Dark are now three icons, sized
  and colored to match the rest of the Appearance section.

## [2.19.1] — 2026-10-19

### Changed

- **A full notch from the start** — New installs open with every slot filled:
  Screenshots, Downloads, Apps, To-do, Keep Awake, and Launchers. The two
  shelves start folded into icons beside the notch, so the dock opens tidy;
  click an icon to unfold one. Your own layout stays as you set it.
- **Fresh screenshots show up too** — Like Downloads, a folded Screenshots shelf
  opens by itself when you open the notch within 10 minutes of a new
  screenshot. Fold it again and it waits for the next one.

## [2.19.0] — 2026-10-19

### Added

- **Fresh downloads show up** — If you keep the Downloads shelf folded, it now
  opens by itself when you open the notch within 10 minutes of a download, then
  folds back the next time after that. Your folded setting stays as it is. Fold
  it again and it waits for the next download.
- **Welcome back** — When you lift Cover Screens, Chap greets you with
  "Welcome back" for a moment in the middle of the screen.

## [2.18.0] — 2026-10-17

### Changed

- **Tidier menu bar menu** — Sites, Apps, and Finder now have small headings
  instead of the same icon on every line, and apps show their own icons.
  Cover Screens shows its ⌥ shortcut, and Quick Note is in the menu too, so you
  can find it with the notch off. Layouts has one **Edit Layouts…** item that
  opens Settings instead of two nested lists. The bottom of the menu is one
  quiet group (Settings…, Q&A, Check for Updates…) above **Quit Chap ⌘Q**.
- **One name: Keep Awake** — The notch slot that was called Focus, the menu's
  Keep Mac Awake, and the pop-up now all say **Keep Awake**, so it's clear they
  are the same session (and not macOS Focus). Your last choice on the dial
  carries over. The slot is a little wider so the name fits, and its dial now
  sits in the middle with even space above and below.

## [2.17.1] — 2026-10-16

### Changed

- **Workspaces are now Layouts** — The feature that saves and restores your
  window arrangement is called Layouts everywhere: the notch tab, the status
  menu (Layouts → Capture Layout…), and Settings. Nothing to redo: your saved
  layouts and the last tab you picked carry over, and the file moves to
  `Layouts.json` on first launch. The Workspace window size stays as it is.
- **Lighter Layouts tab** — Layout icons are now the same size as the app icons
  on the Apps tab and sit closer together, with a little more room between rows.
  Long names are shortened; point at a tile to see the full name. Together with
  the shorter tab name, this makes the Apps slot narrower.
- **Clearer headings** — Settings → Notch → Layout is now **Slots**, and a
  layout's display map is headed **Preview**, so neither is mistaken for the
  feature.

## [2.17.0] — 2026-10-16

### Added

- **Swipe between tabs** — In the Launchers, Apps, and Focus slots, swipe left or
  right with two fingers on the trackpad to switch tabs (Focus ↔ Timer too). Clicking still works, and now
  the empty part of the title row switches too, so there's no tiny icon to aim
  for. Settings still open only from the ›.

## [2.16.4] — 2026-10-16

### Changed

- **Calmer empty To-do** — An empty To-do slot now shows a quiet note and an
  Add to-do button in the middle instead of one line at the top. Click anywhere
  in it to start typing.

## [2.16.3] — 2026-10-16

### Fixed

- **Even Sites and Finder lists** — Sites and Finder rows now line up with the
  To-do rows, with the same space above and below, instead of leaving a gap
  at the bottom.

### Changed

- **To-do fits your words** — The To-do slot widens to fit your longest item, up
  to a point, and narrows when the list is short. It settles each time you open
  the notch, so nothing shifts while you type.
- **Tidier app grid** — Up to four apps sit in a 2 × 2 grid; five or six use
  three columns.
- **Simpler pop-up** — The Time's up and Keep Awake pop-ups show Chap right on
  the card, without the blue box around it.

## [2.16.2] — 2026-10-16

### Changed

- **Roomier tab slots** — The Launchers and Apps slots leave a little more space
  between their title row and the items below, while still lining up with the
  other slots at the bottom.

## [2.16.1] — 2026-10-16

### Changed

- **No more surprise Settings** — In the Launchers and Apps slots, the current
  tab's name no longer opens Settings. Point at it and click the › beside it
  instead, so a slip while switching tabs keeps the notch open.

## [2.16.0] — 2026-10-16

### Changed

- **Apps and Workspaces share a slot** — The Apps slot now has two tabs: your
  app icons and your Workspaces. Both are icon tiles, so the slot keeps its shape
  when you switch. Apps now sit in three columns, two rows.
- **Launchers is lists only** — Launchers keeps Sites and Finder. Apps moved back
  to their own slot, where an icon grid fits without empty space beside it.
- **Every widget fits** — Screenshots, Downloads, Launchers, Apps, Focus, and
  To-do fill the six slots exactly.

### Removed

- **Separate Sites, Finder, and Workspaces widgets** — They live on as tabs.
  Your layout updates in place: the first Sites or Finder slot becomes Launchers,
  a Workspaces slot becomes Apps, and any slot left over turns empty.

## [2.15.2] — 2026-10-16

### Changed

- **One-line Launchers tabs** — The Launchers title is now the tab bar itself:
  the tab you're on shows its icon and name, and the others show just an icon
  (▢ Sites  ■  ▤). Click an icon to switch; click the current one again to open
  its settings. The same icon no longer appears twice, so the slot is narrower.

## [2.15.1] — 2026-10-16

### Changed

- **Slimmer Launchers slot** — The Launchers slot is now as narrow as a Sites or
  Finder slot, sized to the widest of its tabs, so the notch takes less room.
  It still keeps the same width when you switch tabs, and the title and its tab
  icons never crowd each other.

## [2.15.0] — 2026-10-16

### Added

- **Launchers slot** — One notch slot now holds Sites, Apps, and Finder. Switch
  with the icons at the right of its title; Chap remembers the last one. With it,
  every widget fits in the six slots. The roomier slot keeps names and shortcut
  keys apart, and it doesn't change size when you switch. Separate Sites, Apps,
  and Finder slots still work as before.

## [2.14.6] — 2026-10-15

### Changed

- **A quieter To-do** — The To-do slot drops its boxes, capsule, and progress
  line. The title reads "2 left" in plain text, Clear shows only while you hover
  the slot, finished items are simply gray and struck through, and Add to-do is
  plain text.

## [2.14.5] — 2026-10-15

### Fixed

- **Typing in Quick Note** — Quick Note takes your typing and Esc again. In
  2.14.4 the new window couldn't receive the keyboard, so the note stayed empty
  and Esc did nothing.

### Changed

- **Rounded Quick Note** — The Quick Note card has the same soft corners as a
  macOS window, with a light outline and a shadow that follows them.
- **Badges that match the notch** — The Timer and Drop badges beside the notch
  now curve like the notch itself, and the seam where they meet it is gone.

## [2.14.4] — 2026-10-15

### Changed

- **Quick Note card** — Quick Note is now a plain, opaque Chap card with its own
  header: title, character count, Copy, Backups, and ×. No system title bar or
  see-through glass, so the note reads clearly in Light and Dark. Drag the header
  to move it and the edges to resize; Esc still closes it.

## [2.14.3] — 2026-10-15

### Changed

- **Quick Note, more Chap** — Quick Note now uses a Chap Glass window surface
  while keeping the familiar macOS traffic lights, resizing, and window drag.

### Fixed

- **Shortcut conflicts** — A launcher shortcut can no longer take a key assigned
  to Quick Note or Cover Screens. Chap keeps the previous launcher key and shows
  a red explanation; the same rule also protects saved and imported settings.

## [2.14.2] — 2026-10-14

### Fixed

- **Smooth timer handoff** — When the notch dock closes with a timer running,
  its time badge now joins the closing black strip right away instead of popping
  in after the dock has gone.

## [2.14.1] — 2026-10-14

### Changed

- **Focus & Timer, one dial** — Timer now lives in the Focus notch slot. Click
  the timer icon in its title row, drag the same dial to choose 5–60 minutes,
  then press Start. Focus keeps its 1–12-hour Keep Mac Awake dial.
- **Keeps your layout** — An existing Timer slot becomes a Focus slot when Chap
  updates. If you already placed Focus, the old Timer position becomes empty so
  your other slots do not move.

## [2.14.0] — 2026-10-14

### Added

- **Timer** — Start a countdown from Timer in the status menu (5 minutes to an
  hour) or from a new notch Timer slot (5-minute steps, up to 3 hours). While it
  runs and the notch is closed, the time left sits just left of the notch. When
  it ends, Chap plays a sound and shows "Time's up". One timer at a time; it
  lives in memory only and doesn't keep the Mac awake.

### Fixed

- **Undo in Quick Note** — ⌘Z undoes and ⇧⌘Z redoes typing in Quick Note, the
  To-do list, and Settings text fields. Chap's hidden Edit menu had no Undo or
  Redo, so the shortcuts did nothing.

### Changed

- **Q&A: apps on another desktop** — Explains why a workspace can't move windows
  between desktops (Spaces) and how to assign an app to This Desktop or All
  Desktops from its Dock icon.

## [2.13.5] — 2026-10-13

### Changed

- **Workspaces as icons** — The notch Workspaces slot is a two-column grid like
  Apps: each workspace shows up to four of its app icons together, with its name
  underneath. A dashed + tile captures a new one.

## [2.13.4] — 2026-10-13

### Changed

- **Workspaces title opens Settings** — Click the Workspaces title in the notch,
  like the Sites, Apps, and Finder titles, to edit your workspaces in
  Settings → Launchers.
- **Progress while a workspace opens** — The notch row and the Open and Update
  Positions buttons show a spinner while Chap places windows, and only one
  workspace opens at a time.
- **Minimized windows come back** — Opening a workspace brings a minimized
  window out of the Dock and places it.
- **Keyboard** — The display menus and capture rows take focus; ↑↓ in the
  Settings sidebar moves through Workspaces too.

### Fixed

- **Alerts stayed hidden** — Messages about a workspace that could not be fully
  placed opened behind the apps Chap had just brought forward. They now come to
  the front and name the apps Chap couldn't place.
- **Update Positions** no longer reports success when saving failed, and keeps a
  window set to Follow Cursor on Follow Cursor.
- **Windows stay on screen** — A window saved smaller than its app allows is
  grown to the app's minimum size without being pushed off the display.
- **Capture Workspace re-reads the screen** when you choose it while the window
  is already open, and skips hidden (⌘H) apps.
- **Display lists follow your monitors** — Plugging in or unplugging a display
  updates the menus in Settings and Capture Workspace.
- **Removing a workspace in Settings** selects the next one instead of leaving
  the page empty.

## [2.13.3] — 2026-10-13

### Added

- **Workspaces in Launchers** — Settings → Launchers has a Workspaces section
  below URL, App, and Finder. Select a workspace to rename it, see its windows
  laid out on each display, move a window to another display, leave one out,
  open it, or delete it. Edit Workspace in the menu and the notch opens this page.
- **Update Positions** — Arrange a workspace's apps again and save where their
  windows are now, without capturing a new workspace.

## [2.13.2] — 2026-10-13

### Added

- **Edit a workspace** — Workspaces → Edit Workspace (or right-click a row in the
  notch) reopens the capture window for that workspace: rename it, leave out
  windows, or move a window to another display.

### Fixed

- **Removing a workspace works** — Remove Workspace now brings its confirmation to
  the front instead of opening it behind other apps, and the notch row offers
  Remove… on right-click.

## [2.13.1] — 2026-10-13

### Added

- **Choose the display** — With more than one screen, each window in Capture
  Workspace has a display menu: send it to any connected display, or to Follow
  Cursor. Its relative size and position come along.

### Fixed

- **Cleaner minimaps** — A window touching the edge of its screen no longer
  draws its outline on top of the preview's frame.

## [2.13.0] — 2026-10-13

### Added

- **Workspaces demo** — Arrange standard app windows, capture their display-relative frames, and restore the layout from the status menu or a new notch widget. Workspaces stay in a separate local file and ambiguous windows are skipped instead of guessed.

## [2.12.4] — 2026-10-13

### Changed

- **A clearer To-do** — The notch checklist now shows how many items are left,
  keeps progress and Clear together, gives each state more breathing room, and
  leaves Add visible so an empty row never looks broken.

## [2.12.3] — 2026-10-13

### Changed

- **Under the hood** — Mascot colors now come from one place, the two largest
  notch view files are split by role, and settings save through a single
  `Config` instead of long argument lists. No visible changes; the build is now
  warning-free.

## [2.12.2] — 2026-10-13

### Changed

- **A livelier companion** — On extra screens under Cover Screens, Chap now flicks
  its tail every few seconds instead of every 7–12, so you can tell it is there.
  The seal on the notch strip keeps its calmer pace.

## [2.12.1] — 2026-10-13

### Changed

- **Chap keeps you company instead of swimming** — On extra screens under Cover
  Screens, the swimming seal is replaced by the notch strip's seal, resting in the
  middle and flicking its tail now and then.

## [2.12.0] — 2026-10-13

### Added

- **Chap swims on your other screens** — When Cover Screens covers more than
  one screen, the built-in display keeps the clock and the napping seal, and every
  other screen shows Chap swimming slowly across a dark waterline. With Reduce
  Motion on, it floats still in the middle.

## [2.11.5] — 2026-10-13

### Changed

- **Seal icon face, lowered** — The eyes and mouth on the Seal menu bar icon also
  sit one pixel lower, so the face sits in the middle of the bolder outline.

## [2.11.4] — 2026-10-13

### Changed

- **Seal icon face recentered** — The eyes and mouth on the Seal menu bar icon
  sit one pixel further right, so they no longer look pushed to the left by the
  bolder outline.

## [2.11.3] — 2026-10-12

### Changed

- **A lighter face on the Seal menu bar icon** — The outline stays bold, but the
  eyes and mouth go back to thin lines so the face does not clump together.

## [2.11.2] — 2026-10-12

### Changed

- **Bolder Seal menu bar icon** — On Retina screens the seal's outline is now
  three pixels thick instead of two, at the same size, so it is easier to see
  in the menu bar. It stays crisp, and 1x screens keep the one-pixel line.

## [2.11.1] — 2026-10-12

### Changed

- **The Seal menu bar icon is drawn in outline** — Only the seal's lines, eyes,
  and mouth are drawn, so it reads as a seal instead of a blob. Like other menu
  bar icons it is black on a light menu bar and white on a dark one, and turns
  Chap blue while Keep Mac Awake runs.

## [2.11.0] — 2026-10-12

### Changed

- **Lights Out is now Cover Screens** — The name says what it does. The menu
  reads Cover Screens / Uncover Screens, and your ⌥ shortcut and notch icon
  setting carry over.
- **Tap ⌥ to come back** — Uncover your screens by tapping ⌥ Option by itself;
  there is no unlock key to set anymore. Letting go of ⌥ from ⌥L, or holding ⌥
  with another key, does not count. Forgot? Press any key 10 times quickly.
- **Notch Icons** — The Settings → Notch section for the Mirror, Quick Note, and
  Cover Screens icons is now called Notch Icons instead of Top Strip.

### Added

- **A message on the cover** — Write a line such as "Back in 10 minutes" in
  Settings → Tools → Cover Screens and it shows under the clock while your screens
  are covered.

## [2.10.1] — 2026-10-12

### Changed

- **Settings, sorted by what each one is about** — General now reads App (Open
  at Login, updates), Launching (Option-key triggers, Guide Window), and Menu Bar.
  Mirror moved out of Tools: it lives only in the notch, so its switch and a
  Camera Access button share one row in Notch → Top Strip. Tools now holds just
  the features that work without the notch, Quick Note and Lights Out.

## [2.10.0] — 2026-10-12

### Changed

- **Settings, reorganized** — General keeps only what is about the app itself
  (Startup, Shortcuts, Menu Bar). Notch keeps only how the notch looks (Launcher,
  Layout, Top Strip icon switches, Appearance). A new Tools tab holds each
  feature's own settings: the Quick Note shortcut and a Backups button, the Lights
  Out shortcut and unlock key, and the Mirror's camera privacy link. Every row now
  shares one shape: title and a one-line note on the left, the control on the
  right, with longer help in tooltips.
- **⌥N works without the notch** — The Quick Note shortcut no longer depends on
  the notch launcher or its strip icon being on; clear the key to turn it off.

## [2.9.4] — 2026-10-12

### Changed

- **Switch and shortcut on one row** — In Settings → Notch → Top Strip, Quick
  Note and Lights Out each fit on one row: title and a short note, then ⌥ and the
  key, then the switch. Lights Out's ⌥ key can now be changed there too (it also
  stays in Settings → General). Turning the Lights Out icon off keeps ⌥L working.
- **Tidier key boxes** — The one-letter key boxes no longer stretch or push the
  letter off center.

## [2.9.3] — 2026-10-12

### Added

- **⌥L for Lights Out** — Press ⌥L anywhere to cover your screens. Change the key
  or clear it to turn it off in Settings → General → Lights Out. A site or Quick
  Note already using the key keeps it, and Settings says so.
- **Chap naps for real** — On the Lights Out cover the seal now sleeps: z's drift
  up one at a time, its brightness rises and falls like breathing, and now and
  then it flicks its tail as if dreaming. The seal stays in place, and it holds
  still with Reduce Motion on.

### Changed

- **One-line shortcut settings** — The Quick Note and Lights Out shortcuts are a
  single row each (title, ⌥, key); the explanation moved to the tooltip, and a
  clash shows as a short red note on the same row.

## [2.9.2] — 2026-10-12

### Changed

- **Brighter Lights Out** — The napping seal, the time, and the "Press Esc"
  hint on the cover are now easy to read instead of barely visible.

## [2.9.1] — 2026-10-12

### Added

- **Lights Out from the notch** — A moon icon at the right end of the notch's
  black strip, beside Quick Note, turns Lights Out on. The notch is covered once
  the screens go dark, so you come back with Esc (or your chosen key) as before.
  Hide the icon in Settings → Notch → Top Strip; the menu bar item stays.

## [2.9.0] — 2026-10-12

### Added

- **Lights Out** — Step away and cover every screen in black. Turn it on from the
  menu bar; press Esc to come back, or pick another key in Settings > General. If
  you forget the key, pressing any key five times quickly lifts the cover. While
  it is up, Chap keeps the display awake on its own, so it works with or without a
  Keep Mac Awake session and stays up after a session ends. Keys and clicks are
  swallowed so nothing lands in the apps underneath, ⌘Tab can't bring another app
  forward behind it, and Chap's own shortcuts and the notch dock stay closed until
  you come back, at which point the app you were using is in front again. The
  main screen shows the time with Chap napping. It is a cover, not a lock: it asks
  for no password, and quitting Chap lifts it — use macOS Lock Screen (⌃⌘Q) to
  secure your Mac.

## [2.8.6] — 2026-10-12

### Added

- **The notch launcher works without a notch** — On a Mac with no notch, point at
  the top middle of the menu bar and the same dock opens. Nothing is drawn up
  there until you do, so the menu bar stays clear and its clicks still belong to
  your apps; the black strip takes the height of the menu bar, and the Chap Drop
  badge stays off on those screens.

### Fixed

- **The Focus HUD seal holds still** — The z no longer pushes the seal down when
  a session ends; it fills the margin above the seal, so starting and ending a
  session show Chap in the same place.
- **The Focus HUD belongs to the notch** — The overlay now appears only on the
  built-in display with the notch. On a notchless Mac the sound and the blue
  status icon carry the feedback.

## [2.8.5] — 2026-10-12

### Fixed

- **The guide matches the app** — The built-in Q&A still described a coffee cup
  in the Keep Awake overlay; it now describes Chap the Seal. It also notes that
  the Max size preset fills the full height left by the menu bar and Dock, and
  that the seal beside the notch is the same drawing as the app icon. README and
  the website follow.

## [2.8.4] — 2026-10-12

### Changed

- **Chap in the Focus HUD** — The center overlay that appears when Keep Awake
  starts or ends now shows the pixel seal instead of a coffee cup: awake with its
  tail up when Focus starts, asleep with a z when it ends.
- **Max fills the height** — The Max size preset now uses the full visible height,
  so a Max window has no gap above or below (width stays at 94%).
- **Pixel seal app icon** — The app icon is now Chap the Seal drawn as pixel art,
  resting on a thin waterline, so the icon and the seal beside the notch are the
  same character. It is generated from the mascot sprite
  (`assets/icons/make-app-icon.swift`), and the website icon follows.

## [2.8.3] — 2026-10-12

### Added

- **Esc closes Quick Note** — Press Esc in the note window to close it, even
  while the cursor is in the note. Whatever you typed is saved first.

## [2.8.2] — 2026-10-12

### Added

- **⌥N opens Quick Note** — Press ⌥N anywhere to open the note window under the
  notch. Change the key or clear it to turn it off in Settings → Notch → Top
  Strip. It works while the notch launcher and the Quick Note icon are on; if a
  site already uses the key, the site keeps it and Settings says so.

## [2.8.1] — 2026-10-12

### Changed

- **Quick Note opens under the notch** — Clicking the note icon in the black strip
  now folds the dock and opens the floating note window attached just below the
  notch, instead of turning the widget row into a note. Drag it anywhere after
  that; Chap remembers its size and starts under the notch each time.
- **Focus dial on the website** — The homepage notch demo now uses the same dial
  as the app.

### Added

- **Quick Note backups** — Before saving over your note, Chap keeps the previous
  version in `~/Library/Application Support/Chap/QuickNote Backups/` (at most
  every 10 minutes, and right away when a long note loses more than half its
  text, such as after Select All → Delete). The newest ten are kept. Show Backups
  in the note window opens the folder.

### Fixed

- **A note Chap can't read is never overwritten** — If the note file can't be
  read, Chap moves it to `QuickNote Backups/QuickNote.unreadable-<time>.txt`
  instead of showing an empty note you could type over; if it can't move it, the
  note stays read-only. A failed save now shows "Couldn't save" instead of
  "Editing".

## [2.8.0] — 2026-10-08

### Changed

- **Even strip icons** — Every icon in the black strip (folded shelves, Drop,
  Mirror, Quick Note) now shares one size and weight, a touch larger than before.
- **Calmer Notch settings** — Settings → Notch is grouped into Layout (the Default
  Screenshots and Downloads slots and the widget slots side by side, with only the widgets you haven't placed below), Top
  Strip (Mirror and Quick Note, each with one line of help), and Appearance, with
  shorter notes.
- **Quieter Add row** — The To-do add row shows only a faint + until you point at
  it (or the list is empty).

### Added

- **Focus dial** — Focus is now a dial: a long arc with a flat, open bottom.
  Drag around it to set 1 to 12 hours (Chap remembers your last setting) and click
  the center to start. While Focus runs, the same arc winds down with the time left;
  click the center to stop.
- **A satisfying check** — Checking off a to-do bounces the circle into a check,
  draws the strikethrough across, taps the trackpad, and the seal on the strip
  flicks its tail. A small ring by the title fills as you finish items, and when
  everything is done the slot says "All done." with Back (to uncheck something)
  and Clear; a small Clear also sits by the title whenever something is done. Nothing clears on its own. Clearing from All done goes straight back to an
  empty list; clearing only some items leaves a small Undo by the title for a few
  seconds.
- **To-do slot** — A short checklist for the notch. Place it in slot 3–6, click
  Add and type, press Enter to add the next one, and click a circle to check it
  off; finished items stay in place, checked, until you clear them. Double-click to edit;
  hover a row and click × (or right-click) to delete. Up to four items, so it fits at a glance; clear finished
  ones to make room. Kept only on this Mac.

## [2.7.2] — 2026-10-07

### Changed

- **Fixed shelf slots** — Screenshots always sits in slot 1 and Downloads in slot 2.
  In Settings → Notch they can no longer be dragged or swapped; click either to
  turn it on or off. The other four slots work as before.
- **Website demo** — The homepage notch demo now shows Chap the Seal on the strip
  and a working Focus ring, in the app's slot order.

## [2.7.1] — 2026-10-06

### Changed

- **Chap Drop remembers originals** — Dropping a file no longer copies it. Chap
  keeps a reference to the original, so it takes no extra space, follows the file
  if you move or rename it, and lets it go if you delete it. Items from temporary
  places (like an image dragged from a browser) are still copied so they don't
  vanish, and files kept by earlier versions stay. Removing an item from Chap Drop
  never deletes the original.
- **Focus ring** — The Focus slot is one ring now. Off, the ring holds the bolt
  and "Chap on"; press the ring to start (pick 1h, 4h, or 8h below it). On, the
  same ring fills blue with the time left and empties as it runs, with no extra
  caption; hover shows "Chap off", press to stop. Calmer than the big button, and
  the time left is visible at a glance.
- **Quick Note saves when you click away** — Click anywhere outside the note (or
  switch apps) and the cursor leaves and the note saves at once. The bottom-right
  corner shows "Editing" while you type and "Saved" with the time (or date) after.
- **Shelves stay on the left** — The first two notch slots are now for the
  Screenshots and Downloads shelves. A folded shelf becomes an icon left of the
  notch, so it now always opens on the same side. Existing layouts move the
  shelves to the front and keep everything else in order.

### Fixed

- **Settings survive a version mismatch** — An older Chap opening settings saved
  by a newer one (for example the new Seal menu bar icon) no longer resets
  everything: unknown icon choices fall back to the default icon and the rest of
  your settings load. If Chap ever can't read the file at all, it now keeps the
  original untouched as `~/.chap.json.unreadable-<time>` and tells you where.

## [2.7.0] — 2026-10-06

### Added

- **Seal menu bar icon** — Settings > General now offers Chap the Seal as a menu
  bar icon, next to the default icon and the lightning bolt. Like the others it
  follows the menu bar's light or dark look and turns Chap blue during Keep Mac
  Awake.

### Changed

- **Meet Chap** — The pixel seal now has a name, and it's Chap: the friend from
  "Hi, I'm your chap." The in-app Q&A introduces it that way.
- **One row style** — Sites, Finder, and Downloads rows now share one look: a
  12pt name with the shortcut or age on the right. Icons appear only where they
  tell rows apart (file icons in Downloads, app icons in Apps), not repeated
  under a title that already has one.
- **Tidy empty shelves** — With no screenshots, the Screenshots slot folds into
  its strip icon on its own and comes back when you take one. An empty Downloads
  slot says so in one short line and narrows to its title.
- **A real Chap on button** — Focus is a decision, so the slot is built around
  it: pick 1h, 4h, or 8h (Chap remembers your last pick), then press one big blue
  "Chap on" button that presses in and gives a trackpad tap. While it runs you
  see the time left, a bar of how much remains, and a quiet "Chap off". The slot
  is slimmer, and Downloads gets the room (200pt) so names show in full.
- **The seal dives in** — Press Chap on and the seal on the strip hops, splashes
  into the water, and pops back up, then wags its tail while Focus runs. It
  holds still with Reduce Motion on.
- **Seal on the strip** — The seal's place is always the left of the black strip,
  so the strip is balanced on both sides; the Focus slot shows the bolt and time.

## [2.6.0] — 2026-10-06

### Added

- **Collapsible shelves** — Collapse Screenshots or Downloads from the chevron at
  the end of its title (or right-click → Collapse) and it folds into a small
  white icon on the left of the notch's black strip, mirroring Drop, Mirror, and
  Quick Note on the right. The dock narrows to the slots that remain. Click the
  icon to bring the shelf back. Chap remembers this on this Mac.
- **Full download names** — Rest the pointer on a Downloads row whose name is cut
  short and the full name appears right over it, the way macOS expands a
  truncated cell.

### Changed

- **Panel color to the corners** — In every style, the black strip now fades out
  before the dock's top corners, so the panel color (Mist, any Custom color, or
  Glass) meets the top of the screen there, as Glass already did.
- **Calmer dock** — Notch slots are no longer split by vertical lines; a wider
  28pt gap and each slot's title keep them apart.
- **No strip countdown** — The black strip no longer shows the Focus timer. When
  the Focus slot isn't showing, the strip seal stays awake and wags its tail
  while Focus runs; the time left is in the Focus slot and the status menu.

## [2.5.0] — 2026-10-05

### Added

- **Chap the Seal** — Chap's pixel mascot, a baby seal, now rests on the left of
  the notch's black strip. It flicks its tail when you open the notch and now and
  then while it stays open (never with Reduce Motion on), and steps aside for the
  Focus timer while Focus runs.
- **Seal in Focus** — The Focus slot shows the seal instead of the big bolt: it
  sleeps with a rising z while Focus is off, wakes with a tail flick when Focus
  starts, wags its tail the whole time Focus runs (slower once drowsy), blinks
  while it keeps watch, and gets drowsy in the last 30 minutes.
  While the Focus slot is showing, the strip's left side stays empty (no second
  seal, no duplicate clock); in Quick Note mode the strip shows them again.

### Changed

- **Scrollable shelves** — Screenshots and Downloads now keep up to twelve items.
  Four show at a glance; scroll with the trackpad or wheel for the rest. There is
  no scroll bar, only a soft fade at the bottom when more is below.
- **Centered shelf folders** — Clicking the Screenshots or Downloads title opens
  that folder in a Finder window at the Standard size, centered on the screen
  with the pointer, like any Finder launchable.
- **Slimmer Downloads slot** — File names in the Downloads slot are 10pt and the
  slot is 160pt wide instead of 200pt, so the dock is narrower while names show
  about as much as before. Sites and Finder lists stay at 13pt.

## [2.4.2] — 2026-09-29

### Changed

- **Mist panel preset** — Custom panel color presets are now Black and Mist (`#E8ECF8`, a soft blue-gray light), replacing the Guide blue swatch. Any color stays available from the color picker.
- **White strip widgets** — The Drop, Mirror, and Quick Note icons in the notch's
  black strip are white again; only an open tool turns blue. Section icons keep
  the soft Chap blue.

## [2.4.1] — 2026-09-29

### Fixed

- **Live Focus timer** — Turning Focus on or off while the notch is open now shows
  or hides the timer in the notch's top strip right away, without reopening it.

### Changed

- **Greeting** — The welcome screen now says "Hi, I'm your chap."
- **Brand-blue notch icons** — Section and strip icons in the notch use a soft
  Chap blue (lighter on dark backgrounds) while text stays neutral.

## [2.4.0] — 2026-09-29

### Added

- **Focus Mode widget** — A lightning-bolt notch slot for Keep Mac Awake. Chap on
  with 1h, 4h, or 8h; while it runs, the bolt pulses and a countdown shows how
  long is left, from "Fully charged" down to "Landing soon". Chap off to stop. It
  is the same session as Keep Mac Awake in the menu, and the timer in the notch's
  top strip now uses the same bolt instead of a coffee cup.
- **Window icon for Sites** — URL launchables use a browser-window icon in the
  menu, the notch, and Settings, so the lightning bolt now means Focus only.
- **Downloads widget** — A new notch slot shows your four newest downloads with
  their file names and how long ago they arrived. Click to open, drag a file out,
  or right-click to share it or show it in Finder. Click the title to open
  Downloads. Files still downloading are hidden. macOS asks once for access to
  the Downloads folder.
- **Quick Note window** — Open the note in its own floating, resizable window
  from the note toolbar. It stays above other windows while the notch is closed
  and remembers its size and position.

### Changed

- **Your chap in the menu bar** — Chap now introduces itself as a friend: the
  welcome screen says hello, About and the website share one line, and a new
  BRAND.md keeps Chap's voice consistent.
- **Roomier Quick Note** — Clicking the note icon now turns the widget row into a
  wide note across the notch, with a character count and a copy button. Click ×
  or the icon again to return to your widgets.

## [2.3.0] — 2026-09-29

### Added

- **Share dropped files** — Hover a file in Chap Drop and click the gray share
  button (top left) to send it with AirDrop, Messages, Mail, and more. Right-click
  a file for Open, Share…, Show in Finder, and Remove.

### Changed

- **Quick Note in the top strip** — Quick Note moved out of the widget slots to a
  note icon right of Mirror in the notch's black strip. Click it and the note
  opens just below, ready to type. Hide it with Show Quick Note Icon in Settings.
- **Minimum notch width** — The open notch is at least 640pt wide and centers the
  widget row, so a few widgets no longer squeeze it against the notch.
- **Drop box always visible when open** — The open notch shows the Drop box in
  the strip even when it is empty (without a count), so Mirror and Quick Note
  keep a fixed place. The closed notch still shows the badge only when files are
  kept.
- **Screenshot times on the right** — Each screenshot row keeps the thumbnail on
  the left and aligns the time to the row's right edge.
- **Click away to close** — Clicking anywhere outside an open Quick Note or Mirror
  popup, or switching to another app, folds it away.
- **Tighter strip icons** — Mirror now sits right next to the Drop badge instead
  of leaving a wide gap.

## [2.2.2] — 2026-09-29

### Changed

- **Smaller Mirror preview** — The camera preview is narrower (144 × 108) and
  keeps your face centered.
- **Accurate help** — The in-app Q&A now describes choosing Glass appearance and
  material independently.

## [2.2.1] — 2026-09-29

### Fixed

- **Mirror crash** — Clicking the Mirror icon could quit Chap. The camera now
  starts only after its preview is connected, so the two no longer collide.

## [2.2.0] — 2026-09-29

### Added

- **Mirror** — A webcam icon in the black strip beside the notch, next to the
  Drop badge. Click it and your camera, flipped like a mirror, pops open just
  below the strip; nothing is recorded and Chap asks for camera access only the first
  time. Hide it with Show Mirror Icon in Settings → Notch.
- **Quick Note widget** — Type a plain-text note right in the notch. It saves
  as you type, shows when it was last saved, stays out of config export, and keeps the dock open while you
  write; press Esc or click elsewhere to finish.
- **Section dividers** — Thin vertical lines now separate the notch widgets.
- **App icons in the notch** — The Apps widget shows your apps as a two-column
  grid of icons that uses only the rows it needs, with the shortcut letter on
  apps that have one. Hover for the name; click to launch.
- **Six apps** — You can now add up to six apps (Sites and Finder stay at
  four), so the Apps icon grid can fill three rows.

### Changed

- **Add to the section you picked** — In Settings, click the URL, App, or Finder
  heading to highlight that section; + and ⌘N then add a new item there.
- **Finder naming** — The notch widget and section formerly called Folders are
  now called Finder, matching the Finder launch type in Settings and the menu.
- **More legible notch** — Text uses three sizes (13, 11, and 10pt), section
  icons share the heading color instead of competing blues, shortcut keys have
  stronger contrast, and every row lines up at the same height. Screenshots show
  a larger thumbnail and when they were taken ("5 min ago") instead of a cut-off
  file name. Clear Glass gets a light veil for contrast, and new setups default
  to Regular Glass.
- **Edit from the notch** — Click the Sites, Apps, or Finder title in the notch
  to open Settings with that list selected.
- **Plain app launch from the notch** — Clicking an app without a shortcut in
  the notch opens it as-is, without resizing. Apps with a shortcut, Sites, and
  Finder still open centered at their saved size, as do all status-menu and
  Option-shortcut launches.
- **Cleaner shortcut keys** — Sites and Apps show just the key (1, N). Hold
  Option while the notch is open and every keycap turns blue and shows the full
  shortcut (⌥1, ⌥N). Tooltips and VoiceOver always include Option.
- **Right-sized notch columns** — Each widget column now fits its content
  (Sites and Finder 112–170pt, Apps to its icon grid), making
  the dock noticeably narrower. Headings are brighter, the Apps title no longer
  carries an extra ⌥ key, and dropped files show as a compact row of icons with
  one-line names.
- **Six notch slots, no pages** — The notch now shows up to six widgets in one
  row, enough for every widget type, and the page dots and swipe from 2.1 are
  gone. Widgets placed on later pages move into the first free slots.

## [2.1.0] — 2026-09-29

### Added

- **Notch pages** — The notch now has twelve widget slots on three pages of
  four. When more than one page has widgets, dots between the notch and the
  widgets switch pages, and a horizontal trackpad swipe over the dock moves
  left or right. Existing four-slot layouts become the first page.
- **Open the screenshot folder** — Click the Screenshots title in the notch to
  open the folder where macOS saves screenshots.

### Changed

- **Glass material for any appearance** — Clear and Regular Liquid Glass can now
  be chosen with System, Light, or Dark appearance instead of being paired.
- **Notch defaults** — New configurations place Sites, Apps, Folders, and
  Screenshots on the first notch page.

### Removed

- **Shell launch type** — Chap now focuses on opening windows. On first launch,
  Shell launchables are removed after the original configuration is saved to
  `~/.chap.json.shell-scripts.bak`, and a one-time notice lists them. A Scripts
  notch slot becomes Screenshots (or Empty if Screenshots is already placed).
  Importing a file that contains Shell launchables is rejected unchanged.

## [2.0.1] — 2026-09-28

### Fixed

- **Keep Awake after sleep** — A session that ends while the Mac is asleep, for
  example with the lid closed overnight, now ends as soon as the Mac wakes, so
  the status icon returns to its normal color instead of staying blue. Sessions
  use wall-clock timing and an expired session ends quietly, without the sound
  or HUD.

### Changed

- **Interactive website demo** — The notch demo on the Chap site now opens on
  hover or tap, launches Option-shortcut windows that land centered, accepts
  files for Chap Drop, and offers a skippable four-step guided tour.

## [2.0.0] — 2026-09-26

### Added

- **Notch Launcher** — Optional four-slot command surface for Sites, Apps,
  Folders, Scripts, and recent Screenshots, with drag, context-menu, and
  VoiceOver configuration.
- **Chap Drop** — Drag files to the notch, keep local copies in Chap's private
  Drop folder, and open, drag out, or remove them from the dock's file row.
- **Liquid Glass** — Apple Clear/Regular Glass with System/Light/Dark appearance
  on macOS 26+, plus Custom color and opacity on macOS 14+.
- **Notch Keep Awake status** — Blue coffee icon and live `h:mm:ss` countdown in
  the open dock.

### Changed

- **Four launchables per type** — URL, App, Finder, and Shell lists are capped at
  four each to keep the menu and notch predictable.
- **Dedicated Notch settings** — Widget assignment, Custom appearance, and Glass
  previews now live in their own Settings tab.
- **Complete export** — Hidden-menu and notch choices are included in config
  export; import preserves the destination Mac's device-specific notch values.
- **Public website** — Rebuilt as a notch-first Chap 2 product experience.

### Improved

- **Responsive notch lifecycle** — Recalculates geometry after display,
  resolution, arrangement, and clamshell changes.
- **Non-blocking Drop pipeline** — Copies, folder scans, and thumbnail decoding
  run off the main thread with failure feedback and thumbnail caching.
- **Accessibility and contrast** — Keyboard and VoiceOver widget actions,
  accessible Drop file actions, adaptive Custom colors, semantic Glass text,
  and reduced-motion website behavior.

---

## [1.3.8] — 2026-09-23

### Added

- **Safe Quit** — Every Quit request now requires confirmation, with Cancel
  as the default. Confirmed quits release any active Keep Awake session.
- **Keep Awake status indicator** — Active sessions turn both Default and
  Lightning status bar icons Chap blue, returning them to normal when the
  session ends or expires.

### Improved

- **Accessibility readback safety** — Replaced an unsafe generic pointer
  conversion with typed Accessibility values, eliminating its Release warning.
- **Settings and documentation consistency** — Hidden menu state is included
  in manual validation, the settings close flow is simpler, and architecture
  and user guidance are current.

---

## [1.3.7] — 2026-09-22

### Added

- **Keep Awake quit confirmation** — Active sessions require an explicit
  "Quit Anyway" choice before Chap exits; Cancel is the default.

### Improved

- **Type-safe Accessibility readback** — Removed an unsafe generic pointer
  conversion and its Release compiler warning.
- **Settings consistency** — Manual validation now includes hidden menu
  sections, and the settings close flow was simplified without behavior
  changes.
- **Documentation refresh** — Updated architecture, distribution, menu,
  Sparkle, Keep Awake, and historical attribution guidance.

---

## [1.3.6] — 2026-09-22

### Fixed

- **Clearer empty shortcut field** — The compact Shortcut field shows a dash
  instead of the letter "T" when no shortcut is set, so it isn't mistaken
  for an assigned value.

---

## [1.3.5] — 2026-09-22

### Added

- **Persistent shortcut hints** — Settings > General always shows ⌥ .,
  ⌥ ,, and ⌥ (key) so they're easy to recall without checking Q&A.

### Improved

- **No more scrollbar in site settings** — Increased the settings window's
  minimum height and hid the scroll indicator in the site config panel.
- **About Chap moved** — Removed from the menu bar list; click the app icon
  in Settings > General to open it.

---

## [1.3.4] — 2026-09-21

### Improved

- **Quieter Keep Awake start sound** — Switched from Glass to Purr.
- **Leaner status bar menu** — Removed Restart from the menu bar list; it
  remains in the settings window's ⋯ menu.
- **Clearer tab name** — Renamed the "Launchables" settings tab to
  "Launchers".

---

## [1.3.3] — 2026-09-21

### Added

- **Keep Awake icon indicator** — The Lightning status bar icon turns theme
  blue while a Keep Awake session is active and reverts automatically when
  it ends or expires.

---

## [1.3.2] — 2026-09-21

### Improved

- **Keep Awake overlay** — Restyled with Chap's theme accent in the guide
  window's visual language and doubled the on-screen duration.

---

## [1.3.1] — 2026-09-21

### Improved

- **Keep Awake feedback** — Session start, stop, and expiry now show a brief
  centered coffee-cup HUD with a subtle system sound.
- **Compact menu settings** — Menu section visibility is a single row of
  URL / App / Finder / Shell chips in Settings > General.

---

## [1.3.0] — 2026-09-21

### Added

- **Keep Mac Awake** — Menu bar sessions (30 minutes to 12 hours) that keep
  the display awake via an IOKit power assertion; the menu shows remaining
  time and the assertion is always released on expiry, turn-off, or quit.
- **Curated menu** — Per-launch-type visibility toggles in Settings > General
  hide sections from the status bar menu while their Option shortcuts keep
  working.

### Removed

- **CPU-reactive lightning animation** — Removed the 1.2.0 status bar
  animation; leftover `statusBarAnimation` config values are ignored safely.

---

## [1.2.0] — 2026-09-21

### Added

- **CPU-reactive lightning icon** — The Lightning status bar icon can animate
  with CPU load (about 1 fps idle up to 20 fps under full load, sampled every
  3 seconds), with Pulse and Wobble styles selectable in Settings > General.
  CPU sampling runs only while a style is enabled. Speed mapping was adapted
  from [RunCat Neo](https://github.com/runcat-dev/RunCatNeo) (Apache-2.0); the
  feature was removed in 1.3.0.

### Changed

- **English-only product page** — Removed the Korean language toggle from the
  website.

---

## [1.1.16] — 2026-09-21

### Fixed

- **More reliable URL window reuse** — Transient Chrome automation failures
  during window reuse are retried once after a short delay instead of
  immediately falling back to the slower new-window path; permission denials
  still fall back right away.

### Improved

- **Clearer reuse diagnostics** — The underlying automation error is recorded
  in the system log when reuse is unavailable.

---

## [1.1.15] — 2026-09-10

### Improved

- **Deliberate Shell editing** — Saved Shell launchables re-enter edit mode
  only from a click inside the script editor; clicks elsewhere in the panel
  no longer enable editing. Other launch types keep whole-panel activation.

---

## [1.1.14] — 2026-09-04

### Fixed

- **Dark Mode Shortcut field** — The Shortcut input highlight now adapts to
  the system appearance, so its text stays readable in Dark Mode.

### Added

- **Minimum window size notice** — When an app enforces a minimum window size
  larger than the configured size, Chap explains the clamp and shows the
  app's minimum once per launchable and size combination per session.

---

## [1.1.13] — 2026-09-04

### Improved

- **Launcher maintainability** — Restructured the URL and App launch pipelines
  into named phases (baseline, launch, observe, report) with identical
  behavior, timing, and diagnostics.
- **Leaner internals** — Removed dead code, unified duplicated Accessibility
  readback helpers, and moved domain validation to a compile-time-checked
  regex literal.
- **Settings code organization** — Extracted the General tab into its own view
  file; no visual or behavioral changes.
- **Debug diagnostics housekeeping** — Debug builds prune resize diagnostics
  older than 14 days automatically.

---

## [1.1.12] — 2026-08-25

### Fixed

- **Saved Shell editor state** — Shell script editors now become visibly
  disabled after a successful save.
- **Locked saved script text** — Saved script text no longer accepts editing,
  selection, or keyboard focus until edit mode is enabled again.

---

## [1.1.11] — 2026-08-25

### Added

- **Configurable daily update checks** — A General setting controls automatic
  update checks; Sparkle's built-in scheduler checks once per day and shows
  update UI only when a newer version is available. Automatic downloads and
  installation remain disabled.

### Improved

- **Shell save confirmation** — Shell script saves now show a clear Saved
  confirmation after the editor is disabled.

---

## [1.1.10] — 2026-08-25

### Fixed

- **Shell save completion state** — Successful Shell script saves now exit edit
  mode, visibly disabling the editor and its Save button.
- **Recoverable save failures** — Validation and persistence failures keep the
  Shell editor active so users can correct the configuration and retry.

---

## [1.1.9] — 2026-08-24

### Improved

- **Explicit Shell script saving** — Added a dedicated Save button beneath the
  multiline Shell editor so Return remains available for script line breaks.
- **Validated manual saves** — Shell saves now use the same full configuration
  validation and warning flow as other user-triggered saves.

---

## [1.1.8] — 2026-08-24

### Fixed

- **Editable shell scripts** — Removed conflicting SwiftUI tap and focus
  coordination that could immediately release the AppKit script editor's first
  responder, preventing text changes in Shell launchables.
- **Script binding coverage** — Added a regression test that verifies AppKit
  text input reaches the bound Shell script value.

---

## [1.1.7] — 2026-08-23

### Improved

- **Clear reuse control** — The URL reuse setting now uses a dedicated window
  icon, stronger label hierarchy, and a compact single-row layout. Its full row
  dims when the launchable is not being edited.
- **Cleaner menubar actions** — "Check for Updates…" now sits directly above
  "Restart" in the menubar menu.

---

## [1.1.6] — 2026-08-23

### Improved

- **Clear URL reuse guidance** — The in-app Q&A now explains first-launch
  ownership, exact Chrome window reuse, session lifetime, and reset conditions
  in Korean and English.
- **Consistent product documentation** — README, import guidance, website
  history, release notes, and contributor instructions now describe the same
  Chap-owned window behavior.

---

## [1.1.5] — 2026-08-23

### Fixed

- **Chap-owned Chrome window reuse** — Each URL launchable now remembers only
  the Chrome app window it creates after reuse is enabled. User tabs, focused
  windows, and frontmost windows are never searched as fallback targets.
- **Safe reuse invalidation** — Tracked Chrome windows are discarded when the
  window closes, Chrome restarts, reuse is disabled, or the URL changes.
- **Session-scoped ownership** — The first launch opens a new Chrome `--app`
  window and links it only when exactly one new window ID is observed. Links
  remain in memory for the current Chap session and are rebuilt after restart.

---

## [1.1.4] — 2026-08-21

### Fixed

- **Exact Chrome reuse targeting** — URL reuse now applies bounds directly to
  the selected Chrome window ID instead of resolving a focused accessibility
  window, preventing other Chrome windows from being resized.

---

## [1.1.3] — 2026-08-21

### Fixed

- **Correct Chrome reuse placement** — Chap now preserves the Chrome window
  selected by URL reuse, preventing a separately active Chrome window from
  being resized instead.

---

## [1.1.2] — 2026-08-21

### Fixed

- **Reliable Chrome window reuse** — Chap now requests Chrome Automation
  permission directly and remembers the first opened Chrome window for each URL
  launchable during the current app session. This keeps reuse working after a
  login redirect changes the visible URL, while closed windows and Chrome
  restarts safely fall back to URL matching.

---

## [1.1.1] — 2026-08-21

### Fixed

- **Existing Chrome URL window reuse** — Chap now searches every tab, treats
  trailing-slash variants as the same URL, and waits for the matched window to
  become focused before applying its configured placement.

---

## [1.1.0] — 2026-08-21

### Added

- **Optional URL window reuse** — Each URL launchable can bring forward an existing
  Chrome window showing the same address and place it at the configured size and
  display instead of opening another window.
- **Curated product history** — The website now records major feature milestones
  without listing every patch release.
- **Chap product story** — The website connects Chap's seal-inspired name with
  fast Option-key access to apps, URLs, folders, and scripts.

### Improved

- **Roomier settings window** — The default Settings height accommodates the new
  URL option without unnecessary scrolling.

---

## [1.0.5] — Unreleased

### Added

- **Manual update checking** — New "Check for Updates…" menu item triggers a user-initiated Sparkle 2 update check. The updater uses EdDSA (ed25519) signature verification against the embedded public key. No automatic background checks, no scheduling, and no permission dialogs occur — updates are exclusively user-triggered.
- **Fail-closed updater architecture** — Sparkle starts only when both `SUFeedURL` (HTTPS) and `SUPublicEDKey` are present and valid in Info.plist. Incomplete or malformed configuration disables the menu item and prevents any network activity.
- **Appcast generation tooling** — `Scripts/generate-appcast.sh` signs notarized DMGs with the Sparkle CLI, validates XML well-formedness and required enclosure attributes (edSignature, version, url, length), and places the result at `docs/appcast.xml` for GitHub Pages deployment. The release script invokes it automatically when Sparkle CLI environment variables are set.

---

## [1.0.4] — Unreleased

### Added

- **Status bar icon selection** — New "Icon" submenu (immediately before Settings) lets you choose between Default (custom template image) and Lightning (SF Symbols `bolt.fill`). The selection updates the menubar icon immediately and persists as `statusBarIcon` in `~/.chap.json`. Existing configs without the field default to the original icon. The Accessibility-denied warning badge remains unaffected by this setting.

### Improved

- **Shortcut–site copy clarity** — English and Korean landing-page wording now says users press their configured shortcut, replacing the previous copy that referred to pressing a letter.

---

## [1.0.3] — 2026-08-18

### Added

- **Import format guidance** — When an import is blocked by validation errors, the failure alert now includes a "Show Expected Format" button that displays required fields, optional fields, and a minimal valid JSON example covering all four launch types. The reference is copyable so users can fix their file without consulting external documentation.
- **AppLauncher observation policy tests** — The `resizeObservationPolicy` predicate (timeout, post-resize grace, focused-fallback delay, Office detection) is now a pure function exposed for unit testing. `AppObservationPolicyTests` covers the full decision table from FLOW.md §7.2: normal vs Office apps, running vs cold-start, and end-of-observation predicates.

### Improved

- **Chrome prerequisite & onboarding UX** — Clearer messaging when Chrome is not installed or not configured, and improved English copy on the Accessibility permission alert to reduce ambiguity about what the permission enables.
- **Korean landing-page typography** — Adjusted font weights and letter-spacing on the GitHub Pages landing page for better Korean text rendering.

### Fixed

- No user-facing bug fixes in this release.

---

## [1.0.2] — 2026-08-14

Initial public release with Developer ID signing, notarization, and PKG/DMG distribution.

### Highlights

- Menubar launcher with URL, App, Finder, and Shell launch types
- Multi-monitor UUID-based display targeting with Follow Cursor mode
- AX API window centering with readback verification
- Serialized Chrome launch queue preventing window/request mismatch
- Validated import/export with atomic rejection on blocking issues
- Global hotkeys via RegisterEventHotKey (independent of Accessibility permission)
- PKG primary installer with signed DMG fallback
- GitHub Pages landing page
