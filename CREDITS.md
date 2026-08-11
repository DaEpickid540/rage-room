# Credits

## Third-party assets

None yet. Every mesh, texture, and particle effect in this project is
generated procedurally in GDScript/shader code at runtime -- there is nothing
imported to credit:

- props are assembled from primitives listed in
  `scripts/autoload/item_database.gd` and built by
  `scripts/objects/part_builder.gd`
- their fragments are generated per break by `scripts/objects/debris_mesh.gd`
- the room's floor and walls come from `scripts/room.gd` plus
  `shaders/tile.gdshader`

When real art (models, textures, sounds, fonts, music) gets added, list it
here with its source and license, for example:

```
- "Crate Pack" by Some Artist -- https://example.com -- CC0
- "Explosion SFX" by Some Sound Designer -- https://example.com -- CC-BY 4.0 (attribution required)
```

Keep this file up to date any time an asset is added or removed --
especially anything under a license that requires attribution (CC-BY,
etc.). CC0/public-domain assets don't legally require it, but it's good
practice to list them anyway.

## Engine

- [Godot Engine](https://godotengine.org/) -- MIT License
