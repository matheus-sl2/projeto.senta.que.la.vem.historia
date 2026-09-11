class_name ItemSlot
extends Area2D

## ItemSlot (Encaixe/Conector de Peças no Cenário)
## Encaixe no chão ou na parede que aceita peças posicionadas pelo Historiador.
## Permite colocar, retirar ou trocar peças diretamente com a tecla E.
## Baseado em Area2D com detecção do Player na Layer 2.

signal item_placed(item_id: String, slot_index: int)
signal item_removed(slot_index: int)

@export_group("Identificação do Slot")
## Identificador único deste slot no quebra-cabeça (ex: "slot_1", "slot_engrenagem_a")
@export var slot_id: String = "slot_1"

## Índice numérico do slot na sequência do quebra-cabeça (0, 1, 2...)
@export var slot_index: int = 0

## Filtro opcional: se definido, aceita apenas este item específico
@export var required_item_id: String = ""

@export_group("Controles")
@export var action_name: String = "interact"
@export var accept_e_key: bool = true

@export_group("Visual e Cores")
## Referência opcional ao nó visual principal do slot (ColorRect ou Sprite2D)
@export var visual_node: CanvasItem
@export var empty_color: Color = Color(0.22, 0.25, 0.3, 0.8)
@export var filled_color: Color = Color(0.9, 0.7, 0.2, 1.0)

## Item atualmente acoplado neste slot ("" se vazio)
var slot_item: String = ""

var _player_in_range: Node2D = null


func _ready() -> void:
	collision_layer = 4
	collision_mask = 2

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	_update_visuals()
	_update_prompt_visibility(false)


func _unhandled_input(event: InputEvent) -> void:
	if _player_in_range == null:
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
		_handle_interaction()


func _handle_interaction() -> void:
	if _player_in_range == null:
		return

	var player_held: String = ""
	if "held_item" in _player_in_range:
		player_held = _player_in_range.held_item

	# Caso 1: Slot vazio
	if slot_item.is_empty():
		if not player_held.is_empty():
			_place_item(player_held)
		else:
			_show_feedback("Vazio. Traga uma peça aqui!", Color(0.7, 0.7, 0.7))

	# Caso 2: Slot preenchido
	else:
		if player_held.is_empty():
			# Jogador com mãos vazias -> Recolhe a peça para reposicionar
			_pick_item_from_slot()
		else:
			# Jogador com outra peça na mão -> Troca diretamente as peças!
			_swap_item_in_slot(player_held)


func _place_item(item: String) -> void:
	if not required_item_id.is_empty() and item != required_item_id:
		_show_feedback("Peça incompatível com este encaixe!", Color(0.95, 0.35, 0.35))
		return

	slot_item = item

	if _player_in_range.has_method("clear_held_item"):
		_player_in_range.clear_held_item()
	else:
		_player_in_range.held_item = ""

	_update_visuals()
	print("[ItemSlot %s (index %d)] Item encaixado: %s" % [slot_id, slot_index, slot_item])
	item_placed.emit(slot_item, slot_index)
	_show_feedback("✓ %s posicionado!" % slot_item.capitalize().replace("_", " "), Color(0.3, 0.9, 0.4))


func _pick_item_from_slot() -> void:
	var item_to_return := slot_item
	slot_item = ""

	if _player_in_range.has_method("set_held_item"):
		_player_in_range.set_held_item(item_to_return)
	else:
		_player_in_range.held_item = item_to_return

	_update_visuals()
	print("[ItemSlot %s (index %d)] Item retirado: %s" % [slot_id, slot_index, item_to_return])
	item_removed.emit(slot_index)
	_show_feedback("Recolhido: %s" % item_to_return.capitalize().replace("_", " "), Color(0.8, 0.8, 0.8))


func _swap_item_in_slot(new_item: String) -> void:
	if not required_item_id.is_empty() and new_item != required_item_id:
		_show_feedback("Peça incompatível com este encaixe!", Color(0.95, 0.35, 0.35))
		return

	var old_item := slot_item
	slot_item = new_item

	if _player_in_range.has_method("set_held_item"):
		_player_in_range.set_held_item(old_item)
	else:
		_player_in_range.held_item = old_item

	_update_visuals()
	print("[ItemSlot %s (index %d)] Peças trocadas: %s substituído por %s" % [slot_id, slot_index, old_item, new_item])
	item_placed.emit(slot_item, slot_index)
	_show_feedback("Substituído por %s!" % new_item.capitalize().replace("_", " "), Color(0.3, 0.9, 0.4))


func _update_visuals() -> void:
	var visual := _get_visual()
	if visual != null:
		if not slot_item.is_empty():
			visual.modulate = filled_color
		else:
			visual.modulate = empty_color

	var item_label := get_node_or_null("ItemVisual/Label") as Label
	if item_label != null:
		item_label.text = slot_item.capitalize().replace("_", " ") if not slot_item.is_empty() else ""


func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D or body.name == "Player" or body.is_in_group("player"):
		_player_in_range = body
		_update_prompt_visibility(true)


func _on_body_exited(body: Node2D) -> void:
	if body == _player_in_range:
		_player_in_range = null
		_update_prompt_visibility(false)


func _update_prompt_visibility(show_prompt: bool) -> void:
	var label := _get_prompt_label()
	if label != null:
		label.visible = show_prompt
		if show_prompt and _player_in_range != null:
			var player_held: String = ""
			if "held_item" in _player_in_range:
				player_held = _player_in_range.held_item

			if slot_item.is_empty():
				if player_held.is_empty():
					label.text = "Encaixe Vazio"
					label.modulate = Color(0.7, 0.7, 0.7)
				else:
					label.text = "[E] Encaixar %s" % player_held.capitalize().replace("_", " ")
					label.modulate = Color(0.3, 0.9, 0.4)
			else:
				if player_held.is_empty():
					label.text = "[E] Retirar %s" % slot_item.capitalize().replace("_", " ")
					label.modulate = Color(0.95, 0.85, 0.3)
				else:
					label.text = "[E] Trocar por %s" % player_held.capitalize().replace("_", " ")
					label.modulate = Color(0.4, 0.8, 1.0)


func _show_feedback(msg: String, color: Color) -> void:
	var label := _get_prompt_label()
	if label != null:
		label.visible = true
		label.text = msg
		label.modulate = color


func _get_visual() -> CanvasItem:
	if visual_node != null:
		return visual_node
	var child_visual := get_node_or_null("Visual") as CanvasItem
	if child_visual == null:
		child_visual = get_node_or_null("ColorRect") as CanvasItem
	return child_visual


func _get_prompt_label() -> Label:
	var child_label := get_node_or_null("PromptUI") as Label
	if child_label == null:
		child_label = get_node_or_null("Label") as Label
	return child_label
