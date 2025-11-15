#include <stdio.h>
#include <string.h> 
#include "bst.h"

// Protótipos da Biblioteca Assembly
extern void* memory_alloc(unsigned long size);
extern int memory_free(void* ptr);


struct tree_t *tree_create(){
    struct tree_t *t = memory_alloc(sizeof(struct tree_t));
    if(!t)
        return NULL;

    t->root = NULL;

    return t;
}

struct node_t *node_create(char *data, int key){
    struct node_t *n = memory_alloc(sizeof(struct node_t));
    if(!n)
        return NULL;

    n->left = NULL;
    n->right = NULL;
    n->parent = NULL;
    n->data = data;
    n->key = key;

    return n;
}

struct node_t *node_search (struct node_t *n, int key){

    if(!n){
      return NULL;
   }

   if(n->key > key)
      return node_search(n->left, key);
   else if(n->key < key)
      return node_search(n->right, key);

   return n;
}

void print_tree (struct node_t *root, int h){ 
   if(root == NULL) return;
   print_tree(root->left, h + 1);
   printf("%d,%d, %s\n", root->key, h, root->data);
   print_tree(root->right, h + 1);
   return;
}

struct node_t *tree_max(struct node_t *x){
   while(x->right != NULL)
      x = x->right;
   return x;
}


void tree_insert(struct tree_t *t, int key, char* data){

    if(!t)
        return;

    char *memoria_alocada = memory_alloc(strlen(data) + 1);
    if(!memoria_alocada)
        return;

    strcpy(memoria_alocada, data);

    struct node_t *n = node_create(memoria_alocada, key);
    if(!n){
        memory_free(memoria_alocada);
        return;
    }
    struct node_t *aux = t->root;
    struct node_t *aux2 = NULL;

    while(aux != NULL){
        aux2 = aux;

        if(aux->key > key){
            aux = aux->left;
        }else {
            aux = aux->right;
        }
    }

    n->parent = aux2;

    if (!aux2) {
        t->root = n;
    }
    else if(aux2->key > key){
        aux2->left = n;
    }
    else{
        aux2->right = n;
    }

}

void rb_transplant(struct tree_t *t, struct node_t *u, struct node_t *v){
   if(u->parent == NULL)
      t->root = v;
   else if(u == u->parent->left)
      u->parent->left = v;
   else u->parent->right = v;

    if (v != NULL)
       v->parent = u->parent;
}


void tree_delete(struct tree_t *t, int key){
    if(!t || !t->root)
        return;

    struct node_t *z = node_search(t->root, key);

    if (z == NULL) {
        printf("Nó com chave %d não encontrado. Nada para deletar.\n", key);
        return;
    }

    struct node_t *y = z;
    struct node_t *x;

    if (z->left == NULL) {
        x = z->right;
        rb_transplant(t, z, z->right);
    }
    else if(z->right == NULL){
        x = z->left;
        rb_transplant(t, z, z->left);
    }
    else{
        y = tree_max(z->left);//escolhe o antecessor
        x = y->left;
        if(y != z->left){

            rb_transplant(t, y, y->left);
            y->left = z->left;
            y->left->parent = y;
        } else{

        if (x != NULL)
            x->parent = y;
        }

        rb_transplant(t, z, y);
        y->right = z->right;
        y->right->parent = y;
        }

        memory_free(z->data);
        memory_free(z);

}

void free_tree(struct node_t *n){

    if(!n)
        return;

    free_tree(n->left);
    free_tree(n->right);

    memory_free(n->data);
    memory_free(n);

    return;
}

void tree_print_in_order(struct node_t *n){

    if(!n)
        return;

    tree_print_in_order(n->left);
    printf("%d\n", n->key);
    tree_print_in_order(n->right);

    return;
}