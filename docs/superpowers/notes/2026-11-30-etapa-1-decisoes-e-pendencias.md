# Etapa 1 — decisões tomadas durante a execução e pendências

## Decisões (podem ser revistas)
1. Guardas de campos controlados pelo sistema (papel, status/código do médico, teste_gratis_usado) só bloqueiam papéis de cliente (`authenticated`/`anon`); funções do sistema e `service_role` passam.
2. Extensões no schema `extensions`, como no Supabase.
3. Médico que altera CRM/UF volta a "pendente" e precisa de nova aprovação; o código fica inativo até lá.
4. `gerar_codigo_medico` não é chamável pelo app.
5. Médico só acessa pacientes enquanto estiver **verificado** (vínculo não é desfeito; nova aprovação devolve o acesso).
6. Versão do texto de consentimento é obrigatória; médico vê só vínculos ativos.
7. Verificação de 18+ por comparação de datas (corrige bug de fim de mês/ano bissexto).
8. Médico vinculado lê os dados cadastrais e o tratamento do paciente (necessário para idade, medicamento e adesão no painel).
9. Exclusão de conta hoje apaga consentimentos e assinaturas em cascata — decisão adiada para a etapa 7 (retenção legal).
10. Nome vindo do login Google/Apple (`full_name`/`name`) é aproveitado.

## Pendências menores (não bloqueiam)
- Normalizar CRM/UF e exigir unicidade só entre médicos verificados (evita que alguém "ocupe" o CRM de outro médico).
- Paciente vê celular e CRM do médico vinculado; considerar uma visão reduzida.
- Admin lê nomes de todos os pacientes; considerar restringir.
- Limite de tentativas na geração de código do médico.
- `(select auth.uid())` nas políticas para desempenho; padronizar nomes e `to authenticated`.
- Lacunas de cobertura de testes listadas nas revisões (sintomas, update/delete próprios, anon).
