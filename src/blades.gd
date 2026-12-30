class_name Blades
extends Node3D
## What is fixed to this turns: the rotor of the bladed fan.
const SPEED := 15.0              # radians per second: fast, but the eye still sees the teeth


func _process(dt: float) -> void:
	rotate_y(SPEED * dt)
