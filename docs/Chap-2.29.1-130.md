# Chap 2.29.1

## Fixed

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
