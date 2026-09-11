class_name ReadableItem
extends Area2D

## ReadableItem (Documento, Placa, Diário ou Citação no Cenário)
## Objeto interativo de leitura com suporte a retrato dinâmico de personagem.
## Pausa o jogador e apresenta o diálogo através do DialogueManager.

@export_group("Conteúdo Histórico")
## Nome do locutor / título (ex: "Alberto Santos Dumont", "Diário da Fazenda")
@export var speaker_name: String = "Alberto Santos Dumont"

## Texto contextual, reflexão ou dica histórica a ser lida
@export_multiline var historical_text: String = "Este documento traz anotações históricas da época..."

## Retrato dinâmico do personagem associado a este documento/fala
@export var speaker_portrait: Texture2D

@export_group("Feedback Visual")
## Referência opcional ao nó de prompt flutuante
@export var prompt_node: CanvasItem

## Flag interna indicando se o jogador está próximo ao objeto
var is_player_near: bool = false


func _ready() -> void:
	collision_layer = 4
	collision_mask = 2

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	_update_prompt(false)


func _get_dialogue_manager() -> DialogueManagerNode:
	if DialogueManagerNode.instance != null and is_instance_valid(DialogueManagerNode.instance):
		return DialogueManagerNode.instance
	if has_node("/root/DialogueManager"):
		return get_node("/root/DialogueManager") as DialogueManagerNode
	return null


func _process(_delta: float) -> void:
	if not is_player_near:
		return

	# Não exibe prompt nem aceita input se um diálogo já estiver ativo
	var dm := _get_dialogue_manager()
	if dm != null and dm.is_active:
		_update_prompt(false)
		return
	else:
		_update_prompt(true)

	var is_interact_pressed: bool = false
	if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept"):
		is_interact_pressed = true

	if is_interact_pressed:
		get_viewport().set_input_as_handled()
		_open_document()


func _unhandled_input(event: InputEvent) -> void:
	if not is_player_near:
		return

	var dm := _get_dialogue_manager()
	if dm != null and dm.is_active:
		return

	var is_interact_pressed: bool = false
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		is_interact_pressed = true
	elif event is InputEventKey:
		var key_ev := event as InputEventKey
		if key_ev.pressed and not key_ev.echo and key_ev.physical_keycode in [KEY_E, KEY_ENTER]:
			is_interact_pressed = true

	if is_interact_pressed:
		get_viewport().set_input_as_handled()
		_open_document()


## Dispara a exibição do documento e retrato através do DialogueManager
func _open_document() -> void:
	var dm := _get_dialogue_manager()
	if dm == null:
		push_warning("[ReadableItem] DialogueManager Autoload não encontrado!")
		return

	# Garante que não é possível abrir múltiplos diálogos simultaneamente
	if dm.is_active:
		return

	_update_prompt(false)
	dm.show_text(historical_text, speaker_portrait, speaker_name)


func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D or body.name == "Player" or body.is_in_group("player"):
		is_player_near = true
		var dm := _get_dialogue_manager()
		if dm == null or not dm.is_active:
			_update_prompt(true)


func _on_body_exited(body: Node2D) -> void:
	if body is CharacterBody2D or body.name == "Player" or body.is_in_group("player"):
		is_player_near = false
		_update_prompt(false)


func _update_prompt(show_prompt: bool) -> void:
	if prompt_node != null and is_instance_valid(prompt_node):
		prompt_node.visible = show_prompt
	else:
		var fallback_prompt := get_node_or_null("PromptUI") as CanvasItem
		if fallback_prompt != null:
			fallback_prompt.visible = show_prompt
