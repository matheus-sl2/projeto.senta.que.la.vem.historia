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

@export_group("Inventário / Item")
## Item atualmente carregado pelo historiador
@export var held_item: String = ""

## Última direção em que o jogador estava se movendo (útil para futuras animações de idle)
var facing_direction: Vector2 = Vector2.DOWN

@export_group("Câmera")
## Fator de zoom da câmera acoplada (Vector2(2.0, 2.0) recomendado para pixel art)
@export var camera_zoom: Vector2 = Vector2(2.0, 2.0)
## Ativa a interpolação suave do movimento da câmera
@export var camera_smoothing_enabled: bool = true
## Velocidade de interpolação da câmera (valores entre 4.0 e 8.0 são ideais)
@export var camera_smoothing_speed: float = 6.0
## Habilita margens de arrasto da câmera (drag margins)
@export var camera_drag_horizontal_enabled: bool = true
@export var camera_drag_vertical_enabled: bool = true

@onready var held_item_visual: CanvasItem = get_node_or_null("HeldItemVisual")
@onready var held_item_label: Label = get_node_or_null("HeldItemVisual/ItemLabel")
@onready var camera: Camera2D = get_node_or_null("Camera2D")


func _ready() -> void:
	_setup_default_input_map()
	_update_held_item_visual()
	_setup_camera()


## Configura os parâmetros da câmera acoplada ao historiador
func _setup_camera() -> void:
	if camera == null:
		camera = get_node_or_null("Camera2D") as Camera2D

	if camera != null:
		camera.zoom = camera_zoom
		camera.position_smoothing_enabled = camera_smoothing_enabled
		camera.position_smoothing_speed = camera_smoothing_speed
		camera.drag_horizontal_enabled = camera_drag_horizontal_enabled
		camera.drag_vertical_enabled = camera_drag_vertical_enabled


## Permite às cenas configurarem dinamicamente os limites visuais da câmera
func set_camera_limits(left: int, top: int, right: int, bottom: int) -> void:
	if camera == null:
		camera = get_node_or_null("Camera2D") as Camera2D
	if camera != null:
		camera.limit_left = left
		camera.limit_top = top
		camera.limit_right = right
		camera.limit_bottom = bottom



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


# ------------------------------------------------------------------------------
# MANIPULAÇÃO DE ITENS (SISTEMA PEGAR E SOLTAR)
# ------------------------------------------------------------------------------

## Define o item carregado pelo jogador e atualiza o visual
func set_held_item(item_id: String) -> void:
	held_item = item_id
	_update_held_item_visual()


## Libera o item das mãos do jogador e retorna o ID anterior
func clear_held_item() -> String:
	var prev := held_item
	held_item = ""
	_update_held_item_visual()
	return prev


## Verifica se o jogador está segurando algum item
func has_item() -> bool:
	return not held_item.is_empty()


## Atualiza o indicador visual flutuante acima da cabeça do personagem
func _update_held_item_visual() -> void:
	if held_item_visual == null:
		held_item_visual = get_node_or_null("HeldItemVisual")
	if held_item_label == null:
		held_item_label = get_node_or_null("HeldItemVisual/ItemLabel")

	if held_item_visual != null:
		held_item_visual.visible = has_item()
		if held_item_label != null:
			held_item_label.text = held_item.capitalize().replace("_", " ")
