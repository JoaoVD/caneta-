# Acompanhante pessoal, sem médico no app — decisões e pendências

Data: 09/12/2026

## Decisões

1. **O Caneta+ passa a ser um acompanhante pessoal e independente.** Saem o painel do médico, o vínculo por código, o consentimento de compartilhamento, os alertas ao médico e o passo "médico" do onboarding.
   - Por quê: o médico não tinha incentivo para abrir o painel, os alertas criavam responsabilidade para ele, e o canal (médico) e a receita (assinatura da pessoa) puxavam para lados opostos. Sem alertas a terceiros, o app também fica mais longe do enquadramento como dispositivo médico.
2. **O centro do app é a tela "O que eu como agora?"**: a pessoa diz como está (bem, enjoada, sem fome, com fome) e recebe uma sugestão de refeição da biblioteca.
   - Por quê: o app precisa devolver mais do que pede. Um tracker faz a pessoa voltar por duas semanas; uma resposta útil no momento difícil faz ela voltar todo dia.
3. **Foto do prato entra, a serviço da proteína.** A pergunta é "esse prato está bom de proteína?", com dica do que acrescentar; calorias ficam em segundo plano. É a única IA da v1.
4. **Dia da Caneta:** resumo semanal depois da aplicação, com uma meta para a semana seguinte.
5. **Sintomas em três níveis:** orientação de conforto (comum), "converse com seu médico" (repetido ou piorando) e "procure atendimento agora" (sinal de alarme, offline). Nunca remédio, dose ou diagnóstico.
6. **O modo dia de enjoo é gratuito.** Não se cobra no pior momento. O premium é vendido como "não perder o resultado".
7. **O painel Next.js fica só com o admin**, o checkout e os webhooks de pagamento.
8. **Resumo em PDF continua**, exportado e compartilhado pela própria pessoa.

## Pendências

- [x] Remoção do código de médico e treino (app, banco, painel): `docs/superpowers/plans/2026-12-09-remover-medico-e-treino.md`.
- [ ] Tela para a pessoa informar a data da próxima consulta (o lembrete já existe).
- [ ] Plano da tela "O que eu como agora?" e das tags de estado na biblioteca de refeições.
- [ ] Escolher o serviço de reconhecimento de alimentos e o contrato de dados.
- [ ] Escrever as orientações de sintoma (rascunho) e definir com médico consultor os limites dos três níveis.
- [ ] Revisão por nutricionista das sugestões por estado.
- [ ] Atualizar textos de privacidade e termos (sem médico; envio da foto).
- [x] Ficha do design system Caneta+ atualizada (sem médico e sem treino).
- [ ] Definir o canal de aquisição sem o médico.
- [ ] Validar a tela central com 5 pessoas em tratamento.

## Referência

Telas: canvas "Caneta+ — Tela central" (Hoje, Foto do prato, Dia da Caneta).
