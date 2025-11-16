#include <stdio.h>
#include <string.h> 

// define para decidir qual caso vamos testar
#define TESTE1 1
#define TESTE2 1
#define TESTE3 1
#define TESTE4 1
#define TESTE5 1
#define TESTE6 1
#define TESTE7 1
#define TESTE8 1
#define TESTE9 1
#define TESTE10 1

extern void* setup_brk();
extern void dismiss_brk();
extern unsigned long heap_start;
extern void* memory_alloc(unsigned long size);
extern int memory_free(void* ptr);

// gerenciador da lista da heap
extern unsigned long list_manager[3];
#define LIST_FIRST list_manager[0]
#define LIST_END   list_manager[1]
#define LIST_SIZE  list_manager[2]


int teste_alocacao_simples();
int teste_liberar_null();
int teste_alocar_zero();
int teste_reutilizacao_exata();
int teste_divisao_de_bloco();
int teste_juntar_dois_blocos();
int teste_juntar_tres_blocos();
int teste_contracao_heap();
int teste_worst_fit_especifico();

//teste 1: aloca hellow world para ver se não corrompe
int teste_alocacao_simples(){

    printf("Teste 1: alocação simples\n");
    void *brk_antes = setup_brk();
    char *ptr = memory_alloc(100);
    void *brk_depois = setup_brk();
    if(ptr && brk_antes < brk_depois){
        strcpy(ptr, "hello word!");
        printf("O ponteiro recebeu a seguinte mensagem: %s\n", ptr);
        printf("O ponteiro foi alocado no seguinte endereço: %p\n", ptr);
        if(strcmp(ptr, "hello word!") == 0){
            printf("Sucesso, ponteiro recebeu a string correta\n");
        }else{
            printf("Falhou, ponteiro não recebeu a string\n");
        }
        printf("Brk antes da alocação: %p\n", brk_antes);
        printf("Brk depois da alocação: %p\n", brk_depois);
        memory_free(ptr);

        return 1;
    }else {
        printf("Alocação falhou ou brk não aumentou/n");  
        printf("Brk antes da alocação: %p\n", brk_antes);
        printf("Brk depois da alocação: %p\n", brk_depois);
        return 0;
    }
}

//teste 2 : tenta fazer memory_free(NULL)
int teste_liberar_null(){

    printf("Teste 2: free em NULL \n");

    int status = memory_free(NULL);
    if (status == 1) {
        printf("NULL foi liberado e dado como sucesso, ou seja, erro \n");
        return 0;
    }
    else if (status == 0) {
        printf("memory_free(NULL) retornou 0, ou seja, status de erro porque NULL não é válido \n");     
        return 1;
    }
    return 0; // caso retorne algo que não é 1
}

//teste 3 : tenta alocar 0 bytes
int teste_alocar_zero(){

    printf("Teste 3: alocação de 0 bytes\n");

    void *brk_antes = setup_brk();
    char *ptr = memory_alloc(0);
    void *brk_depois = setup_brk();
    if(ptr){
        printf("Fracasso, ponteiro nulo foi alocado\n");
        printf("Brk antes da alocação: %p\n", brk_antes);
        printf("Brk depois da alocação: %p\n", brk_depois);
        memory_free(ptr);
        return 0;
    } else{
        printf("Sucesso, ponteiro retornou nulo\n");
        if (brk_antes != brk_depois) {
            printf("Falha, alocador retornou NULL mas mudou o BRK!\n");
            return 0;
        }
        printf("Brk antes da alocação: %p\n", brk_antes);
        printf("Brk depois da alocação: %p\n", brk_depois);
        return 1;
    }
}

// teste 4 : tenta reutilizar um bloco para alocar memoria
int teste_reutilizacao_exata(){

    printf("Teste 4: reutilização de blocos\n");
    void *ptr0 = memory_alloc(128);
    void *ptr1 = memory_alloc(128);
    void *brk_antes = setup_brk();
    memory_free(ptr0);

    printf("Tamanho da lista: %ld\n", LIST_SIZE);

    char *ptr2 = memory_alloc(128);
    void *brk_depois = setup_brk();

    if(ptr2 != ptr0) {
        printf("ponteiros diferentes\n");
        return 0; }
    if(brk_antes != brk_depois) {
        printf("brk nao ficou igual\n");
        return 0; }
    if (LIST_SIZE != 0) {
        printf("ta falando que tem livre ainda \n");
            return 0;
    }

    printf("Brk antes da alocação: %p\n", brk_antes);
    printf("Brk depois da alocação: %p\n", brk_depois);
    printf("Ponteiro 1: %p\n", ptr1);
    printf("Ponteiro 2: %p\n", ptr2);

    memory_free(ptr1);
    memory_free(ptr2);
    return 1;
}

