class_name EventBusNode
extends Node

## EventBus (Autoload)
## Central de eventos desacoplada para comunicação entre o Hub, Memórias e Core.
## Garante que nenhum módulo dependa diretamente de outro (arquitetura para DLCs).

# ------------------------------------------------------------------------------
# SINAIS DE TRANSIÇÃO E CICLO DE VIDA DE MEMÓRIAS
# ------------------------------------------------------------------------------

## Disparado pelo Hub ao interagir com um livro/objeto que inicia uma memória
@warning_ignore("unused_signal")
signal memory_requested(memory_id: String)

## Disparado quando o carregamento da memória inicia
@warning_ignore("unused_signal")
signal memory_loading_started(memory_id: String)

## Disparado quando a cena da memória foi carregada e instanciada
@warning_ignore("unused_signal")
signal memory_started(memory_id: String)

## Disparado pelo módulo de memória quando o objetivo/puzzle histórico é concluído com sucesso
@warning_ignore("unused_signal")
signal memory_completed(memory_id: String, result_data: Dictionary)

## Disparado quando o jogador solicita sair da memória e voltar ao Hub
@warning_ignore("unused_signal")
signal memory_exit_requested(memory_id: String)

## Disparado quando a transição de volta ao Hub é concluída
@warning_ignore("unused_signal")
signal hub_entered()


# ------------------------------------------------------------------------------
# SINAIS DE PROGRESSÃO E PUZZLES HISTÓRICOS (GENÉRICOS)
# ------------------------------------------------------------------------------

## Disparado dentro de uma memória quando um puzzle/desafio histórico é resolvido
@warning_ignore("unused_signal")
signal puzzle_solved(memory_id: String, puzzle_id: String, details: Dictionary)

## Disparado quando uma nota histórica/documento de época é coletado pelo jogador
@warning_ignore("unused_signal")
signal document_collected(memory_id: String, doc_id: String)


# ------------------------------------------------------------------------------
# SINAIS DE SISTEMA E SAVE/LOAD
# ------------------------------------------------------------------------------

## Notificação de salvamento efetuado
@warning_ignore("unused_signal")
signal game_saved()

## Notificação de carregamento concluído
@warning_ignore("unused_signal")
signal game_loaded()

## Notificação de erro de salvamento/carregamento
@warning_ignore("unused_signal")
signal save_error(error_message: String)
