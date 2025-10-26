
## Estrutura de dados usada na implementação

![Imagem da estrutura](./images/data_struct.png)


## detalhes de implementação

Alinhamento em 8 bytes para não quebrar o alinhamento para int (Bus Error)

Tamanho_e_uso (8 bytes)
o bit menos significativo é USO
o segundo bit menos significativo é PREV_USO
o terceiro não é nada

Ponteiro_proximo_free (8 bytes)

Dados (algum multiplico de 8)

uma lista encadeada ordenada com um ponteiro para o primeiro elemento, para o último e com o tamanho da lista

o free vai juntar os blocos


## Problemas encontrados

o printf usa malloc então colocamos um printf no começo das funções em c para ele alocar o necessário

## Autores
Greg e Endrigo
