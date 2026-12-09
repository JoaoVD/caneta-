# Catálogos para revisão

Use Python 3.10 ou superior. A execução não usa dependências Python externas. Gere os arquivos de dados em pasta de acesso restrito fora do repositório.

## Alimentação

```sh
python supabase/conteudo/catalogos/receitas.py /caminho/privado/receitas-br.sql
python supabase/conteudo/catalogos/receitas.py --csv /caminho/privado/receitas-revisao.csv
```

O gerador cria 200 fichas próprias. O catálogo inicial pode ser aplicado junto e os 16 códigos anteriores são preservados. A planilha mostra pesos, itens da TACO e classificação alimentar. O SQL preserva registros que já existem e começa tudo como rascunho.

A proteína é estimada com a TACO/NEPA-Unicamp, 4ª edição, Tabela 1. Os pesos seguem o estado de preparo da referência. A água adicionada no preparo não integra o total informado como peso dos ingredientes. O tempo é para montagem e preparo com os componentes já cozidos quando indicado. A classificação econômica é preliminar e varia por região e época. Antes de aprovar, revisar porção, preparo, marcas, ingredientes compostos, alergênicos, contaminação cruzada e a indicação editorial para o modo dia de náusea. O CSV serve para revisão. Alterações às fichas são incorporadas em `receitas.py` e `ingredientes_taco.py` antes da primeira carga. Para corrigir uma ficha que já foi importada, atualizar a linha em rascunho por operação editorial, preservando o histórico de publicação.

Fontes e atribuição

- [Tabela Brasileira de Composição de Alimentos, NEPA-Unicamp, 4ª edição](https://nepa.unicamp.br/wp-content/uploads/sites/27/2023/10/taco_4_edicao_ampliada_e_revisada.pdf)
