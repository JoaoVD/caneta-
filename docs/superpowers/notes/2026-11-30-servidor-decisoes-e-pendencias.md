# Servidor adiantado — decisões e pendências

## Decisões
- **Acesso do médico não é registrado nas leituras diretas.** SELECTs diretos do médico em `pesos`, `aplicacoes`, `sintomas` e `alertas` (via `medico_ve_paciente`) não geram `acessos_medico`. Decisão para a etapa 4: servir a visão do paciente para o médico por uma RPC `SECURITY DEFINER` que registra o acesso, remover as políticas de SELECT diretas do médico e tornar `registrar_acesso` interna (sem `execute` para `authenticated`).
- **`hash_titular` é pseudonimização, não anonimização.** É SHA-256 sem sal de um UUID; quem conhece o UUID reproduz o hash. Por isso só `service_role` (e o sistema, via gatilhos `security definer`) executa a função.
- **Exclusão de médico:** consentimentos de pacientes com ele são revogados e os vínculos ficam como histórico inativo (`medico_id` nulo, sem dado de saúde). `acessos_medico` guarda um snapshot do médico (hash, nome, CRM, UF) para o paciente continuar vendo quem acessou.
- **`resumo_mensal`** recebe `p_agora` (padrão `now()`): o mês em curso só conta até a data local de hoje (America/Sao_Paulo); mês futuro devolve 0 previstas e adesão nula.

## Pendências
- Etapa 7: a Edge Function que apaga `auth.users` deve apagar também a linha de `exclusoes_pendentes` e cancelar a cobrança recorrente das assinaturas retidas com status `ativa`.
- Ainda não há expurgo das linhas retidas (consentimentos, assinaturas, acessos, vínculos históricos) depois do prazo legal (spec 10.1): item da etapa 7.
- Apagar `auth.users` direto (admin) não passa por `excluir_minha_conta`, então consentimentos não são revogados e os dados não são limpos. Usar a função ou criar uma guarda.
- Postas de lado: adesão para pacientes gratuitos (spec 7) versus `resumo_mensal` premium; `tratamento_encerrado` dispara na troca de tratamento; teste grátis "uma vez por conta" versus novo cadastro; exclusão dos PDFs armazenados.
