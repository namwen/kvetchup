# Kvetchup: notes for Claude

Parametric backyard construction models in Ruby, built into SketchUp Pro (Mac,
SketchUp 2027). See README.md for the user-facing workflow.

## Architecture
- `lib/` and `rules/` are plain Ruby with no SketchUp dependency. The terminal
  runs them with macOS system Ruby 2.6, so don't use newer syntax (no
  numbered block params, `filter_map`, pattern matching, endless methods or `Data`).
- `lib/sketchup/` is the only SketchUp-dependent code. You can't run it from the
  terminal, so use `bin/kv sketchup <design>` to exercise it. That talks to the
  running SketchUp through `build/requests/` and exports scene PNGs you can Read
  to check the model visually.
- Project entry files (`projects/<p>/<p>.rb`) and design files are evaluated
  inside the `Kvetchup` namespace (`Kvetchup.eval_file`). They reference
  `Assembly`, `Lumber` and `Deck::Platform` unqualified, and anything they define
  is `Kvetchup::...`. Core files under lib/ use explicit `module Kvetchup`.
- Files are `load`ed, not `require`d, so SketchUp picks up edits on rebuild.
  Code must tolerate being reloaded.

## Conventions
- All lengths are inches (Float). Write them with `12.ft`, `5.5.inch`.
  Format them with `Units.ft_in` / `Units.inches`.
- Axes: x runs along the long side, y = 0 is the front, +y points to the back
  (the house, for decks), z = 0 is grade or floor. Things face -y.
- Lumber parts come from `Lumber.board` with actual dimensions, so cut lists
  are correct. Every part has a tag from `Tags`.
- Projects use each other only through their entry file's public assemblies
  (`use :benches`). Shared helpers belong in `lib/`. Dependencies never point
  from lib/ or rules/ into projects, and projects must not form a cycle.
- Rule tables cite `SOURCE` and carry `VERIFIED`. Never present unverified
  values as code-compliant. Structural checks are aids, not approval.
- Existing site elements (house, fence) are parts with `existing: true`. They
  are drawn but left out of cut lists. The site's coordinate frame and every
  site measurement, with its source, live in `projects/backyard/backyard.rb`.
- The repo is public. Anything that could identify the site (location,
  address, names) goes in the git-ignored `.env`, read through `Env`, with
  the key added to `.env.example`. Never write it into code, tests or docs.
- Looks are separate from geometry: a part names a material; the material's
  `texture:` names a generator in `lib/textures/` (plain Ruby, writes PNGs to
  `build/textures/`). Working scenes stay untextured; only Render scenes show
  textures. Lumber materials set `grain: true`; the renderer turns the
  texture so the grain follows each piece's longest dimension.
  `bin/kv sketchup info` dumps the open model's rendering options.
- Connectors (hangers, post bases) come from `lib/hardware.rb`: catalog
  dimensions and fasteners with a source URL per entry, placed as
  placeholder blocks with role `:hardware` (counted in the cut list's
  HARDWARE section). Take model numbers and sizes from the maker's page,
  never from memory.
- Third-party models live in git-ignored `assets/models/` (never commit
  them). `Parts.model` places one; Site code must skip it when the file is
  missing (`Parts.model_available?`). `bin/kv sketchup inspect FILE [OBJECT]`
  lists what a .skp contains, with thumbnails.
- `build/` is generated. Never edit it, and don't tell the user to hand-edit a
  generated .skp.

## Before finishing a change
- `bin/kv test`
- `bin/kv report <design>` for any design you touched
- If SketchUp is running: `bin/kv sketchup <design>`, then look at the images
