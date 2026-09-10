class_name BaseMemory
extends Node2D

## BaseMemory (Classe Base para Módulos de Memória / DLCs)
## Define o contrato de ciclo de vida para qualquer módulo histórico.
## Cada memória é auto-contida e se comunica com o Core exclusivamente por sinais.

## Sinal emitido ao concluir com sucesso o episódio/puzzle da memória
signal concluido(result_data: Dictionary)

## Identificador único da memória (ex: "modulo_dumont", "modulo_candango")
@export var memory_id: String = ""

## Dados recebidos do SaveManager durante a inicialização
var memory_state: Dictionary = {}


## Chamado pelo GameManager ao instanciar a memória
func initialize_memory(initial_data: Dictionary) -> void:
	memory_state = initial_data
	_on_memory_initialized()


## Método virtual para sobrescrita nas memórias filhas
func _on_memory_initialized() -> void:
	pass


## Finaliza a memória e notifica o Core
func finish_memory(artifact_id_to_unlock: String = "", extra_results: Dictionary = {}) -> void:
	var results := {
		"artifact_id": artifact_id_to_unlock,
		"details": extra_results
	}
	# Emite tanto o sinal local para o GameManager quanto via EventBus
	concluido.emit(results)
	if has_node("/root/EventBus"):
		get_node("/root/EventBus").memory_completed.emit(memory_id, results)
