class_name AssetChecklist
extends RefCounted
## Writes ASSETS_NEEDED.md: which slots are filled, and the exact name each empty one wants.

const PATH: String = "res://ASSETS_NEEDED.md"


static func text() -> String:
	var out: PackedStringArray = PackedStringArray()
	out.append("# Assets needed\n")
	out.append("Written by the game from `scripts/assets/asset_manifest.gd`, and rewritten each time it runs from the editor. Edit the manifest, not this file.\n")
	out.append("Drop a file in under the exact name, let the editor import it, and press Play. Nothing in a scene or a script has to change. `[x]` means it was found.\n")
	out.append("**Budget (4 GB card).** Characters: 15k to 30k triangles, 1K or 2K textures. Props: under 10k, 1K. Meters, Y up. `.glb` is safest, `.gltf`, `.fbx` and `.tscn` also work.\n")

	out.append("## Characters: `godot_project/assets/models/characters/`\n")
	out.append("Rigged, facing +Z (the glTF default), feet at the origin. Any size: each one is scaled to the height in the vault. While a slot is empty, a flat silhouette stands in.\n")
	out.append("**From Mixamo:** pick an animation first (Idle), then download as FBX Binary, *With Skin*. A character downloaded with no animation picked stands in a T-pose. The other clips go in the next folder, *Without Skin*, *In Place* ticked.\n")
	_slots(out, AssetManifest.CHARACTERS, AssetManifest.CHARACTER_SLOTS, ".glb")

	out.append("## Animations: `godot_project/assets/models/animations/` (optional)\n")
	out.append("Clips inside a character file are used first, matched by these words anywhere in the name. A clip here is lent to every character with the same skeleton.\n")
	_slots(out, AssetManifest.ANIMATIONS, AssetManifest.ANIMATION_SLOTS, ".glb")

	out.append("## Props: `godot_project/assets/models/props/`\n")
	out.append("Origin on the ground, in the middle, unless it says otherwise. Collision stays as it is.\n")
	_slots(out, AssetManifest.PROPS, AssetManifest.PROP_SLOTS, ".glb")

	out.append("## Surfaces: `godot_project/assets/textures/<slot>/`\n")
	out.append("One folder a slot, 1K. Inside, any names that contain `Color` (or `albedo`, `diff`), `NormalGL` (or `nor_gl`), `Roughness`, `AmbientOcclusion`, `Metalness`, or a packed `arm`. An ambientCG or Poly Haven folder can also be dropped in under its own name if it starts with one of the words on the right. Use the OpenGL normal map, not DX.\n")
	for slot: String in PBRMaterialLibrary.SLOTS:
		var filled: bool = PBRMaterialLibrary.has_textures(slot)
		var words: Array = PBRMaterialLibrary.SLOTS[slot]["aliases"]
		out.append("- [%s] `%s/` : %s. Also found as: %s" % ["x" if filled else " ", slot, PBRMaterialLibrary.SLOTS[slot]["use"], ", ".join(PackedStringArray(words))])
	out.append("")

	out.append("## Sky: `godot_project/assets/hdr/`\n")
	var skies: PackedStringArray = EnvironmentRig.find_skies()
	out.append("- [%s] any one `.hdr` or `.exr`, 2K, night or overcast dusk. The first by name is used%s\n" % ["x" if skies.size() > 0 else " ", "" if skies.is_empty() else ": `%s`" % skies[0].get_file()])

	out.append("## Sounds: `godot_project/assets/audio/` (optional)\n")
	out.append("Each has a synthesized stand-in. `.ogg` or `.wav`, mono, by these names:\n")
	out.append("`%s`\n" % "`, `".join(PackedStringArray(SoundBank.NAMES)))
	out.append("## Recordings: `godot_project/assets/audio/foley/` and `vo/`\n")
	out.append("Groans, punches, ravens, songbirds and food are real, CC0 and in git. A name ending in a number is one take of several. `npm run godot:foley` fetches and cuts them again. To swap one for a better take, keep the name.\n")
	var held: int = SoundBank.recordings().filter(func(sound: String) -> bool: return ResourceLoader.exists(SoundBank.FOLEY + sound + ".ogg")).size()
	out.append("- [%s] `foley/`: %d of %d there\n" % ["x" if held == SoundBank.recordings().size() else " ", held, SoundBank.recordings().size()])
	out.append("- `vo/` is every spoken line, made on each computer by `npm run godot:voices` and never in git. A human recording under the same name takes its place.\n")
	return "\n".join(out)


static func refresh() -> void:
	var fresh: String = text()
	if FileAccess.get_file_as_string(PATH).replace("\r\n", "\n") == fresh:
		return
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	if file == null:
		push_warning("AssetChecklist: could not write %s" % PATH)
		return
	file.store_string(fresh)


static func _slots(out: PackedStringArray, folder: String, slots: Dictionary[String, String], ending: String) -> void:
	for slot: String in slots:
		var found: String = AssetManifest.find_model(folder, slot)
		out.append("- [%s] `%s` : %s" % [" " if found.is_empty() else "x", (slot + ending) if found.is_empty() else found.get_file(), slots[slot]])
	out.append("")
