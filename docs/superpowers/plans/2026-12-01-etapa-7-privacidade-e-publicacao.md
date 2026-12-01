# Etapa 7 · Privacidade e publicação

O backend do Caneta+ está provisionado em São Paulo (`sa-east-1`). As migrações de privacidade, compras nas lojas e biblioteca já constam no histórico desse banco. Os identificadores das migrações no repositório correspondem aos nomes registrados no banco.

## Homologação

1. Hospedar `painel/` com Node e configurar `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` e `PAINEL_URL`. Configure `SUPABASE_SERVICE_ROLE_KEY`, `CRON_SECRET`, `RESEND_API_KEY` e `ALERTAS_DE` apenas no ambiente de servidor. As rotas `/api/alertas` e `/api/exclusoes` exigem o segredo e podem ser agendadas com a configuração em `painel/vercel.json`.
2. No Supabase Auth, configurar o domínio do painel como Site URL e instalar um SMTP para autenticação. No modelo de recuperação, apontar o botão para `{{ .SiteURL }}/auth/redefinir?token_hash={{ .TokenHash }}`. Validar por e-mail e conferir senha nova, link expirado e reuso do link. A pessoa volta ao aplicativo para entrar.
3. No ambiente de homologação, confirmar que o JSON só exporta os dados do titular. Excluir uma conta de teste, verificar o estado local e conferir a remoção do usuário do Auth pela fila em `/api/exclusoes`. Conferir a retenção pseudonimizada exigida para consentimentos e assinaturas.
4. Configurar RevenueCat e as lojas com os três períodos. Cadastrar o direito `premium`, usar a oferta corrente e os pacotes padrão mensal, trimestral e anual. Configurar `/api/webhooks/revenuecat` com cabeçalho `Authorization: Bearer <segredo>`. Nas regras de restauração, manter a compra com a conta Caneta+ original. Manter projetos e bancos distintos para homologação e produção.
5. Homologar a página web `/assinatura` da AbacatePay com credenciais e produtos de teste. O app móvel usa a compra da loja. Antes de oferecer checkout externo no app, implementar o programa de pagamento externo aplicável à loja e à região. Testar volta do checkout, renovação, cancelamento e estorno no ambiente correspondente.
6. Importar `supabase/conteudo/rotina-rascunho.sql` no ambiente apropriado. Registrar a licença das ilustrações. Concluir a revisão profissional antes de publicar no painel admin. A biblioteca de artigos tem seis rascunhos na migração e 14 em `supabase/conteudo/artigos-rascunho.sql`. O catálogo inicial ainda precisa ser ampliado para as metas do plano.
7. Testar em celular real os lembretes de aplicação e retorno, a exclusão, o compartilhamento do JSON, a recuperação por e-mail, renovação, restauro e troca de conta. Usar o bundle ID do app cadastrado e certificados oficiais. Configurar a chave de upload em `app/android/key.properties` e a assinatura do iOS no Xcode. Depois dos testes e da confirmação de envio, publicar as builds nos canais de teste das lojas.

O Android usa API mínima 24 para as compras nativas. Os arquivos de ambiente, chaves de assinatura e segredos ficam fora do Git.
