class_name EngineeringPuzzle
extends Control

## EngineeringPuzzle (Bancada de Testes de Santos Dumont)
## Simula a escolha de materiais e motor para a construção do 14-bis.
## Calcula em tempo real o Peso Total, Sustentação/Potência e Estabilidade.

signal puzzle_solved(details: Dictionary)
signal puzzle_failed(reason: String)
signal closed()

# ------------------------------------------------------------------------------
# BANCO DE DADOS DOS MATERIAIS HISTÓRICOS E ALTERNATIVOS
# ------------------------------------------------------------------------------

const STRUCTURE_DATA: Dictionary = {
	0: {"name": "Bambu (Histórico)", "weight": 10, "stability": 40, "is_historical": true},
	1: {"name": "Aço (Incorreto)", "weight": 50, "stability": 90, "is_historical": false},
	2: {"name": "Alumínio (Incorreto para a época)", "weight": 20, "stability": 80, "is_historical": false}
}

const COVERING_DATA: Dictionary = {
	0: {"name": "Seda Japonesa (Histórico)", "weight": 5, "lift": 50, "is_historical": true},
	1: {"name": "Lona Pesada (Incorreto)", "weight": 25, "lift": 60, "is_historical": false}
}

const ENGINE_DATA: Dictionary = {
	0: {"name": "Motor Antoinette V8 (Histórico)", "weight": 30, "power": 80, "is_historical": true},
	1: {"name": "Motor Elétrico (Incorreto)", "weight": 60, "power": 20, "is_historical": false}
}

# ------------------------------------------------------------------------------
# REFERÊNCIAS DE NÓS DE INTERFACE (UI)
# ------------------------------------------------------------------------------

@onready var structure_option: OptionButton = %StructureOption
@onready var covering_option: OptionButton = %CoveringOption
@onready var engine_option: OptionButton = %EngineOption

@onready var weight_label: Label = %WeightLabel
@onready var lift_power_label: Label = %LiftPowerLabel
@onready var stability_label: Label = %StabilityLabel
@onready var equation_label: Label = %EquationLabel
@onready var feedback_label: Label = %FeedbackLabel

@onready var test_flight_button: Button = %TestFlightButton
@onready var back_button: Button = %BackButton

# Estado atual das escolhas
var _current_structure_id: int = 0
var _current_covering_id: int = 0
var _current_engine_id: int = 0
var _is_solved: bool = false


func _ready() -> void:
	_populate_options()
	_connect_signals()
	_recalculate_attributes()


func _populate_options() -> void:
	structure_option.clear()
	for id in STRUCTURE_DATA:
		var item: Dictionary = STRUCTURE_DATA[id]
		structure_option.add_item(item["name"], id)

	covering_option.clear()
	for id in COVERING_DATA:
		var item: Dictionary = COVERING_DATA[id]
		covering_option.add_item(item["name"], id)

	engine_option.clear()
	for id in ENGINE_DATA:
		var item: Dictionary = ENGINE_DATA[id]
		engine_option.add_item(item["name"], id)

	# Seleciona os itens iniciais (padrão 0)
	structure_option.selected = _current_structure_id
	covering_option.selected = _current_covering_id
	engine_option.selected = _current_engine_id


func _connect_signals() -> void:
	structure_option.item_selected.connect(_on_structure_selected)
	covering_option.item_selected.connect(_on_covering_selected)
	engine_option.item_selected.connect(_on_engine_selected)
	test_flight_button.pressed.connect(_on_test_flight_pressed)

	if back_button != null:
		back_button.pressed.connect(_on_back_pressed)


# ------------------------------------------------------------------------------
# LÓGICA DE CÁLCULO FÍSICO EM TEMPO REAL
# ------------------------------------------------------------------------------

func _on_structure_selected(index: int) -> void:
	_current_structure_id = structure_option.get_item_id(index)
	_recalculate_attributes()


func _on_covering_selected(index: int) -> void:
	_current_covering_id = covering_option.get_item_id(index)
	_recalculate_attributes()


func _on_engine_selected(index: int) -> void:
	_current_engine_id = engine_option.get_item_id(index)
	_recalculate_attributes()


