# Gerenciador de Alocação Dinâmica de Memória (HEAP)

Trabalho da disciplina de Software Básico (CI1064) da UFPR.

---

## Autores

* Pedro Endrigo Silva Pereira dos Santos, GRR20240956
* Vinícius Gregorio Fucci, GRR20241272

## Objetivo

O objetivo é a implementação de um sistema de gerenciamento de alocação dinâmica de memória (HEAP).

---

## Estrutura de Dados Utilizada

![Imagem da estrutura](./images/data_struct.png)

> **Observação:** A estrutura difere da apresentada no enunciado do trabalho por questões de otimização e com a aprovação do professor.

---

## Organização do repositório

A implementação do trabalho foi dividido em 2 pastas:
- heap_implementation: arquivos assembly com a implementação das funções do enunciado do trabalho
- script_teste: arquivos em c com a implementação dos testes das funções de alocação de memória.

## Detalhes de Implementação

### Alinhamento e Estrutura dos Metadados

* **Alinhamento:** Todos os blocos são alinhados em **8 bytes**, o que garante que os 3 últimos bits de qualquer endereço de bloco sejam `000`.
* **`Tamanho_e_uso` (8 bytes):** Esta estrutura armazena o tamanho total do bloco e duas flags de status.
    * Como o tamanho é sempre múltiplo de 8, os 3 bits menos significativos seriam `0`.
    * Para otimizar o armazenamento, utilizamos esses bits para as flags:
        * **Bit 0 (menos significativo):** Flag `USO` (indica se o bloco atual está em uso).
        * **Bit 1:** Flag `PREV_USO` (indica se o bloco anterior está em uso).
        * **Bit 2:** Não utilizado.
* **`Ponteiro_proximo_free` (8 bytes):**
    * Presente apenas em blocos livres.
    * Guarda o endereço de memória para o próximo bloco livre na lista encadeada.
* **Contração do Topo da Heap:** Quando o último bloco da heap é desalocado (memory_free), o topo da heap se contraí. Ou seja, o valor de brk é diminuido.

### Lista Encadeada de Blocos Livres

Foi implementada uma lista encadeada de blocos livres **ordenada pelo tamanho**. Esta abordagem otimiza a procura por um espaço livre para alocação (especialmente para a estratégia `worst-fit`).

A estrutura de controle da lista é composta por:
* Ponteiro para o primeiro elemento (o menor bloco livre).
* Tamanho (quantidade de blocos na lista).
* Ponteiro para o último elemento (o maior bloco livre).

---

## Trade-offs Realizados

* **Abordagem Descartada 1:** Uma possibilidade era incluir metadados no início e no fim de cada bloco (com o tamanho replicado no final). Isso permitiria saber o tamanho do bloco anterior sem percorrê-lo, mas adicionaria 8 bytes redundantes a cada alocação.
* **Escolha de Implementação:** Optamos por não incluir o metadado no final, economizando 8 bytes por bloco.
* **Consequência:** Para realizar a fusão de um bloco livre com o bloco anterior (na função `merge_block`), foi necessário percorrer os blocos da heap para encontrar o início do bloco anterior quando ele também está livre. A flag `PREV_USO` nos diz *se* podemos fazer a fusão, mas não nos diz *onde* o bloco anterior começa.

* **Abordagem Descartada 2:** A nossa implementação não protege o usuário de dar um "free" no meio de um bloco. Ele espera que sempre seja passado um ponteiro para um bloco no começo dos dados alocados. Se o usuário alocar um bloco e salvar o ponteiro em ptr e depois der free(ptr+8), caso em que a heap está alinhada, vai corromper os dados. Fazer a verificação seria O(n) na heap.
---

## Otimizações Implementadas

* **Lista Ordenada de Blocos Livres:** A lista de blocos livres é ordenada por tamanho. Isso permite que a estratégia `worst-fit` seja implementada em tempo O(1), bastando verificar o último elemento da lista.
* **Expansão da Heap Otimizada:** Ao aumentar a heap (chamar `sbrk`), o sistema verifica se o último bloco da heap (antes da expansão) está livre. Se estiver, em vez de criar um novo bloco, o tamanho desse último bloco é simplesmente aumentado, evitando fragmentação.
* **Flag `PREV_USO`:** Esta flag evita a necessidade de percorrer a lista de blocos para verificar o status do bloco anterior durante a liberação (`free`). O percurso só é necessário se o `PREV_USO` for `0` (livre) e a fusão for de fato ocorrer.

---

## Testes Realizados

Fizemos vários testes kkkj deu tudo certo confia

## Funções Implementadas

heap.s:
* **setup_brk:** Na primeira chamada ele inicializa um valor de brk e retorna. Nas chamadas seguintes, ele retorna o valor de brk (como um get_brk).
* **dismiss_brk:** Restaura o brk para o valor inicial da pilha.
* **memory_alloc:** Aloca um bloco de dados na heap. Retorna um ponteiro para a área de dados ou 0 em caso de falha. 
* **memory_free:** Desaloca um bloco de dados na heap. O parâmetro é um ponteiro para a área que deseja desalocar.

heap_utils.s:
* **list_create:** Cria lista encadeada para os blocos livres, ordenada de forma decrescente pelo tamanho livre.
* **nodo_create:** Cria um novo elemento da lista encadeada com a informação do tamanho do bloco.
* **insert_nodo:** Insere item na lista encadeada.
* **delete_nodo:** Remove item da lista encadeada.
* **merge_block:** Se possível, junta o bloco atual B com o bloco seguinte C ou o bloco anterior A.
* **calculate_block_size:** Retorna o tamanho de blocos que realmente vai ser alocado, com os metadados e arredondamento.
* **find_worst_fit_block:** Retorna ponteiro pro header do bloco encontrado ou 0 se não for válido.
* **split_block:** Divide um bloco livre que vai ser usado para alocar um dado quando esse bloco é maior que o necessário.
* **find_prev_block:** Percorre a heap desde o início e encontra o bloco imediatamente anterior ao alvo, retornando esse endereço.
* **extend_heap:** Aloca um novo bloco no final da heap. Se o último bloco da heap estiver livre ele dá merge com o novo alocado.
* **finalize_block:** Seta o bit de USE do bloco e atualiza o PREV_USE do próximo bloco.
* **contract_brk:** Diminui o topo do brk sobrescrevendo o valor de brk pelo parâmetro.

---

## Problemas Encontrados

> **Inconsistência com `printf`**
>
> A função `printf` utiliza `malloc` internamente para alocar memória. Para evitar que as chamadas de `printf` (usadas para depuração) interferissem com o estado do nosso gerenciador de heap, adicionamos uma chamada "fantasma" ao `printf` no início das nossas funções. Isso força a alocação inicial de `printf` antes que nossas operações de heap comecem, evitando inconsistências.

> **Bug em Memory Free**
>
> Se o parâmetro de memory_free for um ponteiro dentro do intervalo da heap, mas que não aponta para o começo de um bloco de dados, não é feito a verificação e o programa prossegue com erro.