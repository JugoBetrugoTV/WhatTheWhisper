# WhatTheWhisper

A modern messenger for whispers: one thread per player, with history, search, pop-outs and
notifications. Runs on Retail, Mists, TBC, Vanilla and World of Warcraft: Forever.

## Download

WhatTheWhisper is distributed on
**[Wago Addons: What the Whisper](https://addons.wago.io/addons/what-the-whisper)** (install and update
it with the Wago app), in **[WowUp](https://wowup.io)** (Get Addons, via the WowUp Hub) and as a zip on
the **GitHub releases page** of this repository.

Manual install:

1. Download the zip and extract it to `World of Warcraft/_retail_/Interface/AddOns/` (or the folder of
   your classic client).
2. The folder must be named `WhatTheWhisper`.
3. Start the game or type `/reload`.

Open it with `/wtw` (or `/whatthewhisper`).

## Releasing

Releases are built by GitHub Actions:

1. Raise the version in every `*.toc` file and in `Core/Namespace.lua` (`ns.VERSION`).
2. Add a `## vX.Y.Z` section to `CHANGELOG.md`.
3. Push a tag `vX.Y.Z`.

The workflow checks that tag, TOC files and `Core/Namespace.lua` agree, checks manifests and locales
(`Tools/check_structure.py`), the Lua syntax and the behaviour tests (`Tools/test.lua`), packages
the addon (`.pkgmeta`) and uploads it to GitHub and Wago. One-time setup: the repository secret
`WAGO_API_TOKEN` (Wago → account → API keys) and the project ID in `## X-Wago-ID:` in every TOC file.

`python Tools/build_zip.py` builds the same zip by hand into `dist/`.

### WowUp Hub

The WowUp Hub lists the addon from its GitHub releases; no extra upload is needed. It reads the zip
and the packager's `release.json` from each release, the repository topics for the category, the
social preview image as icon (`.github/social-preview.png`, set by hand under Settings → Social
preview) and the images in `.previews/` of the tagged commit as screenshots (`.previews` is left
out of the zip).
