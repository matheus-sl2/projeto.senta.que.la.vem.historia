class_name PuzzleTrilhos
extends Node2D

## PuzzleTrilhos (Capítulo 1 - Puzzle 1: A Rota do Café)
## Fazenda Arindeúva: Conexão ferroviária entre o Cafezal e o Maquinismo de Café.
## Gerencia a validação da sequência de trilhos nos ItemSlots sem uso de mouse.

signal puzzle_completed()

## Sequência necessária de trilhos para completar a rota da locomotiva
const REQUIRED_SEQUENCE: Dictionary = {
	"slot_1": "trilho_horizontal",
	"slot_2": "trilho_curvo",
	"slot_3": "trilho_vertical",
	"slot_4": "trilho_horizontal"
}

@onready var slots_container: Node2D = $TrackSlots
@onready var feedback_label: Label = $HUD/Margin/Panel/VBox/FeedbackLabel
@onready var status_label: Label = $HUD/Margin/Panel/VBox/StatusLabel
@onready var next_button: Button = $HUD/Margin/Panel/VBox/NextButton
@onready var return_button: Button = $HUD/Margin/Panel/VBox/ReturnButton

var _is_completed: bool = false
var _slots: Array[ItemSlot] = []


func _ready() -> void:
	_collect_and_connect_slots()
	_update_route_status()

	if next_button != null:
		next_button.visible = false
		next_button.pressed.connect(_on_next_puzzle_pressed)

	if return_button != null:
		return_button.pressed.connect(_on_return_pressed)


func _collect_and_connect_slots() -> void:
	_slots.clear()
	if slots_container != null:
		for child in slots_container.get_children():
			if child is ItemSlot:
				var slot := child as ItemSlot
				_slots.append(slot)
				slot.item_placed.connect(_on_slot_changed)
				slot.item_removed.connect(_on_slot_changed)


func _on_slot_changed(_arg1 = null, _arg2 = null) -> void:
	if _is_completed:
		return

	_update_route_status()
	_check_victory_condition()


func _update_route_status() -> void:
	var placed_count: int = 0
	var correct_count: int = 0

	for slot in _slots:
		if not slot.slot_item.is_empty():
			placed_count += 1
			if REQUIRED_SEQUENCE.get(slot.slot_id, "") == slot.slot_item:
				correct_count += 1

	if status_label != null:
		status_label.text = "Trilhos posicionados: %d/%d (Corretos: %d/%d)" % [
			placed_count,
			REQUIRED_SEQUENCE.size(),
			correct_count,
			REQUIRED_SEQUENCE.size()
		]


func _check_victory_condition() -> void:
	for slot in _slots:
		var expected_item: String = REQUIRED_SEQUENCE.get(slot.slot_id, "")
		if slot.slot_item != expected_item:
			return

	_handle_victory()


func _handle_victory() -> void:
	_is_completed = true
	print("[PuzzleTrilhos] Rota do Café concluída com sucesso!")

	if feedback_label != null:
		feedback_label.text = "🚂 ROTA CONCLUÍDA!\nA locomotiva a vapor agora transporta a safra do cafezal até a usina!"
		feedback_label.modulate = Color(0.3, 0.95, 0.4)

	# Registra no SaveManager
	if is_instance_valid(SaveManager):
		SaveManager.mark_chapter_completed("cap_1_trilhos")
		SaveManager.unlock_chapter("cap_1_engrenagens")

	# Notifica o EventBus
	if is_instance_valid(EventBus):
		EventBus.puzzle_solved.emit("modulo_dumont", "rota_do_cafe", {
			"chapter": "cap_1",
			"puzzle": "trilhos",
			"success": true
		})

	puzzle_completed.emit()

	if next_button != null:
		next_button.visible = true
		next_button.text = "➡ Avançar: Maquinismo e Engrenagens"


func _on_next_puzzle_pressed() -> void:
	var next_scene: String = "res://memories/modulo_dumont/scenes/puzzle_engrenagens.tscn"
	if ResourceLoader.exists(next_scene):
		get_tree().change_scene_to_file(next_scene)
	else:
		_on_return_pressed()


func _on_return_pressed() -> void:
	get_tree().change_scene_to_file("res://hub/scenes/hub_main.tscn")
