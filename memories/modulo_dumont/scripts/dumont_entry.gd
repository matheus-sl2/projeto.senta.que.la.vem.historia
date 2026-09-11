class_name DumontEntry
extends BaseMemory

## DumontEntry (Ponto de Entrada do Módulo Santos Dumont)
## Representa o início da memória histórica em Paris (1906 / Bagatelle).
## Herda de BaseMemory, assegurando o desacoplamento e o contrato de dados.

@onready var status_label: Label = $CanvasLayer/Panel/Margin/VBox/StatusLabel
@onready var puzzle_button: Button = $CanvasLayer/Panel/Margin/VBox/PuzzleButton
@onready var complete_button: Button = $CanvasLayer/Panel/Margin/VBox/CompleteButton
@onready var return_button: Button = $CanvasLayer/Panel/Margin/VBox/ReturnButton


func _ready() -> void:
	memory_id = "modulo_dumont"
	return_button.pressed.connect(_on_return_pressed)
	complete_button.pressed.connect(_on_complete_pressed)
	if puzzle_button != null:
		puzzle_button.pressed.connect(_on_puzzle_pressed)


func _on_puzzle_pressed() -> void:
	get_tree().change_scene_to_file("res://memories/modulo_dumont/scenes/engineering_puzzle.tscn")


func _on_memory_initialized() -> void:
	print("[DumontEntry] Memória inicializada com dados: ", memory_state)
	if status_label != null:
		var solved_count: int = memory_state.get("puzzles_solved", []).size()
		status_label.text = "Paris, 1906 - Campo de Bagatelle\nProgresso salvo: %d puzzles resolvidos" % solved_count


func _on_return_pressed() -> void:
	print("[DumontEntry] Solicitando retorno ao Hub...")
	if has_node("/root/EventBus"):
		get_node("/root/EventBus").memory_exit_requested.emit(memory_id)


func _on_complete_pressed() -> void:
	print("[DumontEntry] Concluindo episódio histórico...")
	finish_memory("relogio_santos_dumont", {
		"mission": "Voo do 14-Bis em Bagatelle",
		"historical_score": 100
	})
