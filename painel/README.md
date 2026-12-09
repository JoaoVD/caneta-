# Caneta+ · Painel

Painel web do Caneta+. Não há área de médico: o acompanhamento acontece no app. O painel cuida do que precisa de uma página web:

- **Admin:** revisão e publicação de conteúdo (artigos, receitas, parâmetros e sinais de alarme) em `/admin`.
- **Conta da pessoa:** assinatura Premium pelo checkout próprio (`/assinatura`), exclusão de conta (`/conta/excluir`), confirmação de e-mail e redefinição de senha.
- **Servidor:** webhooks de pagamento (AbacatePay e RevenueCat) e a limpeza diária das contas excluídas.

## Desenvolvimento

1. Configure as migrações do repositório em um Supabase de desenvolvimento.
2. Copie `.env.example` para `.env.local` e preencha a URL, a chave pública e a URL do painel.
3. No Supabase Auth, inclua `<PAINEL_URL>/auth/confirmar` na lista de redirecionamentos permitidos.
4. Rode `npm ci` e `npm run dev` nesta pasta. O papel `admin` é concedido pelo operador no banco, nunca no cadastro público.

`npm run typecheck` valida os tipos, `npm test` roda os testes de pagamento e `npm run build` valida o build de produção.

## Limpeza de contas excluídas

O agendador chama `GET /api/exclusoes` às 09h em São Paulo (12h UTC na configuração da Vercel), com `Authorization: Bearer <CRON_SECRET>`. Precisa também de `SUPABASE_SERVICE_ROLE_KEY`, descrita em `.env.example`.
