class_name DialogueManagerNode
extends CanvasLayer

## DialogueManager (Autoload / Singleton)
## Gerencia a exibição global de caixas de diálogo, avatares e documentos históricos.
## Pausa o Historiador durante a leitura e fecha a interface com as teclas de ação (E / Enter / Esc).

signal dialogue_opened(content: String)
signal dialogue_closed()

## Instância estática para acesso global seguro e desacoplado
static var instance: DialogueManagerNode = null

@export_group("Avatar Padrão")
## Retrato padrão utilizado caso nenhum seja fornecido
@export var default_portrait: Texture2D

## Indica se uma caixa de texto está atualmente aberta na tela
var is_active: bool = false

# Previne o fechamento no mesmo frame em que foi aberto
var _just_opened: bool = false

@onready var panel: PanelContainer = $Panel
@onready var portrait_rect: TextureRect = $Panel/Margin/HBox/PortraitRect
@onready var speaker_label: Label = get_node_or_null("Panel/Margin/HBox/VBox/SpeakerLabel") as Label
@onready var content_label: Label = $Panel/Margin/HBox/VBox/ContentLabel
@onready var prompt_label: Label = $Panel/Margin/HBox/VBox/PromptLabel


func _ready() -> void:
	instance = self
	layer = 100 # Prioridade de renderização sobre todo o jogo
	_setup_default_input_map()
	is_active = false
	_just_opened = false
	_is_cooling_down = false
	if panel != null:
		panel.visible = false
	visible = false


func _exit_tree() -> void:
	if is_active:
		_set_player_movement(true)
	if instance == self:
		instance = null


## Indica se o diálogo está ativo ou em cooldown de fechamento
func is_busy() -> bool:
	return is_active or _is_cooling_down


var _is_cooling_down: bool = false


## Captura os comandos de fechamento no nível global antes de propagarem para o cenário
func _input(event: InputEvent) -> void:
	if not is_active:
		return

	# Ignora o início da abertura para não consumir o mesmo toque de tecla
	if _just_opened:
		return

	var should_close: bool = false

	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		should_close = true
	elif event is InputEventKey:
		var key_ev := event as InputEventKey
		if key_ev.pressed and not key_ev.echo:
			var key: Key = key_ev.physical_keycode if key_ev.physical_keycode != KEY_NONE else key_ev.keycode
			if key in [KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_SPACE]:
				should_close = true
	elif event is InputEventMouseButton:
		var mouse_ev := event as InputEventMouseButton
		if mouse_ev.pressed and mouse_ev.button_index == MOUSE_BUTTON_LEFT:
			should_close = true

	if should_close:
		get_viewport().set_input_as_handled()
		hide_dialogue()


## Exibe o documento/diálogo na tela com o retrato do personagem e suspende o jogador
func show_text(content: String, portrait: Texture2D = null, speaker_name: String = "") -> void:
	if is_active or _is_cooling_down:
		push_warning("[DialogueManager] Tentativa de abrir diálogo enquanto outro já está ativo ou em resfriamento.")
		return

	is_active = true
	_just_opened = true

	# Janela curta de proteção para garantir que o toque de abertura não feche o diálogo
	get_tree().create_timer(0.15).timeout.connect(func():
		_just_opened = false
	)

	if content_label != null:
		content_label.text = content

	if speaker_label != null:
		if not speaker_name.is_empty():
			speaker_label.text = speaker_name
			speaker_label.visible = true
		else:
			speaker_label.visible = false

	if portrait_rect != null:
		var chosen_portrait: Texture2D = portrait if portrait != null else default_portrait
		if chosen_portrait != null:
			portrait_rect.texture = chosen_portrait
			portrait_rect.visible = true
		else:
			portrait_rect.visible = false

	if panel != null:
		panel.visible = true
	visible = true

	_set_player_movement(false)
	dialogue_opened.emit(content)
	print("[DialogueManager] Diálogo aberto com retrato: ", content.substr(0, 45).replace("\n", " "), "...")


## Fecha a caixa de diálogo e restaura o controle do jogador
func hide_dialogue() -> void:
	if not is_active:
		if panel != null:
			panel.visible = false
		visible = false
		return

	is_active = false
	_just_opened = false
	_is_cooling_down = true

	# Resfriamento de 200ms para que itens interativos não reabram no mesmo evento de teclado
	get_tree().create_timer(0.2).timeout.connect(func():
		_is_cooling_down = false
	)

	if panel != null:
		panel.visible = false
	visible = false

	_set_player_movement(true)
	dialogue_closed.emit()
	print("[DialogueManager] Diálogo fechado.")


## Controla a movimentação do Historiador se presente na cena
func _set_player_movement(enabled: bool) -> void:
	var players := get_tree().get_nodes_in_group("player")
	for player in players:
		if is_instance_valid(player):
			if player.has_method("set_movement_enabled"):
				player.set_movement_enabled(enabled)
			elif "can_move" in player:
				player.can_move = enabled


## Garante que a ação 'interact' e suas teclas estejam registradas no InputMap
func _setup_default_input_map() -> void:
	_add_key_to_action("interact", KEY_E)
	_add_key_to_action("interact", KEY_ENTER)
	_add_key_to_action("interact", KEY_KP_ENTER)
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
