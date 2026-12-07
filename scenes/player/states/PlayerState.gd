class_name PlayerState
extends State

## Classe base tipada para estados do Player.

var player: Player = null


func _ready() -> void:
	if actor is Player:
		player = actor as Player


func enter(_msg: Dictionary = {}) -> void:
	if player == null and actor is Player:
		player = actor as Player
