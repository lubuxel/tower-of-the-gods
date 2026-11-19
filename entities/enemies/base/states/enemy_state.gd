class_name EnemyState
extends State
## Base for enemy states: typed `enemy` access.

var enemy: Enemy:
	get: return actor as Enemy
