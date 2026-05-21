extends Node

signal jumped(strength: float)
signal crouched(active: bool)
signal fruit_collected(points: int, total_score: int, position: Vector2)
signal player_died(cause: String)
signal level_restarted()
signal level_started()
signal back_to_menu_pressed()
signal test_level_pressed()
signal player_healed()
signal player_damaged()
signal points_added(amount: int)
