extends Node3D

var time: float = 0.0
@export var float_amplitude: float = 0.3 # Высота покачивания
@export var float_speed: float = 1.5     # Скорость покачивания
var initial_y: float

func _ready() -> void:
	initial_y = position.y

func _process(delta: float) -> void:
	time += delta * float_speed
	position.y = initial_y + sin(time) * float_amplitude
