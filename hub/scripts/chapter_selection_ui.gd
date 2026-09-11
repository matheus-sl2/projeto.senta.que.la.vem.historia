class_name ChapterSelectionUI
extends CanvasLayer

## ChapterSelectionUI
## Interface flutuante para seleção dos capítulos históricos de Santos Dumont.
## Consulta o SaveManager para habilitar ou desabilitar os capítulos de acordo com a progressão.

@onready var panel: PanelContainer = $PanelContainer
@onready var close_button: Button = %CloseButton

# Mapeamento dos botões para os IDs de capítulo correspondentes
@onready var chapter_buttons: Dictionary = {
	"cap_1": %Chapter1Button,
	"cap_2": %Chapter2Button,
	"cap_3": %Chapter3Button,
	"cap_4": %Chapter4Button,
	"cap_5": %Chapter5Button
}


func _ready() -> void:
	hide()
	_connect_buttons()


func _connect_buttons() -> void:
	for cap_id in chapter_buttons:
		var btn: Button = chapter_buttons[cap_id]
		if btn != null:
			btn.pressed.connect(_on_chapter_selected.bind(cap_id))

	if close_button != null:
		close_button.pressed.connect(_on_close_pressed)


## Abre a interface e atualiza a disponibilidade dos botões
func open_menu() -> void:
	_update_buttons_state()
	show()


func _update_buttons_state() -> void:
	for cap_id in chapter_buttons:
		var btn: Button = chapter_buttons[cap_id]
		if btn == null:
			continue

		var is_unlocked: bool = true
		if is_instance_valid(SaveManager) and SaveManager.has_method("is_chapter_unlocked"):
			is_unlocked = SaveManager.is_chapter_unlocked(cap_id)

		btn.disabled = not is_unlocked


func _on_chapter_selected(chapter_id: String) -> void:
	print("[ChapterSelectionUI] Capítulo selecionado: ", chapter_id)
	hide()

	# Dispara a transição de forma segura através dos Singletons globais (Autoloads)
	# Sem usar get_node("/root/...") em um nó que está sendo descarregado pela troca de cena
	if is_instance_valid(EventBus):
		EventBus.memory_requested.emit(chapter_id)
	elif is_instance_valid(GameManager):
		GameManager.memory_requested.emit(chapter_id)


func _on_close_pressed() -> void:
	hide()
