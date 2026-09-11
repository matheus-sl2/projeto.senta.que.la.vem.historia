class_name ReadableItem
extends Area2D

## ReadableItem (Documento, Placa, Diário ou Citação no Cenário)
## Objeto interativo de leitura com suporte a retrato dinâmico de personagem.
## Pausa o jogador e apresenta o diálogo através do DialogueManager.

signal document_read(item: ReadableItem)

@export_group("Conteúdo Histórico")
## Nome do locutor / título (ex: "Alberto Santos Dumont", "Diário da Fazenda")
@export var speaker_name: String = "Alberto Santos Dumont"

## Suporte a cenas que utilizam a propriedade 'title'
@export var title: String = "":
	set(value):
		title = value
		if not value.is_empty() and (speaker_name == "Alberto Santos Dumont" or speaker_name.is_empty()):
			speaker_name = value

## Texto contextual, reflexão ou dica histórica a ser lida
@export_multiline var historical_text: String = "Este documento traz anotações históricas da época..."

## Retrato dinâmico do personagem associado a este documento/fala
@export var speaker_portrait: Texture2D

@export_group("Feedback Visual")
## Referência opcional ao nó de prompt flutuante
@export var prompt_node: CanvasItem

## Flag interna indicando se o jogador está próximo ao objeto
var is_player_near: bool = false

## Indica se o documento já foi aberto/lido pelo jogador
var is_read: bool = false



func _ready() -> void:
	collision_layer = 4
	collision_mask = 2

	if not title.is_empty() and speaker_name == "Alberto Santos Dumont":
		speaker_name = title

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

	# Apenas atualiza a visibilidade do indicador visual
	var dm := _get_dialogue_manager()
	if dm != null and dm.is_busy():
		_update_prompt(false)
	else:
		_update_prompt(true)


func _unhandled_input(event: InputEvent) -> void:
	if not is_player_near:
		return

	var dm := _get_dialogue_manager()
	if dm != null and dm.is_busy():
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
		_open_document()


## Dispara a exibição do documento e retrato através do DialogueManager
func _open_document() -> void:
	var dm := _get_dialogue_manager()
	if dm == null:
		push_warning("[ReadableItem] DialogueManager Autoload não encontrado!")
		return

	# Garante que não é possível abrir se o diálogo estiver ativo ou em resfriamento
	if dm.is_busy():
		return

	_update_prompt(false)
	var final_speaker := speaker_name
	if final_speaker == "Alberto Santos Dumont" and not title.is_empty():
		final_speaker = title

	is_read = true
	document_read.emit(self)
	dm.show_text(historical_text, speaker_portrait, final_speaker)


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
