class_name Chapter1Manager
extends Node2D

## Chapter1Manager (Capítulo 1 - Fazenda Arindeúva: As Origens da Mecânica)
## Orquestra o fluxo narrativo linear do primeiro capítulo:
## 1. Despertar / Ambientação na Fazenda Arindeúva (1890).
## 2. Leitura dos Fragmentos de Diário (Família Dumont e ferrovia).
## 3. Desbloqueio e Conclusão do Puzzle 1: Rota do Café (Trilhos).
## 4. Desbloqueio e Conclusão do Puzzle 2: Movimento Circular (Engrenagens na Usina).
## 5. Salva o progresso no SaveManager, exibe reflexão final e retorna ao Hub.

signal diary_phase_completed()
signal tracks_puzzle_unlocked()
signal tracks_puzzle_completed()
signal gears_puzzle_unlocked()
signal chapter_completed()

enum ChapterPhase {
	READING_DIARY,
	SOLVING_TRACKS,
	SOLVING_GEARS,
	COMPLETED
}

var current_phase: ChapterPhase = ChapterPhase.READING_DIARY

@export_group("Configurações Narrativas")
## Quantidade necessária de fragmentos de diário a serem lidos antes de liberar os trilhos
@export var required_diaries_count: int = 2

@export_group("Zonas Organizacionais")
## Nó da Zona 1: Sede e Ponto de Nascimento (onde estão os diários)
@export var zone_1_spawn: Node2D
## Nó da Zona 2: Clareira Ferroviária (onde está o puzzle dos trilhos)
@export var zone_2_trilhos: Node2D
## Nó da Zona 3: Casa de Máquinas da Usina a Vapor (onde está o puzzle das engrenagens)
@export var zone_3_maquinario: Node2D

@export_group("Limites do Mapa")
## Limites visuais do mapa exploratório para a Camera2D (left, top, right, bottom)
@export var map_bounds: Rect2i = Rect2i(0, 0, 2700, 920)

@export_group("Nós e Contêineres da Cena")
@export var diary_container: Node2D
@export var track_dispensers_container: Node2D
@export var track_slots_container: Node2D
@export var gear_dispensers_container: Node2D
@export var gear_slots_container: Node2D

@export_group("Interface HUD")
@export var objective_label: Label
@export var feedback_label: Label
@export var status_label: Label
@export var return_button: Button

@export_group("Ponto de Saída")
## Nó de saída / Ponto de viagem desbloqueado ao término dos puzzles
@export var exit_trigger: Area2D

# Arrays coletados dinamicamente
var _diary_items: Array[ReadableItem] = []
var _read_diaries: Array[String] = []
var _track_dispensers: Array[ItemDispenser] = []
var _track_slots: Array[ItemSlot] = []
var _gear_dispensers: Array[ItemDispenser] = []
var _gear_slots: Array[ItemSlot] = []

var _is_victory_processed: bool = false

# Soluções esperadas para os puzzles caso os slots estejam diretamente na cena
const TRACK_SOLUTION: Dictionary = {
	"slot_1": "trilho_horizontal",
	"slot_2": "trilho_curvo",
	"slot_3": "trilho_vertical",
	"slot_4": "trilho_horizontal"
}

const GEAR_SOLUTION: Dictionary = {
	"slot_motor": "engrenagem_grande",
	"slot_intermediario": "engrenagem_pequena",
	"slot_moinho": "engrenagem_grande"
}


func _ready() -> void:
	_resolve_node_references()
	_initialize_hud()
	_setup_diary_listeners()
	_setup_puzzles()
	_apply_initial_locks()
	_update_hud()

	# Diálogo de introdução breve ao despertar na Fazenda Arindeúva
	call_deferred("_trigger_intro_dialogue")


