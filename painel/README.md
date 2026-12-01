# Caneta+ · Painel médico

Painel gratuito para médicos verificados e seus pacientes vinculados.

## Desenvolvimento

1. Configure as migrações do repositório em um Supabase de desenvolvimento.
2. Copie `.env.example` para `.env.local` e preencha a URL, a chave pública e a URL do painel.
3. No Supabase Auth, inclua `<PAINEL_URL>/auth/confirmar` na lista de redirecionamentos permitidos.
4. Rode `npm ci` e `npm run dev` nesta pasta. Use uma conta de médico e uma de paciente de teste. O papel `admin` é concedido pelo operador no banco, nunca no cadastro público.
5. Aprove o CRM de teste em `/admin`, vincule pelo código em Perfil › Meus médicos e volte ao painel. Confira o retorno no app depois de retomar a sessão com conexão.

`npm run typecheck` valida os tipos e `npm run build` valida o build de produção.

## Alertas por e-mail

O agendador chama `GET /api/alertas` às 08h em São Paulo (11h UTC na configuração da Vercel). São necessários um remetente com domínio verificado no Resend e as quatro variáveis de servidor descritas em `.env.example`. O agendador envia `Authorization: Bearer <CRON_SECRET>`. O e-mail direciona ao painel e inclui somente texto genérico. O app atualiza a data de retorno ao abrir a conta, voltar ao primeiro plano ou recuperar conexão.

Antes de ativar o agendador em produção, teste com destinatários controlados e valide os limites de geração de alertas com o profissional responsável.

## Relatórios

Os relatórios diário e mensal estão na ficha do paciente com Premium ativo. Cada consulta e download passa pela mesma validação do Supabase e gera registro de acesso. Proteína e treino aparecem quando o paciente autorizou esse compartilhamento em **Perfil › Meus médicos**. A revogação remove esses dados dos próximos acessos. Os PDFs são gerados sob demanda e entregues sem cache.

`npm test` verifica seleção de período, apresentação do resumo e geração do PDF.
