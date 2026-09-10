# Documento de Design e Arquitetura (GDD/TDD) - Projeto "Senta que lá vem história"

## 1. Visão Geral do Projeto
* **Premissa Central:** O jogador controla um historiador/arquivista em uma biblioteca ou salão central (Hub). Ao interagir com documentos e livros raros, ele é transportado para as "memórias" de figuras históricas do Brasil, atuando ativamente nos momentos de decisão e criação.
* **Gênero:** Aventura Top-Down focada em Exploração e Puzzles Narrativos.
* **Estilo Visual:** Pixel Art 2D (perspectiva *top-down*).

## 2. Tecnologias e Ferramentas
A escolha do ecossistema prioriza a escalabilidade, o desenvolvimento ágil e a componentização:
* **Motor Gráfico (Engine):** Godot Engine 4.x. O sistema de "Cenas" aninhadas reflete perfeitamente a necessidade de isolar diferentes ambientes e lógicas.
* **Controle de Versão:** Git e GitHub. O fluxo de trabalho exigirá ramificações isoladas (*branches*) para testes de novas funcionalidades e memórias.
* **Persistência de Dados:** Arquivos JSON (ou serialização de dicionários nativa da engine). Leve, rápido de processar, fácil de debugar e perfeito para salvar o estado de destravamento de capítulos e artefatos.

## 3. Arquitetura Modular (O Sistema de Memórias/DLCs)
Para que o jogo opere sob um modelo expansível, a estrutura de diretórios segue o princípio de responsabilidade única. Uma memória não deve compartilhar dependências com outra.

* **`/core`**: Gerenciadores globais (GameManager, EventBus, SaveManager). Operam em segundo plano (Autoloads) e são agnósticos em relação aos personagens.
* **`/hub`**: O salão principal, a movimentação do historiador e a interface estática.
* **`/memories`**: Onde as memórias habitam. Cada período histórico (ex: `modulo_dumont`) é um diretório fechado contendo suas próprias artes, mapas e lógicas de quebra-cabeça. O módulo recebe o estado inicial do `/core` e devolve um sinal de conclusão ao término.

---

## 4. Estrutura Narrativa: Módulo Santos Dumont (MVP)

A progressão da primeira grande memória do jogo é dividida em 5 capítulos cronológicos, guiando o jogador pela evolução do pensamento e das invenções mecânicas de Santos Dumont. A transição entre os capítulos ocorre ao resolver os desafios conceituais de cada época.

### Capítulo 1: As Engrenagens do Café (1873–1890)
* **Contexto:** A infância na Fazenda Arindeúva, um ambiente altamente mecanizado com ferrovias e locomotivas para o transporte da safra de café. 
* **Foco do Gameplay:** Familiarização com lógicas mecânicas básicas. Os desafios giram em torno de engrenagens, polias e máquinas a vapor, refletindo seu fascínio precoce pela engenharia.

### Capítulo 2: O Desafio da Dirigibilidade (1898–1905)
* **Contexto:** A juventude em Paris e a transição para o balonismo. O grande obstáculo da época era controlar a direção das aeronaves contra o vento.
* **Foco do Gameplay:** Puzzles baseados em aerodinâmica e alocação de recursos, utilizando inovações como seda japonesa e motores a gasolina. O clímax narrativo é a conquista do Prêmio Deutsch de la Meurthe com o Dirigível Nº 6.

### Capítulo 3: O Mais Pesado que o Ar (1906)
* **Contexto:** Os testes no Campo de Bagatelle com o 14-bis (Oiseau de Proie), marcando a transição dos balões para os aeroplanos biplanos.
* **Foco do Gameplay:** Quebra-cabeças focados em física clássica, onde o jogador precisa balancear o peso total da estrutura com a potência do motor e a sustentação aerodinâmica para alcançar a decolagem autônoma.

### Capítulo 4: A Ciência Aberta (1907–1910)
* **Contexto:** A criação da série *Demoiselle*, os primeiros aviões ultraleves da história, e a recusa do inventor em patentear o projeto, publicando suas plantas gratuitamente.
* **Foco do Gameplay:** Desafios de otimização estrutural e automação, traduzindo a filosofia *open source* do inventor. O objetivo não é apenas voar, mas tornar o projeto eficiente, leve (usando bambu) e acessível.

### Capítulo 5: O Refúgio e o Legado (1918–1932)
* **Contexto:** O retorno ao Brasil e a construção do chalé alpino "A Encantada", em Petrópolis (RJ).
* **Foco do Gameplay:** Puzzles de arquitetura funcional e espacial. O jogador interage com invenções domésticas (como a escada de degraus alternados e o chuveiro aquecido). A conclusão celebra o intelecto e a memória histórica, desbloqueando homenagens póstumas no Hub central do jogo.