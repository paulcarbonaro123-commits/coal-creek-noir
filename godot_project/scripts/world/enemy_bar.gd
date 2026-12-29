class_name EnemyBar
extends MeshInstance3D
## What's left in one of them, over his hat, while there's a fight on. It comes up when he starts something or something lands on him, and goes when he has calmed down, or is
## down, or is too far off to matter. Tunn has a line of his own at the top of the picture.

const SEEN_FROM: float = 22.0
const LINGERS: float = 5.0

var _man: StreetGoon
var _look: ShaderMaterial
var _shown: float = 0.0
var _ghost: float = 1.0
var _hurt: float = 0.0
var _last: float = 0.0


static func over(man: StreetGoon) -> EnemyBar:
	var out: EnemyBar = EnemyBar.new()
	out._man = man
	man.add_child(out)
	return out


func _ready() -> void:
	var card: QuadMesh = QuadMesh.new()
	card.size = Vector2(0.56, 0.05)
	mesh = card
	position.y = LoreDB.height_of(_man.character_id, CharacterVisualLoader.TALL.get(_man.character_id, 1.75)) + 0.2
	_look = ShaderMaterial.new()
	_look.shader = load("res://shaders/enemy_bar.gdshader")
	material_override = _look
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 1.0
	# A cut for each good round it takes, near enough.
	_look.set_shader_parameter("cuts", clampf(roundf(_man.most_hp()), 2.0, 10.0))
	_look.set_shader_parameter("lead", 1.0 if _man.is_armored() else 0.0)
	_last = _man.hp
	visible = false


func is_up() -> bool:
	return _shown > 0.01


func _process(delta: float) -> void:
	if _man.hp < _last - 0.001:
		_hurt = LINGERS
	_last = _man.hp
	_hurt = maxf(0.0, _hurt - delta)
	var howard: Howard = get_tree().get_first_node_in_group(&"howard") as Howard
	var engaged: bool = _man.here and _man.state != StreetGoon.State.DOWN and _man.state != StreetGoon.State.PARLEY and (_man.is_angry() or _hurt > 0.0)
	var wanted: bool = engaged and howard != null and howard.global_position.distance_to(_man.global_position) < SEEN_FROM
	_shown = move_toward(_shown, 1.0 if wanted else 0.0, delta * 4.0)
	visible = is_up()
	if not visible:
		return
	var left: float = clampf(_man.hp / _man.most_hp(), 0.0, 1.0)
	_ghost = maxf(left, _ghost - delta * 0.5) if _ghost > left else left
	_look.set_shader_parameter("full", left)
	_look.set_shader_parameter("ghost", _ghost)
	_look.set_shader_parameter("shown", _shown)