func _resolve_node_references() -> void:
	if zone_1_spawn == null:
		zone_1_spawn = get_node_or_null("Zone_1_Spawn") as Node2D
	if zone_2_trilhos == null:
		zone_2_trilhos = get_node_or_null("Zone_2_Trilhos") as Node2D
	if zone_3_maquinario == null:
		zone_3_maquinario = get_node_or_null("Zone_3_Maquinario") as Node2D

	if diary_container == null:
		if zone_1_spawn != null:
			diary_container = zone_1_spawn.get_node_or_null("DiaryFragments") as Node2D
		if diary_container == null:
			diary_container = get_node_or_null("DiaryFragments") as Node2D

	if track_dispensers_container == null:
		if zone_2_trilhos != null:
			track_dispensers_container = zone_2_trilhos.get_node_or_null("TrackDispensers") as Node2D
		if track_dispensers_container == null:
			track_dispensers_container = get_node_or_null("TrackDispensers") as Node2D

	if track_slots_container == null:
		if zone_2_trilhos != null:
			track_slots_container = zone_2_trilhos.get_node_or_null("TrackSlots") as Node2D
		if track_slots_container == null:
			track_slots_container = get_node_or_null("TrackSlots") as Node2D

	if gear_dispensers_container == null:
		if zone_3_maquinario != null:
			gear_dispensers_container = zone_3_maquinario.get_node_or_null("GearDispensers") as Node2D
		if gear_dispensers_container == null:
			gear_dispensers_container = get_node_or_null("GearDispensers") as Node2D

	if gear_slots_container == null:
		if zone_3_maquinario != null:
			gear_slots_container = zone_3_maquinario.get_node_or_null("GearSlots") as Node2D
		if gear_slots_container == null:
			gear_slots_container = get_node_or_null("GearSlots") as Node2D

	if objective_label == null:
		objective_label = get_node_or_null("HUD/Margin/Panel/VBox/ObjectiveLabel") as Label
	if feedback_label == null:
		feedback_label = get_node_or_null("HUD/Margin/Panel/VBox/FeedbackLabel") as Label
	if status_label == null:
		status_label = get_node_or_null("HUD/Margin/Panel/VBox/StatusLabel") as Label
	if return_button == null:
		return_button = get_node_or_null("HUD/Margin/Panel/VBox/ReturnButton") as Button

	if exit_trigger == null:
		if zone_3_maquinario != null:
			exit_trigger = zone_3_maquinario.get_node_or_null("ExitTrigger") as Area2D
			if exit_trigger == null:
				exit_trigger = zone_3_maquinario.get_node_or_null("MemoryExit") as Area2D
		if exit_trigger == null:
			exit_trigger = get_node_or_null("ExitTrigger") as Area2D
		if exit_trigger == null:
			exit_trigger = get_node_or_null("MemoryExit") as Area2D

	# Configura limites da câmera do jogador
	var player := get_tree().get_first_node_in_group("player")
	if player != null and player.has_method("set_camera_limits"):
		player.set_camera_limits(map_bounds.position.x, map_bounds.position.y, map_bounds.end.x, map_bounds.end.y)


func _initialize_hud() -> void:
	if return_button != null:
		return_button.pressed.connect(_on_return_pressed)


func _setup_diary_listeners() -> void:
	_diary_items.clear()
	var candidates: Array[Node] = []
	if diary_container != null:
		candidates.append_array(diary_container.get_children())
	else:
		candidates = get_tree().get_nodes_in_group("diary_fragments")
		if candidates.is_empty():
			for child in get_children():
				if child is ReadableItem:
					candidates.append(child)

	for node in candidates:
		if node is ReadableItem:
			var item := node as ReadableItem
			_diary_items.append(item)
			item.document_read.connect(_on_document_read)


