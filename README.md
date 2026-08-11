# Rage Room

A first-person physics playground: drop objects into a plain tiled room and
destroy them with a baseball bat, a flamethrower, or dynamite. Built in
Godot 4.

> **Status:** the asset/destruction system has been exercised against a real
> engine (Godot 4.6.3, headless and with the GL Compatibility renderer): all
> 38 props build, spawn through the normal signal path, burn, shatter and
> clear on reset with no errors or warnings, and the props were rendered to
> screenshots to check they look right. It has **not** been opened in the
> Godot 4.3 editor specifically, and nobody has played it with a mouse and
> keyboard yet -- movement, tool feel and the web export are still unverified.
> See "Known unknowns" below.

## What's here

- A room (floor, four walls, ceiling) with a procedural tile/grout shader --
  no imported textures needed (`shaders/tile.gdshader`, `scripts/room.gd`).
- A left sidebar listing 38 destructible props grouped by category (crates,
  furniture, electronics, appliances, glassware, food, novelty); click one to
  drop it into the room. Every prop is assembled at runtime from a list of
  primitives with offsets, rotations and colours -- a chair has legs and a
  slatted back, a guitar has a soundhole and strings -- so there's still
  nothing to license (see `CREDITS.md`). Add new ones by appending to
  `scripts/autoload/item_database.gd`; nothing else needs to change.
- A Minecraft-style hotbar (bottom center) for switching between the three
  tools. Number keys 1/2/3 also work.
- Real(-ish) physics: every object is a `RigidBody3D` with per-item mass,
  friction and bounce; hits apply impulses at the point of contact, dynamite
  applies radial falloff, debris flies off and fades out.
- Material-driven destruction: each prop declares what it's made of
  (`MaterialProfile.Kind`), and that decides how it comes apart. Glass throws
  a lot of thin translucent slivers, wood throws a few long splinters, metal
  throws heavy chunks. Every fragment is a freshly generated irregular solid
  (`scripts/objects/debris_mesh.gd`), coloured from the parts the prop was
  actually built out of, and props that mix materials -- a CRT, a microwave --
  spray a mix. A global fragment budget keeps a dynamited room playable.
- Custom image import: the "+ Import Custom Image" sidebar button lets you
  pick a PNG/JPG/WEBP/BMP and spawns it as a flat, destructible "poster"
  textured with your image. Works differently on desktop (native file
  dialog) vs. a web export (browser file picker via `JavaScriptBridge`) --
  see `scripts/ui/image_importer.gd`.

## Controls

| Action | Key |
| --- | --- |
| Move | WASD |
| Look | Mouse |
| Jump | Space |
| Use equipped tool | Left click (hold for flamethrower) |
| Switch tool | 1 / 2 / 3, or click the hotbar |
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
- Particle effects (fire, explosions, the dust puff on a break) need
  `GPUParticles3D` under the `gl_compatibility` renderer. Confirmed working on
  4.6.3; documented as working from 4.3, but on an older 4.x they may simply
  not render.
- No audio yet (hits/breaks/explosions are silent). Would be a good next
  addition -- either procedural `AudioStreamGenerator` beeps/thuds or a
  small set of CC0 SFX (credit them in `CREDITS.md` if you do).

## Project layout

```
scenes/            Main.tscn, Room.tscn, player/, objects/, tools/, ui/
scripts/           gameplay code (mirrors scenes/)
scripts/autoload/  GameEvents (signal bus), ItemDatabase (the prop catalogue),
                   InputSetup
scripts/item_def.gd, part_def.gd, material_profile.gd
                   the asset model: an ItemDef is a list of PartDefs plus a
                   MaterialProfile.Kind saying how it breaks
scripts/objects/   part_builder.gd (PartDef -> mesh/shape/material, cached),
                   debris_mesh.gd (irregular fragment generator),
                   destructible.gd, debris_chunk.gd
shaders/           tile.gdshader (procedural floor/wall tiling)
web/               firebase-init.js, injected into the exported index.html
.github/workflows/ deploy.yml (Godot export + Firebase Hosting deploy)
```
