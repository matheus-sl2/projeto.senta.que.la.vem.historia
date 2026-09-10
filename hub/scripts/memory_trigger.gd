class_name MemoryTrigger
extends Area2D

## MemoryTrigger (Objeto Interativo de Memória/Livro)
## Detecta a aproximação do Player e dispara a transição para a Memória correspondente.
## Desacoplado: comunica-se exclusivamente através do EventBus global.

@export_group("Configuração da Memória")
## Identificador da memória cadastrada no GameManager (ex: "modulo_dumont")
@export var memory_id: String = "modulo_dumont"

## Ação de input para interação (padrão Godot ou customizada)
@export var action_name: String = "ui_accept"

## Se true, também escuta a tecla física 'E' diretamente como fallback amigável
@export var accept_e_key: bool = true

@export_group("Interface e Feedback")
## Referência opcional ao nó de UI/Label que exibe a mensagem de interação
@export var prompt_node: CanvasItem

## Mensagem padrão a ser exibida no prompt
@export_multiline var prompt_text: String = "Pressione [E] ou [Enter] para abrir as memórias de Santos Dumont"

var _player_in_range: bool = false
var _is_triggered: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	_update_prompt_visibility(false)


func _unhandled_input(event: InputEvent) -> void:
	if not _player_in_range or _is_triggered:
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
		_trigger_memory()


func _trigger_memory() -> void:
	if _is_triggered:
		return

	_is_triggered = true
	print("[MemoryTrigger] Livro ativado! Solicitando memória: ", memory_id)

	# Esconde o prompt imediatamente para feedback visual
	_update_prompt_visibility(false)

	# Dispara o evento de forma 100% desacoplada via EventBus
	if has_node("/root/EventBus"):
		get_node("/root/EventBus").memory_requested.emit(memory_id)
	else:
		push_error("[MemoryTrigger] EventBus não encontrado em /root/EventBus!")
		_is_triggered = false


func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D or body.name == "Player" or body.is_in_group("player"):
		_player_in_range = true
		_update_prompt_visibility(true)


func _on_body_exited(body: Node2D) -> void:
	if body is CharacterBody2D or body.name == "Player" or body.is_in_group("player"):
		_player_in_range = false
		_update_prompt_visibility(false)


func _update_prompt_visibility(show_prompt: bool) -> void:
	if prompt_node != null and is_instance_valid(prompt_node):
		prompt_node.visible = show_prompt
		if show_prompt and prompt_node is Label and not prompt_text.is_empty():
			(prompt_node as Label).text = prompt_text
	else:
		# Se prompt_node não foi explicitamente atribuído, busca nó filho com nome PromptUI ou Label
		var fallback_prompt := get_node_or_null("PromptUI") as CanvasItem
		if fallback_prompt != null:
			fallback_prompt.visible = show_prompt
			if show_prompt and fallback_prompt is Label and not prompt_text.is_empty():
				(fallback_prompt as Label).text = prompt_text
