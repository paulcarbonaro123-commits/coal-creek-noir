class_name WallArt
extends Node3D
## Something painted on a wall by somebody who didn't sign it. WallPainter draws it once, and the wall's own bricks show through. The node sits on the wall with
## its +Z facing out, and `look_at_spot` is where Howard has to look to say something about it.

## What to draw: a name WallPainter knows.
@export var art: String = "ghost_sign"
@export var size: Vector2 = Vector2(4, 3)
## The surface under it, from PBRMaterialLibrary.
@export var wall: String = "brick_red"
@export_range(0.0, 1.0) var peel: float = 0.3
## What he says, from LoreDB. Empty for something that is only there.
@export var line: String = ""
@export var look_at_spot: Vector3 = Vector3.ZERO
@export var look_radius: float = 0.6

const PIXELS_PER_METER: float = 230.0

var look: CloseLook
var _view: SubViewport


func _ready() -> void:
	if not line.is_empty():
		look = CloseLook.at(self, line, look_at_spot, look_radius)
	# There is nothing to draw on without a screen, and nobody to see it.
	if DisplayServer.get_name() == "headless":
		return
	_view = SubViewport.new()
	_view.size = Vector2i(size * PIXELS_PER_METER)
	_view.transparent_bg = true
	_view.msaa_2d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var painter: WallPainter = WallPainter.new()
	painter.art = art
	painter.size = Vector2(_view.size)
	_view.add_child(painter)
	add_child(_view)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_inside_tree():
		return
	# Kept as a plain picture, so it has mipmaps and doesn't crawl from across the street.
	var picture: Image = _view.get_texture().get_image()
	_view.queue_free()
	picture.fix_alpha_edges()
	picture.generate_mipmaps()
	picture.compress(Image.COMPRESS_S3TC)
	var card: QuadMesh = QuadMesh.new()
	card.size = size
	var out: MeshInstance3D = MeshKit.instance(card, PBRMaterialLibrary.paint_on(wall, ImageTexture.create_from_image(picture), peel))
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(out)
