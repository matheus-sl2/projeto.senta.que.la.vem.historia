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
	hide_dialogue()


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _process(_delta: float) -> void:
	if not is_active:
		return

	# Ignora o primeiro frame da abertura para não consumir o mesmo toque de tecla
	if _just_opened:
		_just_opened = false
		return

	var should_close: bool = false

	if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("ui_cancel"):
		should_close = true
	elif Input.is_key_pressed(KEY_ESCAPE):
		should_close = true

	if should_close:
		get_viewport().set_input_as_handled()
		hide_dialogue()


func _unhandled_input(event: InputEvent) -> void:
	if not is_active or _just_opened:
		return

	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		hide_dialogue()
	elif event is InputEventKey:
		var key_ev := event as InputEventKey
		if key_ev.pressed and not key_ev.echo:
			if key_ev.physical_keycode in [KEY_E, KEY_ENTER, KEY_ESCAPE, KEY_SPACE]:
				get_viewport().set_input_as_handled()
				hide_dialogue()


## Exibe o documento/diálogo na tela com o retrato do personagem e suspende o jogador
func show_text(content: String, portrait: Texture2D = null, speaker_name: String = "") -> void:
	if is_active:
		push_warning("[DialogueManager] Tentativa de abrir diálogo enquanto outro já está ativo.")
		return

	is_active = true
	_just_opened = true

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
	if not is_active and not visible:
		return

	is_active = false
	_just_opened = false

	if panel != null:
		panel.visible = false
	visible = false

	_set_player_movement(true)
	dialogue_closed.emit()
	print("[DialogueManager] Diálogo fechado.")


## Controla a movimentação do Historiador se presente na cena
func _set_player_movement(enabled: bool) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player != null and player.has_method("set_movement_enabled"):
		player.set_movement_enabled(enabled)
