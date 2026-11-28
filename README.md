# Kvetchup

Parametric models for backyard construction projects, written as Ruby scripts
and built into SketchUp Pro. The scripts are the source of truth; SketchUp
files, images and cut lists are generated from them and can be rebuilt at any
time.

## Layout

```
lib/          Shared library: lumber sizes, parts, assemblies, reports
  sketchup/   The SketchUp plugin (menu, renderer, scenes)
rules/        Code tables designs are checked against, each with its source
projects/
  <name>/
    <name>.rb   What other projects can use (`use :<name>`)
    designs/    One file per design; each calls `design`
    layout/     LayOut documents for this project's plans
test/         bin/kv test
build/        Generated output (not in git)
```

## Setup

1. Install the SketchUp plugin (once; it points SketchUp at this folder, so
   edits never need reinstalling):

   ```
   bin/kv install-plugin
   ```

2. Restart SketchUp. You'll find the commands under **Extensions › Kvetchup**.

3. Optional: `cp .env.example .env` and fill in the site's location so the
   shadow scenes use the right sun. `.env` is git-ignored; keep anything that
   could identify the site there, not in code.

## Everyday use

In SketchUp:

- **Build Design…** picks a file from `projects/*/designs/` and builds it.
- **Rebuild** rebuilds the design in the front window after you (or Claude) edit the scripts. With several designs open, switch windows to choose which one rebuilds.
- **Auto-Rebuild When Files Change** rebuilds on every save.

Each build saves `build/<project>/<design>/<design>.skp`, along with
`cut_list.txt`, `cut_list.csv` and `checks.txt`. Don't hand-edit the
generated model: the next rebuild replaces it. Put changes in the scripts, and
put annotations in LayOut.

From the terminal:

```
bin/kv list                      # projects and designs
bin/kv report deck/with_benches  # rule checks + cut list + suggested purchase
bin/kv sketchup deck/with_benches  # build in the open SketchUp, export scene images
bin/kv test
```

## Combining projects

A design can place any other project's assemblies. Placement is by anchor, so
you never work out raw coordinates:

```ruby
use :deck, :benches

design "14 × 12 deck with benches" do |d|
  deck = d.place Deck::Platform.new(width: 14.ft, depth: 12.ft)
  bench = Benches::Slatted.new(length: 6.ft)
  d.place bench, at: deck.anchor(:top_back_center).offset(y: -4.inch), align: :back_center
end
```

Identical assemblies become one SketchUp component, so editing the bench
updates every copy.

## Plans in LayOut

Every build creates the same scenes: Iso, Plan, Front, Right, Framing Plan and
Framing Iso (the last two only when there's framing). Make a LayOut document in
the project's `layout/` folder, insert the built `.skp`, and point the
viewports at those scenes. After a rebuild, use *Update Model Reference* in
LayOut to refresh the drawings.

## Working scenes and Render scenes

The working scenes (Iso, Plan, Front, Right, Framing, Sun) use the *Kvetchup
Working* style: flat colors and crisp edges, for checking and drawings. Render
scenes use *Kvetchup Render*, which adds textures, soft corner shading
(ambient occlusion), sun and no edge lines. They're framed 3:2 whatever shape
the window is.

- **Render Iso** comes with every design. A design adds eye-level scenes with
  `views:`, e.g. `views: Backyard::VIEWS`, or its own
  `{ name:, eye: [x, y, z], target: [x, y, z] }` entries.
- **Textures** come from a material's `texture:` in `lib/materials.rb`, which
  names a generator in `lib/textures/`. Each generator draws a color map plus
  roughness and relief (normal) maps, which SketchUp uses as a physically
  based material. The images are generated into `build/textures/` on first use
  and again whenever the generator's code changes.
- Style settings live in `STYLE_OPTIONS` in `lib/sketchup/scenes.rb`.
- **Realistic stand-ins.** A third-party model (say a tree from 3D Warehouse)
  can replace a simple shape in the Render scenes only: put the file in
  `assets/models/` (git-ignored; see `assets/README.md`), add it with
  `Parts.model`, and tag it with a render tag from `Tags::RENDER_SWAPS`.
  Working scenes keep the simple shape; if the file is missing, Render scenes
  fall back to it too.

## Rules are a check, not approval

The span tables in `rules/` record their source and whether anyone has checked
them against it (`VERIFIED`). The joist table is currently **unverified**.
Confirm the numbers against the code edition your jurisdiction uses. Have
anything structural reviewed before you build.
