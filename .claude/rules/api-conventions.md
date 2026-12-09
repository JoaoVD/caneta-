---
paths:
  - "supabase/**"
  - "app/lib/dados/**"
  - "painel/**"
---

# Banco, API e privacidade (Supabase)

## Acesso aos dados
- O app e o painel falam direto com o Supabase (PostgREST + RPC). Toda regra de acesso mora no banco, em RLS e funções — nunca confie no cliente.
- Tabela nova com dado de paciente: RLS ligada; `select`, `insert`, `update` e `delete` só do dono (`using` **e** `with check`). Não há acesso de terceiros: compartilhar é sempre a pessoa exportando o próprio resumo.
- Escrita sensível (consentimentos, assinaturas, publicação de conteúdo) só por funções `security definer` com checagem de `auth.uid()`; tabelas sem política de escrita para o cliente.
- Campos controlados pelo sistema (papel, `teste_gratis_usado`) são protegidos por gatilhos que barram `authenticated`/`anon`. Função `security definer` nova que escreva nessas tabelas em nome do cliente precisa checar autorização por conta própria (ver `supabase/README.md`).

## Convenções de RPC
- Nome em português no infinitivo ou como pergunta booleana: `registrar_consentimento`, `iniciar_teste_gratis`, `e_premium`.
- Parâmetros com prefixo `p_`; erros com `raise exception '<mensagem em português>'` — o app mostra a mensagem ao usuário, então ela precisa fazer sentido para ele.
- Revogue `execute` de `public, anon` em funções que o app não deve chamar sem login.

## Sincronização do app
- Registros do paciente têm `id` UUID gerado no aparelho e são enviados por upsert (`onConflict: 'id'`; sintomas por `paciente_id,dia`), para que reenviar nunca duplique.

## LGPD
- Consentimento sempre com finalidade, versão do texto e data.
- Não registre dados de saúde em logs, analytics ou mensagens de erro.
- Dados hospedados em São Paulo (`sa-east-1`).
