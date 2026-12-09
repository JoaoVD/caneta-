# Remover médico e treino do Caneta+

Data: 09/12/2026 · Design: `docs/superpowers/specs/2026-11-30-app-acompanhamento-glp1-design.md` (revisão de 09/12) · Decisão: `docs/superpowers/notes/2026-12-09-acompanhante-pessoal-decisoes-e-pendencias.md`

O Caneta+ passa a ser um acompanhante pessoal. Este plano tira do banco, do app, do painel e da documentação tudo o que existia para o médico (vínculo, painel, alertas, acessos, CRM) e o que restava do treino (já fora do app desde 04/12).

## Tarefas

### 1. Banco (`supabase/`)
- [x] Migração `20261209130000_remover_medico_e_treino.sql`:
  - reescreve `ao_criar_usuario`, `e_premium`, `autorizar_relatorio`, `resumo_diario`, `resumo_mensal`, `relatorio_diario`, `relatorio_mensal`, `habitos_do_periodo`, `rotina_semanal`, `registrar_consentimento`, `excluir_minha_conta`, `exportar_meus_dados`, `baixar_meus_dados`, `admin_catalogo` e `admin_publicar_conteudo` sem médico e sem treino;
  - apaga as funções só de médico, alertas e treino;
  - apaga `alertas_vistos`, `resumos_alertas_enviados`, `alertas`, `acessos_medico`, `vinculos`, `medicos`, `registros_treino`, `exercicios`, as colunas de treino e `limitacoes` de `preferencias`, e `consentimentos.medico_id`;
  - apaga os parâmetros `alerta_*`, o artigo `rotina-treino` e os enums de médico, alerta e treino; troca `papel` por (`paciente`, `admin`) e `finalidade_consentimento` por (`uso_app`).
- [x] Testes: saem os testes só de médico e de treino; os demais trocam o médico por "outra conta logada sem cadastro de paciente"; `26_sem_medico_e_treino.sql` prova que nada sobrou. O teste de exportação deixa de olhar os dígitos de `gerado_em`, que às vezes coincidiam com os valores do paciente B.
- [x] Conteúdo: saem os exercícios de `rotina-rascunho.sql`, os artigos de treino e de médico e o gerador da RepDB.

### 2. App (`app/`)
- [x] Saem a tela Meus médicos, `vinculos_repositorio.dart`, o passo do médico no onboarding e a autorização de hábitos para médicos.
- [x] Onboarding com 5 passos (`versao_fluxo: 3`); rascunhos dos fluxos 1 e 2 caem no passo equivalente.
- [x] Sincronização sem `registros_treino`; rota `/treino` removida.
- [x] Textos de alarme, consentimento, boas-vindas e assinatura sem "médico vinculado".
- [x] O lembrete de consulta (`RetornoLocal`) continua, agora como data pessoal; falta a tela para a pessoa informar a data.

### 3. Painel (`painel/`)
- [x] Saem cadastro e CRM de médico, lista e ficha de pacientes, relatórios em PDF, alertas por e-mail e o agendador `/api/alertas`.
- [x] Ficam o admin de conteúdo (sem exercícios), assinatura, exclusão de conta, auth e webhooks de pagamento. `pdf-lib` e `qrcode` saem das dependências.

### 4. Documentação
- [x] `CLAUDE.md`, `README.md`, `.claude/`, `design/README.md`, `design/telas/` (saem Treino, Pacientes e Ficha), `supabase/README.md`, `painel/README.md`.

## Verificação
- `bash supabase/tests/run.sh`: todos os testes passam.
- `cd app && flutter analyze && flutter test`: sem avisos; todos os testes passam.
- `cd painel && npm run typecheck && npm test && npm run build`: sem erros.
- `python -m unittest` em `supabase/conteudo/catalogos`: passa.

## Antes de aplicar em um Supabase existente
A migração apaga dados de médico e de treino sem volta. O app ainda não foi lançado, então só há dados de teste. Contas de médico de teste perdem o perfil; apague o login delas em Authentication › Users.