// teste 5 : testa o split_block, ou seja, se o bloco alocado for muito grande
// ele divide entre o necessário e o que sobra
int teste_divisao_de_bloco(){
    
    printf("Teste 5: Fragmentação de um bloco\n");

    void *ptr_grande = memory_alloc(1024);
    void *ptr_aux = memory_alloc(128); // ponteiro auxiliar para não contrair a heap
    memory_free(ptr_grande);

    void *brk_antes = setup_brk();
    char *ptr_menor = memory_alloc(1000);
    printf("Tamanho da lista: %ld\n", LIST_SIZE);
    char *ptr_minimo = memory_alloc(8); //sobrou 24 porém 16 bytes é de metadado
    void *brk_depois = setup_brk();

    if(brk_antes != brk_depois) return 0;
    
    if (LIST_SIZE != 0){
        printf("lista falhou");
        return 0;
    }

    printf("Brk antes da alocação: %p\n", brk_antes);
    printf("Brk depois da alocação: %p\n", brk_depois);

    printf("Tamanho da lista: %ld\n", LIST_SIZE);
    printf("Ponteiro grande: %p\n", ptr_grande);
    printf("Ponteiro minimo: %p\n", ptr_minimo); 
    printf("Ponteiro menor: %p\n", ptr_menor);

    memory_free(ptr_menor);
    memory_free(ptr_minimo);
    memory_free(ptr_aux);

    return 1;
}

// teste 6: testa se junta dois blocos adjacentes quando dá free
int teste_juntar_dois_blocos(){
    
    printf("Teste 6: Junta dois blocos seguidos que foram liberados \n");
    
    void *ptr1 = memory_alloc(128);
    void *ptr2 = memory_alloc(128);
    void *ptr_aux= memory_alloc(128); // ponteiro auxiliar para não contrair a heap

    memory_free(ptr1);
    if (LIST_SIZE != 1) return 0;

    printf("Tamanho da lista após liberar o primeiro ponteiro: %ld\n", LIST_SIZE);

    memory_free(ptr2);
    printf("Tamanho da lista após liberar o segundo ponteiro: %ld\n", LIST_SIZE);
    if (LIST_SIZE != 1) return 0;

    memory_free(ptr_aux);

    return 1;
        
}

// teste 7: testa se junda três blocos adjacentes quando dá free (junta o de trás e o de frente)
int teste_juntar_tres_blocos(){
    
    printf("Teste 7: Junta três blocos seguidos que foram liberados \n");
    
    void *ptr1 = memory_alloc(128);
    void *ptr2 = memory_alloc(128);
    void *ptr3 = memory_alloc(128);
    void *ptr_aux= memory_alloc(128); // ponteiro auxiliar para não contrair a heap

    memory_free(ptr1);
    if (LIST_SIZE != 1) return 0;

    printf("Tamanho da lista após liberar o primeiro ponteiro: %ld\n", LIST_SIZE);

    memory_free(ptr3);
    printf("Tamanho da lista após liberar o segundo ponteiro: %ld\n", LIST_SIZE);
    if (LIST_SIZE != 2) return 0;

    memory_free(ptr2);
    printf("Tamanho da lista após liberar o segundo ponteiro: %ld\n", LIST_SIZE);
    if (LIST_SIZE != 1) return 0;

    memory_free(ptr_aux);

    return 1;
        
}

// teste 8: verifica se brk diminui quando da free no topo da heap
int teste_contracao_heap(){

    printf("Teste 8: verifica se o brk diminui após liberar o bloco do topo\n");
    
    void *ptr_aux = memory_alloc(128);
    void *brk_inicio = setup_brk();
    void *ptr_topo = memory_alloc(128);

    void *brk_topo = setup_brk();

    memory_free(ptr_topo);

    void *brk_fim = setup_brk();

    if(brk_inicio != brk_fim) return 0;

    printf("Brk após alocar o primeiro ponteiro: %p\n", brk_inicio);
    printf("Brk após alocar o segundo ponteiro (topo): %p\n", brk_topo);
    printf("Brk após remover da heap o bloco do topo: %p\n", brk_fim);


    memory_free(ptr_aux);

    return 1;

}

