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

> **Observação:** A estrutura difere da apresentada no enunciado do trabalho por questão de otimização.

---

## Organização do repositório

A implementação do trabalho foi dividido em 2 pastas:
- heap_implementation: arquivos assembly com a implementação das funções do enunciado do trabalho
- script_teste: arquivos em c com a implementação dos testes das funções de alocação de memória.

## Detalhes de Implementação

### Alinhamento e Estrutura dos Metadados

* **Alinhamento:** Todos os blocos são alinhados em **8 bytes**, o que garante que os 3 últimos bits de qualquer endereço de bloco sejam `000`. Tal prática foi fundamentada pelo artigo da Azeria, em que o alinhamento a 8 bytes é necessário para arquiteturas de 32 bits, e alinhamento a 16 bytes em arquitetura de 64 bits por causa das alocações consideradas grandes.
* **`Tamanho_e_uso` (8 bytes):** Esta estrutura armazena o tamanho total do bloco e duas flags de status.
    * Como o tamanho é sempre múltiplo de 8, os 3 bits menos significativos seriam `0`.
    * Para otimizar o armazenamento, utilizamos esses bits para as flags:
        * **Bit 0 (menos significativo):** Flag `USO` (indica se o bloco atual está em uso).
        * **Bit 1:** Flag `PREV_USO` (indica se o bloco anterior está em uso).
        * **Bit 2:** Não utilizado.
* **`Ponteiro_proximo_free` (8 bytes):**
    * Presente apenas em blocos livres. Em blocos ocupados, contém lixo de memória.
    * Guarda o endereço de memória para o próximo bloco livre na lista encadeada.

---

### Escolhas de implementação

* **Contração do Topo da Heap:** Quando o último bloco da heap é desalocado (memory_free), o topo da heap se contraí. Ou seja, o valor de brk é diminuido.
* **Setup_brk:** Na primeira chamada, faz o setup do brk. Nas chamadas seguintes, funciona como um "get_brk", ou seja, não modifica o brk, apenas retorna seu valor.
* **Contração dos Blocos Livres:** Quando blocos adjacentes são liberados, eles se juntam. Ou seja, ao liberar um bloco ele verifica se o anterior e o sucessor estão livres para se juntar (merge).


### Lista Encadeada de Blocos Livres

Foi implementada uma lista encadeada de blocos livres **ordenada pelo tamanho**. Esta abordagem otimiza a procura por um espaço livre para alocação para a estratégia `worst-fit`. Para a estratégia de `best-fit` seria necessário percorrer um tanto dessa lista até achar o melhor candidato, e na estratégia `first-fit` essa lista poderia não estar ordenada.

A estrutura de controle da lista é composta por:
* Ponteiro para o primeiro elemento (o menor bloco livre).
* Tamanho (quantidade de blocos na lista).
* Ponteiro para o último elemento (o maior bloco livre).

---

## Trade-offs Realizados

* **Abordagem Descartada:** Uma possibilidade era incluir metadados no início e no fim de cada bloco (com o tamanho replicado no final). Isso permitiria saber o tamanho do bloco anterior sem percorrer a heap, mas adicionaria 8 bytes redundantes a cada alocação.
* **Escolha de Implementação:** Optamos por não incluir o metadado no final, economizando 8 bytes por bloco.
* **Consequência:** Para realizar a fusão de um bloco livre com o bloco anterior (na função `merge_block`), foi necessário percorrer os blocos da heap para encontrar o início do bloco anterior quando ele também está livre. A flag `PREV_USO` nos diz *se* podemos fazer a fusão, mas não nos diz *onde* o bloco anterior começa.

* **Abordagem Descartada 2:** Uma possibilidade era o memory_free não conferir se o ponteiro passado aponta para o inicio de um dado da heap. Entretanto, isso poderia abrir vulnerabilidades de segurança.
* **Escolha de Implementação:** Optamos por incluir a verificação se o ponteiro aponta para o inicio de um dado válido.
* **Consequência:** Para fazer essa verificação, foi necessário percorrer a heap até chegar no suposto ponteiro. Para isso, foi usado a função "find_prev_block" com o parâmetro do ptr - BLOCK_DATA, função que já estava implementada. Se o ponteiro passado for válido, ele achará o bloco anterior, senão, o ponteiro não é válido. 
---

## Otimizações Implementadas

* **Lista Ordenada de Blocos Livres:** A lista de blocos livres é ordenada por tamanho. Isso permite que a estratégia `worst-fit` seja implementada em tempo O(1), bastando verificar o último elemento da lista. Na estratégia `best-fit` ainda seria necessário percorrer a heap (no pior caso, completamente).
* **Expansão da Heap Otimizada:** Ao aumentar a heap (chamar `sbrk`), o sistema verifica se o último bloco da heap (antes da expansão) está livre. Se estiver, em vez de criar um novo bloco, o tamanho desse último bloco é simplesmente aumentado, evitando fragmentação.
* **Flag `PREV_USO`:** Esta flag evita a necessidade de percorrer a lista de blocos para verificar o status do bloco anterior durante a liberação (`free`). O percurso só é necessário se o `PREV_USO` for `0` (livre) e a fusão for de fato ocorrer.

---

## Testes Realizados

Para garantir a corretude, robustez e eficiência do gerenciador de memória, foram desenvolvidas duas suítes de teste distintas, localizadas na pasta `script_teste`. Todos os testes foram bem sucedidos.

