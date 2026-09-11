class_name MemoryExit
extends Area2D

## MemoryExit (Ponto de Viagem / Porta de Saída de Memória)
## Objeto interativo posicionado no final das fases/memórias históricas.
## Permite ao jogador escolher entre retornar ao Hub ou avançar diretamente ao próximo capítulo.

signal travel_ui_opened()
signal travel_ui_closed()
signal returned_to_hub()
signal advanced_to_next_chapter(chapter_id: String)

@export_group("Destinos de Viagem")
## ID do próximo capítulo a ser carregado via GameManager (ex: "cap_2")
@export var next_chapter_id: String = "cap_2"

## Nome amigável de exibição do próximo capítulo
@export var next_chapter_name: String = "Capítulo 2: Os Dirigíveis de Paris"

## Caminho de retorno para a cena do Hub central
@export_file("*.tscn") var hub_scene_path: String = "res://hub/scenes/hub_main.tscn"

@export_group("Estado do Portal")
## Se falso, o portal fica invisível e inativo até ser ativado pelo gerenciador da fase
@export var is_active: bool = false

var _player_in_range: bool = false
var _is_ui_open: bool = false

@onready var visual_node: Node2D = get_node_or_null("Visual")
@onready var prompt_label: Label = get_node_or_null("PromptUI")
@onready var canvas_layer: CanvasLayer = get_node_or_null("CanvasLayer")
@onready var next_button: Button = get_node_or_null("CanvasLayer/Panel/Margin/VBox/NextButton")
@onready var return_button: Button = get_node_or_null("CanvasLayer/Panel/Margin/VBox/ReturnButton")
@onready var close_button: Button = get_node_or_null("CanvasLayer/Panel/Margin/VBox/CloseButton")
@onready var next_chapter_label: Label = get_node_or_null("CanvasLayer/Panel/Margin/VBox/NextChapterInfo")


func _ready() -> void:
	collision_layer = 4 # Layer 3 no editor Godot
	collision_mask = 2  # Mask 2 (Player)

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	_connect_ui_buttons()
	set_active(is_active)


func _connect_ui_buttons() -> void:
	if next_button != null:
		next_button.pressed.connect(_on_next_pressed)
		if not next_chapter_name.is_empty():
			next_button.text = "➡ Avançar: %s" % next_chapter_name

	if return_button != null:
		return_button.pressed.connect(_on_return_pressed)

	if close_button != null:
		close_button.pressed.connect(_on_close_pressed)

	if next_chapter_label != null and not next_chapter_name.is_empty():
		next_chapter_label.text = "Próximo destino desbloqueado: %s" % next_chapter_name


## Ativa ou desativa a disponibilidade do portal na fase
func set_active(active: bool) -> void:
	is_active = active
	visible = active
	monitoring = active

	if prompt_label != null:
		prompt_label.visible = false

	if not active and _is_ui_open:
		close_travel_ui()


func _unhandled_input(event: InputEvent) -> void:
	if not is_active or not _player_in_range:
		return

	# Não abre o menu se uma caixa de diálogo do jogo já estiver na tela
	if DialogueManagerNode.instance != null and DialogueManagerNode.instance.is_busy():
		return

	if _is_ui_open:
		if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE):
			get_viewport().set_input_as_handled()
			close_travel_ui()
		return

	var is_interact_pressed: bool = false
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		is_interact_pressed = true
	elif event is InputEventKey:
		var key_ev := event as InputEventKey
		if key_ev.pressed and not key_ev.echo:
			var key: Key = key_ev.physical_keycode if key_ev.physical_keycode != KEY_NONE else key_ev.keycode
			if key in [KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
				is_interact_pressed = true

	if is_interact_pressed:
		get_viewport().set_input_as_handled()
		open_travel_ui()


func open_travel_ui() -> void:
	_is_ui_open = true
	if prompt_label != null:
		prompt_label.visible = false
	if canvas_layer != null:
		canvas_layer.visible = true

	# Pausa temporariamente o movimento do Historiador enquanto a UI está aberta
	_set_player_movement(false)
	travel_ui_opened.emit()
	print("[MemoryExit] Menu de viagem aberto.")


func close_travel_ui() -> void:
	_is_ui_open = false
	if canvas_layer != null:
		canvas_layer.visible = false
	if prompt_label != null and _player_in_range and is_active:
		prompt_label.visible = true

	# Restaura a movimentação do jogador
	_set_player_movement(true)
	travel_ui_closed.emit()


func _on_return_pressed() -> void:
	close_travel_ui()
	returned_to_hub.emit()
	print("[MemoryExit] Retornando ao Hub Central: ", hub_scene_path)
	get_tree().change_scene_to_file(hub_scene_path)


func _on_next_pressed() -> void:
	close_travel_ui()
	advanced_to_next_chapter.emit(next_chapter_id)
	print("[MemoryExit] Avançando para o capítulo: ", next_chapter_id)

	# 1. Tenta delegar ao EventBus ou GameManager
	if is_instance_valid(EventBus):
		EventBus.memory_requested.emit(next_chapter_id)
	elif is_instance_valid(GameManager):
		GameManager.memory_requested.emit(next_chapter_id)
	else:
		# Fallback direto caso os singletons não estejam presentes
		get_tree().change_scene_to_file(hub_scene_path)


func _on_close_pressed() -> void:
	close_travel_ui()


func _on_body_entered(body: Node2D) -> void:
	if not is_active:
		return
	if body is CharacterBody2D or body.name == "Player" or body.is_in_group("player"):
		_player_in_range = true
		if prompt_label != null and not _is_ui_open:
			prompt_label.visible = true


func _on_body_exited(body: Node2D) -> void:
	if body is CharacterBody2D or body.name == "Player" or body.is_in_group("player"):
		_player_in_range = false
		if prompt_label != null:
			prompt_label.visible = false


func _set_player_movement(enabled: bool) -> void:
	var players := get_tree().get_nodes_in_group("player")
	for player in players:
		if is_instance_valid(player):
			if player.has_method("set_movement_enabled"):
				player.set_movement_enabled(enabled)
			elif "can_move" in player:
				player.can_move = enabled
