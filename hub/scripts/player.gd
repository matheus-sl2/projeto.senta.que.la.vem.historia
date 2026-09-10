class_name Player
extends CharacterBody2D

## Player (Historiador)
## Responsável pela movimentação top-down do personagem no Hub.
## Utiliza CharacterBody2D com física suave e suporte a 4/8 direções.

@export_group("Movimentação")
## Velocidade de movimento em pixels por segundo
@export var speed: float = 220.0

## Permite travar a movimentação durante diálogos ou transições
@export var can_move: bool = true

## Última direção em que o jogador estava se movendo (útil para futuras animações de idle)
var facing_direction: Vector2 = Vector2.DOWN


func _ready() -> void:
	_setup_default_input_map()


func _physics_process(_delta: float) -> void:
	if not can_move:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	_handle_movement()


func _handle_movement() -> void:
	var x: float = 0.0
	var y: float = 0.0

	# 1. Tenta coletar pelo InputMap com move_*
	if InputMap.has_action("move_left") and InputMap.has_action("move_right"):
		x = Input.get_axis("move_left", "move_right")
		y = Input.get_axis("move_up", "move_down")

	# 2. Se for neutro, tenta pelo padrão ui_* da Godot
	if is_zero_approx(x) and is_zero_approx(y):
		x = Input.get_axis("ui_left", "ui_right")
		y = Input.get_axis("ui_up", "ui_down")

	# 3. Fallback direto e garantido para teclas físicas WASD e Setas
	if is_zero_approx(x) and is_zero_approx(y):
		if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
			x -= 1.0
		if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
			x += 1.0
		if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
			y -= 1.0
		if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
			y += 1.0

	var direction := Vector2(x, y)
	if direction.length_squared() > 1.0:
		direction = direction.normalized()

	if direction != Vector2.ZERO:
		velocity = direction * speed
		facing_direction = direction
	else:
		velocity = Vector2.ZERO

	move_and_slide()


## Registra dinamicamente ações de input para WASD, Setas e Interação caso não estejam no ProjectSettings
func _setup_default_input_map() -> void:
	_add_key_to_action("move_left", KEY_A)
	_add_key_to_action("move_left", KEY_LEFT)
	_add_key_to_action("move_right", KEY_D)
	_add_key_to_action("move_right", KEY_RIGHT)
	_add_key_to_action("move_up", KEY_W)
	_add_key_to_action("move_up", KEY_UP)
	_add_key_to_action("move_down", KEY_S)
	_add_key_to_action("move_down", KEY_DOWN)
	_add_key_to_action("interact", KEY_E)
	_add_key_to_action("interact", KEY_ENTER)
	_add_key_to_action("interact", KEY_SPACE)


func _add_key_to_action(action: String, key: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	for existing in InputMap.action_get_events(action):
		if existing is InputEventKey and (existing as InputEventKey).physical_keycode == key:
			return
	InputMap.action_add_event(action, ev)


## Permite ao Core ou a UIs pausar/retomar a mobilidade do historiador
func set_movement_enabled(enabled: bool) -> void:
	can_move = enabled
	if not enabled:
		velocity = Vector2.ZERO