### Testes Unitários (`main.c`)

Esta suíte foca em validar o comportamento de cada função e cenário de borda de forma isolada, através de 10 testes específicos:

1.  **Alocação Simples:** Validação da alocação básica (`memory_alloc`), escrita (`strcpy`) e leitura (`strcmp`) de dados para garantir que a memória alocada é válida e não corrompida.
2.  **Free Nulo:** Teste de robustez contra `memory_free(NULL)`. Verifica se o programa identifica o ponteiro nulo como inválido e não tenta liberá-lo.
3.  **Alocação Zero:** Teste de robustez contra `memory_alloc(0)`. Verifica se a função retorna um ponteiro nulo e se o topo da heap (`brk`) não é alterado.
4.  **Reutilização Exata:** Testa a reutilização de blocos. Aloca A e B (mesmo tamanho), libera A, e aloca C (mesmo tamanho de A). Verifica se o ponteiro de C é idêntico ao de A e se o `brk` não mudou, confirmando que o bloco livre foi reutilizado.
5.  **Divisão de Bloco (`split_block`):** Aloca um bloco grande, libera-o, e em seguida aloca um bloco ligeiramente menor. Testa se o bloco original foi corretamente dividido e se o pequeno restante continua disponível para alocação.
6.  **Coalescência Adjacente (`merge_block`):** Testa a fusão de blocos. Libera o bloco A e, em seguida, libera o bloco B (adjacente a A). Verifica se a `LIST_SIZE` (tamanho da lista livre) se torna 1, indicando que os dois blocos foram fundidos.
7.  **Coalescência Tripla (`merge_block`):** Testa a fusão em "sanduíche". Libera A, depois C, e por fim B (que está entre A e C). Verifica se a `LIST_SIZE` vai de 1 para 2 e, por fim, retorna a 1, validando a fusão com os blocos anterior e posterior.
8.  **Contração da Heap (`contract_brk`):** Aloca um bloco no topo da heap e o libera em seguida. Verifica se o `brk` retorna ao seu valor original, confirmando que a heap encolheu.
9.  **Estratégia Worst-Fit:** Aloca três blocos (64, 128 e 256 bytes) intercalados com blocos de "guarda". Libera os três blocos e aloca um bloco pequeno (16 bytes). Verifica se o ponteiro retornado reutiliza o maior bloco livre (o de 256 bytes), confirmando que a estratégia O(1) está funcionando.
10. **Free Inválido (Segurança):** Tenta liberar um ponteiro inválido (`ptr + 16`) que aponta para o *meio* de um bloco. Verifica se a função retorna um status de erro, confirmando a robustez da validação `is_valid_header` e a prevenção de corrupção da heap.

### Teste de Estresse e Integração (`main_bst.c`)

Esta suíte simula um caso de uso real e intenso, utilizando uma Árvore Binária de Busca (BST) para realizar milhares de alocações e liberações, testando o alocador sob alta fragmentação:

* **Parte 1: Alocação em Massa:** Inserção de 1.000 nodos em ordem aleatória. Testa a capacidade da heap de se expandir (`extend_heap`) e verifica se a lista livre está vazia (`LIST_SIZE == 0`).
* **Parte 2: Fragmentação:** Liberação de 500 dos 1.000 nodos. Testa a `memory_free` em larga escala e a criação de uma lista livre fragmentada (`LIST_SIZE == 500`), sem alterar o `brk`.
* **Parte 3: Reutilização sob Fragmentação:** Inserção de 1.000 *novos* nodos. Testa a capacidade do **Worst-Fit** de reutilizar os 500 blocos livres antes de expandir a heap, minimizando o crescimento do `brk`.
* **Parte 4: Liberação Total e Contração:** Liberação de *todos* os nodos da árvore. Testa a coalescência em larga escala e verifica se o `brk` final é menor que o `brk` anterior, provando que o `contract_brk` funcionou.
* **Parte 5: Verificação Final:** Realiza uma última alocação (`memory_alloc(10)`) para garantir que a heap não foi corrompida e permanece funcional após todo o ciclo de estresse.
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
* **find_prev_block:** Percorre a heap desde o início e encontra o bloco imediatamente anterior ao alvo, retornando esse endereço. Caso não seja possível encontrar o anterior porque o endereço passado é inválido, retorna 0.
* **extend_heap:** Aloca um novo bloco no final da heap. Se o último bloco da heap estiver livre ele dá merge com o novo alocado.
* **finalize_block:** Seta o bit de USE do bloco e atualiza o PREV_USE do próximo bloco.
* **contract_brk:** Diminui o topo do brk sobrescrevendo o valor de brk pelo parâmetro.
* **is_valid_header:** Verifica se o ponteiro passado é um header de algum bloco da heap.
---

## Problemas Encontrados

> **Inconsistência com `printf`**
>
> A função `printf` utiliza `malloc` internamente para alocar memória. Para evitar que as chamadas de `printf` (usadas para depuração) interferissem com o estado do nosso gerenciador de heap, adicionamos uma chamada "fantasma" ao `printf` no início das nossas funções. Isso força a alocação inicial de `printf` antes que nossas operações de heap comecem, evitando inconsistências.

## Problemas Resolvidos

* **Double Free**
* **Free(NULL)**
* **Free(ptr+16)**

