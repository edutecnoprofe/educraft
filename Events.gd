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
# Tamaño del personaje pedido por la placa (0.5 = mitad, 1 = normal, 2 = doble)
signal player_size_target(scale: float)
var player_size := 1.0   # último tamaño pedido (para personajes creados después)
# Plataformas móviles controladas por un sensor de la placa (en vez de ir y volver solas)
var moving_control_on := false   # hay un bloque «Plataformas móviles según…»
var moving_control := 0.0        # -1 (hacia A) .. 0 (quietas) .. 1 (hacia B)
var board_connected := false     # hay una placa conectada