func _setup_puzzles() -> void:
	# 1. Coleta dispensers de trilhos
	_track_dispensers.clear()
	if track_dispensers_container != null:
		for child in track_dispensers_container.get_children():
			if child is ItemDispenser:
				_track_dispensers.append(child as ItemDispenser)

	# 2. Coleta slots de trilhos
	_track_slots.clear()
	if track_slots_container != null:
		for child in track_slots_container.get_children():
			if child is ItemSlot:
				var slot := child as ItemSlot
				_track_slots.append(slot)
				slot.item_placed.connect(_on_track_slot_changed)
				slot.item_removed.connect(_on_track_slot_changed)

	# 3. Coleta dispensers de engrenagens
	_gear_dispensers.clear()
	if gear_dispensers_container != null:
		for child in gear_dispensers_container.get_children():
			if child is ItemDispenser:
				_gear_dispensers.append(child as ItemDispenser)

	# 4. Coleta slots de engrenagens
	_gear_slots.clear()
	if gear_slots_container != null:
		for child in gear_slots_container.get_children():
			if child is ItemSlot:
				var slot := child as ItemSlot
				_gear_slots.append(slot)
				slot.item_placed.connect(_on_gear_slot_changed)
				slot.item_removed.connect(_on_gear_slot_changed)

	# Conecta com subgerenciadores caso a cena utilize instâncias de puzzle
	var coffee_mgr: Node = get_node_or_null("PuzzleTrilhos")
	if coffee_mgr != null and coffee_mgr.has_signal("puzzle_completed"):
		coffee_mgr.puzzle_completed.connect(_on_tracks_completed)

	var gear_mgr: Node = get_node_or_null("PuzzleEngrenagens")
	if gear_mgr != null and gear_mgr.has_signal("puzzle_completed"):
		gear_mgr.puzzle_completed.connect(_on_gears_completed)


func _apply_initial_locks() -> void:
	# Bloqueia dispensers de trilhos até ler o diário
	for disp in _track_dispensers:
		disp.set_locked(true)

	# Bloqueia dispensers de engrenagens até concluir os trilhos
	for disp in _gear_dispensers:
		disp.set_locked(true)

	# Mantém o ponto de saída bloqueado até a vitória final
	if exit_trigger != null:
		if exit_trigger.has_method("set_active"):
			exit_trigger.call("set_active", false)
		elif "monitoring" in exit_trigger:
			exit_trigger.monitoring = false
			exit_trigger.visible = false


func _trigger_intro_dialogue() -> void:
	var dm: DialogueManagerNode = _get_dialogue_manager()
	if dm != null:
		dm.show_text(
			"Alberto Santos Dumont (Memória - 1890):\n'A Fazenda Arindeúva é impressionante... Mais de 4 milhões de cafeeiros e quase cem quilômetros de ferrovias!\n\nPreciso examinar os fragmentos do diário para entender o que meu pai Henrique planejou para o escoamento da safra hoje.'",
			null,
			"Alberto Santos Dumont"
		)


func _on_document_read(item: ReadableItem) -> void:
	var doc_name := item.name
	if not _read_diaries.has(doc_name):
		_read_diaries.append(doc_name)
		print("[Chapter1Manager] Fragmento de diário lido: %s (%d/%d)" % [
			doc_name,
			_read_diaries.size(),
			required_diaries_count
		])

	_update_hud()

	if _read_diaries.size() >= required_diaries_count and current_phase == ChapterPhase.READING_DIARY:
		_unlock_tracks_phase()


func _unlock_tracks_phase() -> void:
	current_phase = ChapterPhase.SOLVING_TRACKS
	diary_phase_completed.emit()
	tracks_puzzle_unlocked.emit()
	print("[Chapter1Manager] Diários assimilados! Liberando puzzle dos trilhos.")

	for disp in _track_dispensers:
		disp.set_locked(false)

	_update_hud()

	var dm: DialogueManagerNode = _get_dialogue_manager()
	if dm != null:
		dm.show_text(
			"Alberto Santos Dumont (Jovem):\n'Agora compreendo a ferrovia! Os trilhos Baldwin precisam conectar a colheita do Cafezal diretamente à Usina a vapor.\n\nAs caixas de ferramentas ferroviárias estão abertas. Vamos posicionar os trilhos!'",
			null,
			"Alberto Santos Dumont"
		)


