# Gerenciador de Alocação Dinâmica de Memória (HEAP)

Trabalho da disciplina de Software Básico (CI1064) da UFPR.

---

## Autores

* Pedro Endrigo
* Vinícius Gregorio

## Objetivo

O objetivo é a implementação de um sistema de gerenciamento de alocação dinâmica de memória (HEAP).

---

## Estrutura de Dados Utilizada

![Imagem da estrutura](./images/data_struct.png)

> **Observação:** A estrutura difere da apresentada no enunciado do trabalho por questões de otimização e com a aprovação do professor.

---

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

### Lista Encadeada de Blocos Livres

Foi implementada uma lista encadeada de blocos livres **ordenada pelo tamanho**. Esta abordagem otimiza a procura por um espaço livre para alocação (especialmente para a estratégia `worst-fit`).

A estrutura de controle da lista é composta por:
* Ponteiro para o primeiro elemento (o menor bloco livre).
* Tamanho (quantidade de blocos na lista).
* Ponteiro para o último elemento (o maior bloco livre).

---

## Trade-off Realizado

* **Abordagem Descartada:** Uma possibilidade era incluir metadados no início e no fim de cada bloco (com o tamanho replicado no final). Isso permitiria saber o tamanho do bloco anterior sem percorrê-lo, mas adicionaria 8 bytes redundantes a cada alocação.
* **Escolha de Implementação:** Optamos por não incluir o metadado no final, economizando 8 bytes por bloco.
* **Consequência:** Para realizar a fusão de um bloco livre com o bloco anterior (na função `merge_block`), foi necessário percorrer os blocos da heap para encontrar o início do bloco anterior quando ele também está livre. A flag `PREV_USO` nos diz *se* podemos fazer a fusão, mas não nos diz *onde* o bloco anterior começa.

---

## Otimizações Implementadas

* **Lista Ordenada de Blocos Livres:** A lista de blocos livres é ordenada por tamanho. Isso permite que a estratégia `worst-fit` seja implementada em tempo O(1), bastando verificar o último elemento da lista.
* **Expansão da Heap Otimizada:** Ao aumentar a heap (chamar `sbrk`), o sistema verifica se o último bloco da heap (antes da expansão) está livre. Se estiver, em vez de criar um novo bloco, o tamanho desse último bloco é simplesmente aumentado, evitando fragmentação.
* **Flag `PREV_USO`:** Esta flag evita a necessidade de percorrer a lista de blocos para verificar o status do bloco anterior durante a liberação (`free`). O percurso só é necessário se o `PREV_USO` for `0` (livre) e a fusão for de fato ocorrer.

---

## Funções Implementadas

*[A ser documentado]*

---

## Problemas Encontrados

> **Inconsistência com `printf`**
>
> A função `printf` utiliza `malloc` internamente para alocar memória. Para evitar que as chamadas de `printf` (usadas para depuração) interferissem com o estado do nosso gerenciador de heap, adicionamos uma chamada "fantasma" ao `printf` no início das nossas funções. Isso força a alocação inicial de `printf` antes que nossas operações de heap comecem, evitando inconsistências.