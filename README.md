# Documento de Design e Arquitetura (GDD/TDD)

## 1. Visão Geral do Projeto
* **Premissa Central:** O jogador controla um historiador/arquivista em uma biblioteca ou salão central (Hub). Ao interagir com documentos e livros raros, ele é transportado para as "memórias" de figuras históricas do Brasil, atuando ativamente nos momentos de decisão e criação.
* **Gênero:** Aventura Top-Down focada em Exploração e Puzzles Narrativos.
* **Estilo Visual:** Pixel Art 2D (perspectiva *top-down*).

## 2. Tecnologias e Ferramentas
A escolha do ecossistema prioriza a escalabilidade, o desenvolvimento ágil e a componentização:
* **Motor Gráfico (Engine):** Godot Engine. O sistema de "Cenas" aninhadas reflete perfeitamente a necessidade de isolar diferentes ambientes e lógicas.
* **Controle de Versão:** Git e GitHub. O fluxo de trabalho exigirá ramificações isoladas (*branches*) para evitar que testes em novas memórias instabilizem o jogo base.
* **Persistência de Dados:** Arquivos JSON (ou serialização de dicionários nativa da engine). É o padrão da indústria indie para este escopo: leve, rápido de processar, fácil de debugar durante o desenvolvimento e perfeito para salvar o estado de destravamento de capítulos e itens.

## 3. Arquitetura Modular (Preparação para DLCs)
Para que o jogo opere sob um modelo expansível (adicionando novos personagens no futuro), a estrutura de diretórios deve seguir o princípio de responsabilidade única. Uma memória não deve compartilhar dependências com outra.

* **`/core`**: Gerenciadores globais (troca de cenas, controle de volume, leitura e escrita do `save.json`). Esses scripts operam em segundo plano, carregam assim que o jogo abre (Singletons/Autoloads) e são agnósticos em relação aos personagens.
* **`/hub`**: O salão principal, a física de movimentação do historiador e a interface estática de menus.
* **`/memories`**: Onde as futuras expansões e DLCs habitam. Cada período histórico (ex: `modulo_dumont`, `modulo_candango`) é um diretório fechado contendo suas próprias artes, mapas e lógicas de quebra-cabeça. O módulo apenas recebe o estado inicial do `/core` e devolve um sinal de conclusão ao término.

## 4. Esquema Geral de Puzzles e Progressão
A narrativa avança não por meio de combate, mas pela superação de obstáculos que simulam os desafios reais da figura histórica. O ciclo padrão de jogabilidade flui da seguinte maneira:

1. **Investigação e Coleta:** Na memória, o jogador explora o cenário *top-down*, interage com NPCs e coleta insumos, dicas ou informações textuais.
2. **O Gargalo Histórico (Puzzle):** O avanço é bloqueado por um problema prático (uma máquina que não liga, uma rota bloqueada, uma negociação travada). A resolução exige um quebra-cabeça de dedução, organização lógica ou alocação de recursos em uma interface dedicada.
3. **Desdobramento:** A solução correta engatilha o evento histórico narrativo, concluindo o capítulo.
4. **Retorno ao Hub:** O sistema salva o estado global no JSON. O jogador desperta na biblioteca, recebendo um novo artefato visual no cenário (tangibilizando seu progresso) e desbloqueando a leitura do próximo capítulo ou personagem.