func _on_track_slot_changed(_arg1 = null, _arg2 = null) -> void:
	if current_phase != ChapterPhase.SOLVING_TRACKS:
		return

	_update_hud()
	_check_tracks_victory()


func _check_tracks_victory() -> void:
	if _track_slots.is_empty():
		return

	for slot in _track_slots:
		var expected: String = str(TRACK_SOLUTION.get(slot.slot_id, ""))
		if slot.slot_item != expected:
			return

	_on_tracks_completed()


func _on_tracks_completed() -> void:
	if current_phase == ChapterPhase.SOLVING_GEARS or current_phase == ChapterPhase.COMPLETED:
		return

	current_phase = ChapterPhase.SOLVING_GEARS
	tracks_puzzle_completed.emit()
	gears_puzzle_unlocked.emit()
	print("[Chapter1Manager] Puzzle dos Trilhos concluído! Desbloqueando Usina e Engrenagens.")

	for disp in _gear_dispensers:
		disp.set_locked(false)

	if is_instance_valid(SaveManager):
		SaveManager.mark_chapter_completed("cap_1_trilhos")

	_update_hud()

	var dm: DialogueManagerNode = _get_dialogue_manager()
	if dm != null:
		dm.show_text(
			"Alberto Santos Dumont (Jovem):\n'A locomotiva Baldwin passou com sucesso pelos trilhos! O café chegou à Usina.\n\nAgora precisamos ir até a Casa de Máquinas: o pistão a vapor precisa transmitir rotação contínua para o moinho despolpador através das engrenagens!'",
			null,
			"Alberto Santos Dumont"
		)


func _on_gear_slot_changed(_arg1 = null, _arg2 = null) -> void:
	if current_phase != ChapterPhase.SOLVING_GEARS:
		return

	_update_hud()
	_check_gears_victory()


func _check_gears_victory() -> void:
	if _gear_slots.is_empty():
		return

	for slot in _gear_slots:
		var expected: String = str(GEAR_SOLUTION.get(slot.slot_id, ""))
		if slot.slot_item != expected:
			return

	_on_gears_completed()


func _on_gears_completed() -> void:
	if _is_victory_processed:
		return
	_is_victory_processed = true
	current_phase = ChapterPhase.COMPLETED
	chapter_completed.emit()
	print("[Chapter1Manager] Puzzle das Engrenagens concluído! Finalizando Capítulo 1.")

	# 1. Atualiza persistência através do SaveManager
	if is_instance_valid(SaveManager):
		SaveManager.mark_chapter_completed("cap_1")
		SaveManager.unlock_chapter("cap_2")

	# 2. Desbloqueia e ativa o Ponto de Viagem / ExitTrigger no mapa
	if exit_trigger != null:
		if exit_trigger.has_method("set_active"):
			exit_trigger.call("set_active", true)
		elif "monitoring" in exit_trigger:
			exit_trigger.monitoring = true
			exit_trigger.visible = true
		print("[Chapter1Manager] Ponto de Viagem (ExitTrigger) ativado com sucesso!")

	# 3. Notifica a resolução do puzzle no EventBus global
	if is_instance_valid(EventBus):
		EventBus.puzzle_solved.emit("modulo_dumont", "engrenagens_do_cafe", {
			"chapter": "cap_1",
			"puzzle": "engrenagens",
			"success": true
		})

	_update_hud()

	# 4. Dispara o monólogo reflexivo do Historiador (sem teletransporte automático)
	var dm: DialogueManagerNode = _get_dialogue_manager()
	if dm != null:
		var monologue: String = (
			"Historiador:\n"
			+ "'Foi aqui, entre as locomotivas Baldwin e as engrenagens a vapor de Arindeúva, que Alberto Santos Dumont descobriu sua vocação para a mecânica e a fascinação pelo movimento circular contínuo.\n\n"
			+ "Essa mesma compreensão o levaria a Paris para criar seus motores de combustão ultraleves, os dirigíveis que contornaram a Torre Eiffel e, finalmente, o 14-bis.'\n\n"
			+ "🏆 [Capítulo 1 Concluído! Relíquia 'Engrenagem de Arindeúva' obtida.]\n\n"
			+ "🧭 O Ponto de Viagem foi aberto ao final da Usina. Caminhe até ele com [WASD] e aperte [E] para escolher seu próximo destino!"
		)
		dm.show_text(monologue, null, "Historiador")


