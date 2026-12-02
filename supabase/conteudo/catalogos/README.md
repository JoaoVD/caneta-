# Catálogos para revisão

Use Python 3.10 ou superior. A execução não usa dependências Python externas. Gere os arquivos de dados em pasta de acesso restrito fora do repositório, principalmente os arquivos da RepDB e seus derivados.

## Alimentação

```sh
python supabase/conteudo/catalogos/receitas.py /caminho/privado/receitas-br.sql
python supabase/conteudo/catalogos/receitas.py --csv /caminho/privado/receitas-revisao.csv
```

O gerador cria 200 fichas próprias. O catálogo inicial pode ser aplicado junto e os 16 códigos anteriores são preservados. A planilha mostra pesos, itens da TACO e classificação alimentar. O SQL preserva registros que já existem e começa tudo como rascunho.

A proteína é estimada com a TACO/NEPA-Unicamp, 4ª edição, Tabela 1. Os pesos seguem o estado de preparo da referência. A água adicionada no preparo não integra o total informado como peso dos ingredientes. O tempo é para montagem e preparo com os componentes já cozidos quando indicado. A classificação econômica é preliminar e varia por região e época. Antes de aprovar, revisar porção, preparo, marcas, ingredientes compostos, alergênicos, contaminação cruzada e a indicação editorial para o modo dia de náusea. O CSV serve para revisão. Alterações às fichas são incorporadas em `receitas.py` e `ingredientes_taco.py` antes da primeira carga. Para corrigir uma ficha que já foi importada, atualizar a linha em rascunho por operação editorial, preservando o histórico de publicação.

## Treino

Baixe o `exercises.json` gratuito do repositório oficial da RepDB para uma pasta privada. A versão usada na validação foi [240f802](https://github.com/RepDB/exercise-dataset/tree/240f80216db18050f19d9cd8402ca126476d2b96). Conserve o JSON e o CSV gerado juntos para manter a referência da edição.

```sh
python supabase/conteudo/catalogos/repdb.py selecionar /caminho/privado/exercises.json /caminho/privado/treinos-revisao.csv
python supabase/conteudo/catalogos/repdb.py rascunhos /caminho/privado/exercises.json /caminho/privado/treinos-rascunho.sql
```

A seleção é determinística. São 30 candidatos para casa sem equipamento, 35 para casa com equipamento e 35 para academia. O filtro usa exercícios de força, nível iniciante ou intermediário, equipagem e ilustrações estáticas do plano gratuito. Banco, barra fixa e outros apoios especializados encontrados no nome ou nas instruções direcionam a ficha para academia. A triagem inicial exclui exercícios de pescoço e movimentos explosivos identificados pelo nome. O profissional confirma a classificação aplicável e o equipamento antes de publicar.

A primeira carga é opcional. Cria rascunhos sem URL de imagem, com marcadores de revisão. A ausência de imagem impede a publicação pelo painel. O CSV indica as imagens de origem para o revisor escolher uma ilustração correta. Valide a postura da ilustração e o movimento antes de hospedar uma cópia permitida. Hospede os WebP por arquivo em endpoint HTTPS acessível ao app, sem índice público de arquivos e sem expor o pacote original nem um endpoint que redistribua o catálogo.

Preencha os campos editoriais em português. Use `|` para campos com várias opções. Em `contraindicacoes`, use `nenhuma` só quando a revisão concluir que nenhuma das limitações cadastradas se aplica. O código da alternativa deve apontar para uma ficha existente ou incluída no mesmo lote. Para lotes parciais, conserve o cabeçalho e inclua apenas as linhas completas.

| Campo | Opções |
|---|---|
| `grupo` | `empurrar`, `puxar`, `pernas`, `quadril`, `tronco`, `panturrilha` |
| `locais` | `casa_sem_equipamento`, `casa_com_equipamento`, `academia` |
| `niveis` | `iniciante`, `intermediario`, `60_mais` |
| `contraindicacoes` | `joelho`, `lombar`, `ombro`, ou `nenhuma` |

```sh
python supabase/conteudo/catalogos/repdb.py sql /caminho/privado/exercises.json /caminho/privado/treinos-editados.sql \
  --revisao /caminho/privado/treinos-revisao.csv --host midia.seu-dominio.br
```

Esse SQL insere ou atualiza os rascunhos e preserva fichas publicadas. A publicação ocorre depois no painel de revisão. Aplique o SQL de conteúdo no ambiente apropriado com uma conexão de operador, após validar o lote em homologação.

Fontes e atribuição

- Exercise data by [RepDB (repdb.co)](https://repdb.co). [Licença dos dados e das ilustrações estáticas](https://github.com/RepDB/exercise-dataset/blob/main/LICENSE-DATA.md)
- [Tabela Brasileira de Composição de Alimentos, NEPA-Unicamp, 4ª edição](https://nepa.unicamp.br/wp-content/uploads/sites/27/2023/10/taco_4_edicao_ampliada_e_revisada.pdf)
