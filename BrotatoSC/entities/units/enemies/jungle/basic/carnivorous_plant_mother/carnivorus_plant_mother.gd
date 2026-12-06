class_name CarnivorusPlantMother
extends Enemy

signal became_full

var is_full: bool = false

onready var detection_zone = $DetectionZone
var sprite_full = preload("res://entities/units/enemies/jungle/basic/carnivorus_plant/carnivorus_plant_full.png")

var _original_texture: Texture

func _ready():
	_original_texture = sprite.texture
	sprite.scale.x = Utils.get_rand_element([sprite.scale.x, - sprite.scale.x])

func init(zone_min_pos: Vector2, zone_max_pos: Vector2, p_players_ref: Array = [], entity_spawner_ref = null) -> void :
	.init(zone_min_pos, zone_max_pos, p_players_ref, entity_spawner_ref)

func respawn() -> void :
	.respawn()
	is_full = false
	sprite.texture = _original_texture
	_animation_player.playback_speed = 1







func die(args: Entity.DieArgs = Utils.default_die_args) -> void :
	.die(args)