func _update_hud() -> void:
	match current_phase:
		ChapterPhase.READING_DIARY:
			if objective_label != null:
				objective_label.text = "📖 Objetivo 1: Leia os fragmentos do diário histórico (%d/%d)" % [
					_read_diaries.size(),
					required_diaries_count
				]
			if feedback_label != null:
				feedback_label.text = "Caminhe com [WASD] até os documentos da fazenda e aperte [E] para entender a história."
				feedback_label.modulate = Color(0.9, 0.85, 0.7)
			if status_label != null:
				status_label.text = "Oficinas ferroviárias trancadas até assimilar os registros de Arindeúva."

		ChapterPhase.SOLVING_TRACKS:
			var correct_tracks := _count_correct_tracks()
			if objective_label != null:
				objective_label.text = "🚂 Objetivo 2: Conecte os trilhos do Cafezal à Usina (%d/4)" % correct_tracks
			if feedback_label != null:
				feedback_label.text = "✓ Oficinas liberadas! Colete trilhos nos caixotes ao norte com [E] e posicione-os na rota."
				feedback_label.modulate = Color(0.35, 0.85, 0.95)
			if status_label != null:
				status_label.text = "Trilhos alinhados: %d/4. Ligue a partida verde à usina marrom." % correct_tracks

		ChapterPhase.SOLVING_GEARS:
			var correct_gears := _count_correct_gears()
			if objective_label != null:
				objective_label.text = "⚙️ Objetivo 3: Transmita a rotação mecânica na Usina a Vapor (%d/3)" % correct_gears
			if feedback_label != null:
				feedback_label.text = "A ferrovia transportou a safra! Agora encaixe as engrenagens para conectar o pistão ao despolpador."
				feedback_label.modulate = Color(0.95, 0.8, 0.3)
			if status_label != null:
				status_label.text = "Engrenagens alinhadas: %d/3. Transmita o torque mecânico!" % correct_gears

		ChapterPhase.COMPLETED:
			if objective_label != null:
				objective_label.text = "🏆 Capítulo 1 Concluído: A Rota do Café e o Maquinismo!"
			if feedback_label != null:
				feedback_label.text = "Relíquia obtida! Use o Ponto de Viagem ao final da Usina para avançar ou retornar ao Hub."
				feedback_label.modulate = Color(0.3, 0.95, 0.4)
			if status_label != null:
				status_label.text = "🧭 Ponto de Viagem desbloqueado ao leste da Usina. Aproxime-se e aperte [E]."


func _count_correct_tracks() -> int:
	var count: int = 0
	for slot in _track_slots:
		if slot.slot_item == TRACK_SOLUTION.get(slot.slot_id, "") and not slot.slot_item.is_empty():
			count += 1
	return count


func _count_correct_gears() -> int:
	var count: int = 0
	for slot in _gear_slots:
		if slot.slot_item == GEAR_SOLUTION.get(slot.slot_id, "") and not slot.slot_item.is_empty():
			count += 1
	return count


func _on_return_pressed() -> void:
	_return_to_hub()


func _return_to_hub() -> void:
	print("[Chapter1Manager] Retornando ao Hub Central...")
	get_tree().change_scene_to_file("res://hub/scenes/hub_main.tscn")


func _get_dialogue_manager() -> DialogueManagerNode:
	if DialogueManagerNode.instance != null and is_instance_valid(DialogueManagerNode.instance):
		return DialogueManagerNode.instance
	if has_node("/root/DialogueManager"):
		return get_node("/root/DialogueManager") as DialogueManagerNode
	return null