// teste 9: verifica se tá fazendo worst fit
int teste_worst_fit_especifico(){
    printf("Teste 9: testa o worst fit\n");

    void *ptr1 = memory_alloc(64);
    void *ptr_aux1 = memory_alloc(16); // ponteiros auxiliares para não o ocorrer o merge
    void *ptr2 = memory_alloc(128);
    void *ptr_aux2 = memory_alloc(16);
    void *ptr3 = memory_alloc(256);
    void *ptr_aux3 = memory_alloc(16);

    memory_free(ptr1);
    memory_free(ptr2);
    memory_free(ptr3);
    printf("Tamanho da lista após liberar os três primeiros ponteiro: %ld\n", LIST_SIZE);


    void *novo_ptr = memory_alloc(16);

    printf("Ponteiro antigo do ptr3: %p\n", ptr3);
    printf("Ponteiro novo (que deve reutilizar o antigo): %p\n", novo_ptr);
    

    if(novo_ptr != ptr3) return 0;

    memory_free(ptr_aux1);
    memory_free(ptr_aux2);
    memory_free(ptr_aux3);
    memory_free(novo_ptr);

    return 1;

}

// teste10: verifica se o is_valid_header está validando mesmo o ponteiro
// mesmo que passe no teste de estar no intervalo da heap e ser multiplo de 8
int teste_free_invalido() {

    printf("Teste 10: testa um free invalido no meio do bloco (não é inicio dos dados)\n");

    void *ptr = memory_alloc(1000);
    int tentativa = memory_free(ptr+16);
    printf("Tentativa de free em ponteiro que não é inicio do dado: %d \n", tentativa);

    if (tentativa == 1) {
        printf(" Free errado foi validado \n");
        memory_free(ptr);
        return 0;
    }
    
    printf("Free errado não foi validado \n");
    memory_free(ptr);
    return 1;
}

//chama os testes
int main() {

    printf("COMEÇANDO O TRABALHO DE SB -- printf de debug\n\n");

    if (TESTE1) {    
        if(teste_alocacao_simples()){
            printf("Teste 1 foi um sucesso\n\n");
        }else{
            printf("Teste 1 falhou\n\n");
        }
    }
    
    if (TESTE2) {
        if(teste_liberar_null()){
            printf("Teste 2 foi um sucesso\n\n");
        }else{
            printf("Teste 2 falhou\n\n");
        }
    }

    if (TESTE3) {
        if(teste_alocar_zero()){
            printf("Teste 3 foi um sucesso\n\n");
        }else{
            printf("Teste 3 falhou\n\n");
        }
    }

    if (TESTE4) {
        if(teste_reutilizacao_exata()){
            printf("Teste 4 foi um sucesso, o bloco fui reutilizado\n\n");
        }else{
            printf("Teste 4 falhou\n\n");
        }
    }

    if (TESTE5) {
        if(teste_divisao_de_bloco()){
            printf("Teste 5 foi um sucesso, um bloco de 1 byte foi criado e colocado na lista\n\n");
        }else{
            printf("Teste 5 falhou\n\n");
        }
    }
    
   
    if (TESTE6) {
        if(teste_juntar_dois_blocos()){
            printf("Teste 6 foi um sucesso\n\n");
        }else{
            printf("Teste 6 falhou\n\n");
        }
    }

    if (TESTE7) {
        if(teste_juntar_tres_blocos()){
            printf("Teste 7 foi um sucesso\n\n");
        }else{
            printf("Teste 7 falhou\n\n");
        }
    }

    if (TESTE8) {
        if(teste_contracao_heap()){
            printf("Teste 8 foi um sucesso\n\n");
        }else{
            printf("Teste 8 falhou\n\n");
        }
    }

    if (TESTE9) {
        if(teste_worst_fit_especifico()){
            printf("Teste 9 foi um sucesso\n\n");
        }else{
            printf("Teste 9 falhou\n\n");
        }
    }

    if (TESTE10) {
        if(teste_free_invalido()) {
            printf("Teste 10 foi um sucesso\n\n");
        } else{
            printf("Teste 10 falhou\n\n");
        }
    }
    return 0;
}