func _recalculate_attributes() -> void:
	var struct: Dictionary = STRUCTURE_DATA[_current_structure_id]
	var cover: Dictionary = COVERING_DATA[_current_covering_id]
	var eng: Dictionary = ENGINE_DATA[_current_engine_id]

	var total_weight: int = struct.get("weight", 0) + cover.get("weight", 0) + eng.get("weight", 0)
	var total_lift_power: int = cover.get("lift", 0) + eng.get("power", 0)
	var total_stability: int = struct.get("stability", 0)
	var weight_threshold: float = float(total_weight) * 2.5

	# Atualiza rótulos com métricas dinâmicas
	weight_label.text = "Peso Total: %d kg (Limite de Impulso: %.1f)" % [total_weight, weight_threshold]
	lift_power_label.text = "Força de Voo (Sustentação + Potência): %d" % total_lift_power
	stability_label.text = "Estabilidade Estrutural: %d%% (Mínimo: 40%%)" % total_stability

	# Rótulo de comparação direta
	if total_lift_power > weight_threshold:
		equation_label.text = "Status Aerodinâmico: Força (%d) > Limiar (%.1f) [SUSTENTAÇÃO SUFICIENTE]" % [total_lift_power, weight_threshold]
		equation_label.modulate = Color(0.3, 0.9, 0.4)
	else:
		equation_label.text = "Status Aerodinâmico: Força (%d) <= Limiar (%.1f) [MUITO PESADO PARA VOAR]" % [total_lift_power, weight_threshold]
		equation_label.modulate = Color(0.95, 0.4, 0.3)

	# Limpa mensagem de teste anterior ao alterar opções
	if not _is_solved:
		feedback_label.text = "Ajuste os componentes e clique em 'Testar Voo' para simular a decolagem."
		feedback_label.modulate = Color(0.8, 0.8, 0.8)


# ------------------------------------------------------------------------------
# AVALIAÇÃO DA CONDIÇÃO DE VITÓRIA (TESTE DE VOO)
# ------------------------------------------------------------------------------

func _on_test_flight_pressed() -> void:
	var struct: Dictionary = STRUCTURE_DATA[_current_structure_id]
	var cover: Dictionary = COVERING_DATA[_current_covering_id]
	var eng: Dictionary = ENGINE_DATA[_current_engine_id]

	var total_weight: int = struct.get("weight", 0) + cover.get("weight", 0) + eng.get("weight", 0)
	var total_lift_power: int = cover.get("lift", 0) + eng.get("power", 0)
	var total_stability: int = struct.get("stability", 0)
	var weight_threshold: float = float(total_weight) * 2.5

	# Critérios do GDD:
	# 1. (Sustentação + Potência) > (Peso Total * 2.5)
	# 2. Estabilidade >= 40
	var has_lift: bool = float(total_lift_power) > weight_threshold
	var has_stability: bool = total_stability >= 40

	if has_lift and has_stability:
		_handle_victory(total_weight, total_lift_power, total_stability)
	else:
		_handle_failure(has_lift, has_stability, total_weight, total_lift_power, weight_threshold)


func _handle_victory(weight: int, lift_power: int, stability: int) -> void:
	_is_solved = true
	feedback_label.text = "🏆 VOO HISTÓRICO CONFIRMADO!\nO 14-bis percorreu mais de 60 metros no Campo de Bagatelle (Paris, 1906)!\nDecolagem autônoma e sustentada sem auxílio de trilhos ou catapultas!\n\nSalvando progresso e retornando ao Hub da biblioteca..."
	feedback_label.modulate = Color(0.25, 0.95, 0.45)
	test_flight_button.disabled = true
	test_flight_button.text = "✓ Desafio Concluído com Sucesso!"

	# Atualiza e persiste o progresso histórico no SaveManager
	if is_instance_valid(SaveManager):
		SaveManager.mark_chapter_completed("cap_3")
		SaveManager.unlock_chapter("cap_4")

	var result_details: Dictionary = {
		"puzzle_id": "14bis_aerodinamica",
		"chapter_id": "cap_3",
		"structure": STRUCTURE_DATA[_current_structure_id]["name"],
		"covering": COVERING_DATA[_current_covering_id]["name"],
		"engine": ENGINE_DATA[_current_engine_id]["name"],
		"weight": weight,
		"lift_power": lift_power,
		"stability": stability
	}

	# Emite sinal local
	puzzle_solved.emit(result_details)

	# Notifica o EventBus global
	if is_instance_valid(EventBus):
		EventBus.puzzle_solved.emit("modulo_dumont", "14bis_aerodinamica", result_details)

	# Delay para leitura da vitória e retorno automático ao Hub
	await get_tree().create_timer(2.0).timeout
	get_tree().change_scene_to_file("res://hub/scenes/hub_main.tscn")


func _handle_failure(has_lift: bool, has_stability: bool, weight: int, lift_power: int, threshold: float) -> void:
	var reasons: Array[String] = []

	if not has_lift:
		reasons.append("• O peso excessivo (%d kg) superou o empuxo disponível (%d vs mínimo de %.1f kgf)." % [weight, lift_power, threshold])

	if not has_stability:
		reasons.append("• A estabilidade estrutural está abaixo do limite seguro para controle do aeroplano.")

	var failure_message: String = "❌ O VOO FALHOU:\n" + "\n".join(reasons)
	feedback_label.text = failure_message
	feedback_label.modulate = Color(0.95, 0.35, 0.35)

	puzzle_failed.emit(failure_message)


func _on_back_pressed() -> void:
	closed.emit()
	# Se a cena foi aberta standalone ou em tela, permite voltar ao módulo principal
	if get_tree().current_scene == self:
		get_tree().change_scene_to_file("res://memories/modulo_dumont/scenes/dumont_entry.tscn")
	else:
		hide()
