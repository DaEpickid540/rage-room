# Rage Room

A first-person physics playground: a tiled room already scattered with
smashable furniture (TVs, vases, chairs, boxes, bottles, a computer monitor,
and more), which you destroy with a sledgehammer, a flamethrower, or a
blade. Built in Godot 4.

> **Status:** actively developed and deployed (live at rage-room.web.app).
> The weapon set and picture-frame scene were most recently verified with a
> headless `godot --headless --quit-after 60` run (no script/parse errors,
> full scene tree loads) rather than a full interactive playtest -- open it
> in the editor and press Play to confirm feel/balance before assuming
> everything is tuned right. See "Known unknowns" below for anything still
> unverified.

## What's here

- A room (floor, four walls, ceiling) with a procedural tile/grout shader --
  no imported textures needed (`shaders/tile.gdshader`, `scripts/room.gd`).
  A curated set of items spawns scattered across the floor on load
  (`scripts/main.gd: INITIAL_SCATTER_IDS`), so there's something to break
  the moment you walk in.
- A left sidebar listing every destructible item; click one to drop more of
  it into the room. All geometry is procedural primitives
  (boxes/cylinders/spheres), so there's nothing to license -- see
  `CREDITS.md`.
- Three weapons, switched via a Minecraft-style hotbar (bottom center),
  number keys 1/2/3, or the scroll wheel:
  1. **Sledgehammer** -- slow heavy overhead swing, massive knockback,
     breaks most things in one hit (`scripts/tools/sledgehammer_tool.gd`).
  2. **Flamethrower** -- continuous stream while held; ignites anything in
     its cone and keeps burning/spreading on its own
     (`scripts/tools/flamethrower_tool.gd`).
  3. **Blade** -- fast alternating slices, light damage/knockback but a
     short cooldown rewards rapid clicking (`scripts/tools/blade_tool.gd`).
- Real(-ish) physics: every object is a `RigidBody3D` with per-item mass,
  friction and bounce; hits apply impulses at the point of contact, debris
  chunks fly off and fade out, and screen shake scales with hit strength.
- Custom image import: the "+ Import Custom Image" sidebar button (or
  dragging an image file onto the window, on desktop) lets you pick a
  PNG/JPG/WEBP/BMP and spawns it as a destructible picture frame -- a
  wooden border around a canvas textured with your image. Works differently
  on desktop (native file dialog / OS drag-and-drop) vs. a web export
  (browser file picker via `JavaScriptBridge`) -- see
  `scripts/ui/image_importer.gd`.
- Procedurally synthesized sound effects (hits, breaks, fire, footsteps,
  spawn) -- no imported audio files, see `scripts/autoload/sfx.gd`.

## Controls

| Action | Key |
| --- | --- |
| Move | WASD |
| Look | Mouse |
| Jump | Space |
| Use equipped tool | Left click (hold for flamethrower) |
| Switch tool | 1 / 2 / 3, scroll wheel, or click the hotbar |
| Open/close item sidebar | E (or Esc) |
| Reset room (clear everything) | R |

## Opening the project

1. Install [Godot 4.3 or later](https://godotengine.org/download) (the
   Compatibility renderer, required for the Web export, needs 4.3+ for
   `GPUParticles3D` support).
2. Open `project.godot` in the editor and press Play (F5).

## Exporting to the web

1. In the editor: **Project > Export...**. If there's no "Web" preset
   already (there should be one from `export_presets.cfg`, but export
   presets don't always survive being hand-authored outside the editor --
   see "Known unknowns"), add one and point it at the Web export templates.
2. Export to `build/web/index.html`.
3. Copy `web/firebase-init.js` into `build/web/` and add this line right
   before `</head>` in `build/web/index.html`:
   ```html
   <script type="module" src="firebase-init.js"></script>
   ```
   (The GitHub Actions workflow in `.github/workflows/deploy.yml` does both
   of these steps automatically after the export.)

## Deploying to Firebase Hosting (rageroom.web.app)

`firebase.json` and `.firebaserc` are already set up to serve `build/web/`
as the hosting root for the `rage-866a0` project. The Firebase Web SDK
config you provided is client-side Analytics config, not a deploy
credential, so nothing here can actually push a deploy on its own -- you'll
need to do this part yourself the first time:

```bash
npm install -g firebase-tools
firebase login
firebase use rage-866a0
firebase deploy --only hosting
```

If `rageroom.web.app` isn't already the default Hosting site for this
project, create/target it first:

```bash
firebase hosting:sites:create rageroom
firebase target:apply hosting rageroom rageroom
```

(and update the `"target"` field in `firebase.json` accordingly).

To automate this on every push, add a `FIREBASE_SERVICE_ACCOUNT` (or CI
token) secret to the GitHub repo and enable the deploy step in
`.github/workflows/deploy.yml` -- it's wired up but the Godot export step in
particular hasn't been tested against a real Godot CLI run, so treat it as
a starting point.

## Known unknowns (please verify)

Everything below was written to match documented Godot 4.3 behavior but
could not be executed in this environment:

- `export_presets.cfg` was hand-written to match the Web preset format;
  Godot export preset fields have shifted between minor versions before, so
  double-check **Project > Export** picks it up cleanly.
- The web-export image-import path (`ImageImporter._start_web_import`,
  using `JavaScriptBridge`) can only really be exercised in a browser after
  a Web export -- the desktop `FileDialog` path is much lower-risk.
- Particle-based fire effects assume `GPUParticles3D` works under the
  `gl_compatibility` renderer (true as of Godot 4.3). On an older 4.x
  editor, particles may simply not render.

## Project layout

```
scenes/            RageRoom.tscn (main scene), Room.tscn, player/, objects/, tools/, ui/
scripts/           gameplay code (mirrors scenes/)
scripts/autoload/  GameEvents (signal bus), ItemDatabase, InputSetup
shaders/           tile.gdshader (procedural floor/wall tiling)
web/               firebase-init.js, injected into the exported index.html
.github/workflows/ deploy.yml (Godot export + Firebase Hosting deploy)
```
