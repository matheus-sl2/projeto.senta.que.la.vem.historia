class_name MemoryTrigger
extends Area2D

## MemoryTrigger (Objeto Interativo de Memória/Livro)
## Detecta a aproximação do Player e abre a interface de seleção de capítulos.

@export_group("Interface de Capítulos")
## Referência opcional à UI de Seleção de Capítulos (se vazia, busca pelo grupo 'chapter_ui')
@export var chapter_ui: CanvasLayer

@export_group("Configuração da Memória")
## Identificador de fallback da memória
@export var memory_id: String = "modulo_dumont"

## Ação de input para interação
@export var action_name: String = "ui_accept"

## Se true, também escuta a tecla física 'E' diretamente como fallback amigável
@export var accept_e_key: bool = true

@export_group("Interface e Feedback")
## Referência opcional ao nó de UI/Label que exibe a mensagem de interação
@export var prompt_node: CanvasItem

## Mensagem padrão a ser exibida no prompt
@export_multiline var prompt_text: String = "Pressione [E] ou [Enter] para abrir as memórias de Santos Dumont"

## Se verdadeiro, indica que o conteúdo ainda está em desenvolvimento
@export var is_coming_soon: bool = false
@export var coming_soon_text: String = "Novas histórias estão chegando..."

var _player_in_range: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	_update_prompt_visibility(false)


func _unhandled_input(event: InputEvent) -> void:
	if not _player_in_range or _is_menu_open():
		return

	var is_interact_pressed: bool = false

	# 1. Verifica a ação configurada (ex: ui_accept, interact)
	if event.is_action_pressed(action_name):
		is_interact_pressed = true
	elif event.is_action_pressed("interact"):
		is_interact_pressed = true
	# 2. Fallback para tecla física 'E'
	elif accept_e_key and event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.physical_keycode == KEY_E:
			is_interact_pressed = true

	if is_interact_pressed:
		get_viewport().set_input_as_handled()
		_open_chapter_menu()


func _open_chapter_menu() -> void:
	if is_coming_soon:
		_show_feedback(coming_soon_text, Color(1.0, 0.88, 0.4))
		return

	print("[MemoryTrigger] Abrindo seleção de capítulos...")
	_update_prompt_visibility(false)

	var ui := _get_chapter_ui()
	if ui != null and ui.has_method("open_menu"):
		ui.open_menu()
	else:
		push_warning("[MemoryTrigger] chapter_ui não encontrado! Emitindo transição direta como fallback.")
		if has_node("/root/EventBus"):
			get_node("/root/EventBus").memory_requested.emit(memory_id)


func _show_feedback(message: String, color: Color = Color(1.0, 0.88, 0.4)) -> void:
	var label := _get_prompt_label()
	if label != null:
		label.text = message
		label.visible = true
		label.modulate = Color(1.6, 1.6, 1.6)
		var tween := create_tween()
		tween.tween_property(label, "modulate", color, 0.2)


func _get_prompt_label() -> Label:
	if prompt_node != null and is_instance_valid(prompt_node) and prompt_node is Label:
		return prompt_node as Label
	var fallback := get_node_or_null("PromptUI") as Label
	return fallback


func _get_chapter_ui() -> CanvasLayer:
	if chapter_ui != null and is_instance_valid(chapter_ui):
		return chapter_ui

	# Busca pelo grupo global 'chapter_ui'
	var found := get_tree().get_first_node_in_group("chapter_ui")
	if found is CanvasLayer:
		return found as CanvasLayer

	# Busca nó irmão ou na raiz da cena atual
	var scene_ui := get_tree().current_scene.get_node_or_null("ChapterSelectionUI") as CanvasLayer
	if scene_ui != null:
		return scene_ui

	return null


func _is_menu_open() -> bool:
	var ui := _get_chapter_ui()
	return ui != null and ui.visible


func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D or body.name == "Player" or body.is_in_group("player"):
		_player_in_range = true
		if not _is_menu_open():
			_update_prompt_visibility(true)


func _on_body_exited(body: Node2D) -> void:
	if body is CharacterBody2D or body.name == "Player" or body.is_in_group("player"):
		_player_in_range = false
		_update_prompt_visibility(false)


func _update_prompt_visibility(show_prompt: bool) -> void:
	var label := _get_prompt_label()
	if label != null:
		label.visible = show_prompt
		if show_prompt:
			if is_coming_soon:
				label.text = coming_soon_text
				label.modulate = Color(1.0, 0.88, 0.4)
			else:
				label.text = prompt_text
				label.modulate = Color(1.0, 1.0, 1.0)
	elif prompt_node != null and is_instance_valid(prompt_node):
		prompt_node.visible = show_prompt
