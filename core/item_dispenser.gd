class_name ItemDispenser
extends Area2D

## ItemDispenser (Caixa/Dispensador de Peças Mecânicas)
## Permite ao Historiador coletar e devolver peças (trilhos, engrenagens) sem usar mouse.
## Baseado em Area2D com máscara de colisão configurada para o Player (Layer 2).

signal item_dispensed(item_id: String, player: Node2D)
signal item_returned(item_id: String, player: Node2D)

@export_group("Configuração do Item")
## Identificador lógico do item entregue (ex: "trilho_horizontal", "engrenagem_grande")
@export var item_id: String = "trilho_horizontal"

## Nome de exibição amigável para a interface
@export var item_display_name: String = "Trilho Horizontal"

## Ação de input para interagir
@export var action_name: String = "interact"

## Suporte fallback à tecla física E
@export var accept_e_key: bool = true

## Define se o dispensador está trancado por objetivos narrativos anteriores
@export var is_locked: bool = false

@export_group("Interface e Prompt")
@export var prompt_node: CanvasItem

var _player_in_range: Node2D = null


func _ready() -> void:
	collision_layer = 4
	collision_mask = 2

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	_update_prompt_visibility(false)


## Ativa ou bloqueia a interação com este dispenser
func set_locked(locked: bool) -> void:
	is_locked = locked
	if is_locked:
		_update_prompt_visibility(false)
	elif _player_in_range != null:
		_update_prompt_visibility(true)


func _unhandled_input(event: InputEvent) -> void:
	if is_locked or _player_in_range == null:
		return

	var is_interact_pressed: bool = false
	if event.is_action_pressed(action_name) or event.is_action_pressed("ui_accept"):
		is_interact_pressed = true
	elif accept_e_key and event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.physical_keycode == KEY_E:
			is_interact_pressed = true

	if is_interact_pressed:
		get_viewport().set_input_as_handled()
		_handle_dispenser_interaction()


func _handle_dispenser_interaction() -> void:
	if _player_in_range == null:
		return

	var current_item: String = ""
	if "held_item" in _player_in_range:
		current_item = _player_in_range.held_item

	# Caso 1: Jogador de mãos vazias -> Coleta uma peça da caixa
	if current_item.is_empty():
		if _player_in_range.has_method("set_held_item"):
			_player_in_range.set_held_item(item_id)
		else:
			_player_in_range.held_item = item_id

		print("[ItemDispenser] Jogador coletou: ", item_id)
		item_dispensed.emit(item_id, _player_in_range)
		_show_feedback("✓ %s obtido!" % item_display_name, Color(0.3, 0.9, 0.4))

	# Caso 2: Jogador segurando o item correspondente a esta caixa -> Devolve para a caixa
	elif current_item == item_id:
		if _player_in_range.has_method("clear_held_item"):
			_player_in_range.clear_held_item()
		else:
			_player_in_range.held_item = ""

		print("[ItemDispenser] Jogador devolveu o item à caixa: ", item_id)
		item_returned.emit(item_id, _player_in_range)
		_show_feedback("✓ %s guardado na caixa!" % item_display_name, Color(0.35, 0.85, 0.95))

	# Caso 3: Jogador segurando um item diferente -> Alerta para devolver na caixa correta
	else:
		print("[ItemDispenser] Tentativa de guardar item incompatível: ", current_item)
		var item_held_name := current_item.capitalize().replace("_", " ")
		_show_feedback("⚠️ Caixa incorreta! Esta caixa aceita apenas: %s (Você está com %s)" % [item_display_name, item_held_name], Color(0.95, 0.4, 0.3))


func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D or body.name == "Player" or body.is_in_group("player"):
		_player_in_range = body
		_update_prompt_visibility(true)


func _on_body_exited(body: Node2D) -> void:
	if body == _player_in_range:
		_player_in_range = null
		_update_prompt_visibility(false)


func _update_prompt_visibility(show_prompt: bool) -> void:
	var label: Label = _get_prompt_label()
	if label != null:
		label.visible = show_prompt
		if show_prompt and _player_in_range != null:
			var current_item: String = ""
			if "held_item" in _player_in_range:
				current_item = _player_in_range.held_item

			if current_item.is_empty():
				label.text = "[E] Pegar %s" % item_display_name
				label.modulate = Color(1.0, 1.0, 1.0)
			elif current_item == item_id:
				label.text = "[E] Devolver %s à Caixa" % item_display_name
				label.modulate = Color(0.95, 0.85, 0.3)
			else:
				label.text = "Caixa de %s (Mãos Ocupadas)" % item_display_name
				label.modulate = Color(0.8, 0.8, 0.8)


func _show_feedback(text_msg: String, color: Color) -> void:
	var label: Label = _get_prompt_label()
	if label != null:
		label.visible = true
		label.text = text_msg
		label.modulate = color


func _get_prompt_label() -> Label:
	if prompt_node is Label:
		return prompt_node as Label
	var child_label := get_node_or_null("PromptUI") as Label
	if child_label == null:
		child_label = get_node_or_null("Label") as Label
	return child_label
