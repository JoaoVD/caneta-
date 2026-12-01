# Etapa 6 · Assinaturas

O Caneta+ usa a AbacatePay v2 para o checkout direto. Os preços são definidos no Supabase. O teste grátis de sete dias começa no app, sem cadastrar meio de pagamento. A assinatura começa separadamente quando o usuário decide comprar.

## Homologação da AbacatePay

1. No Modo Teste, cadastre três produtos recorrentes em BRL, cobrados à vista. Mensal: 2.990 centavos, `MONTHLY`. Trimestral: 7.490, `QUARTERLY`. Anual: 23.990, `ANNUALLY`.
2. Configure no servidor os IDs dos três produtos, a chave v2 com as permissões de leitura dos produtos, leitura e criação de checkout e leitura e cancelamento de assinaturas, além de `PAINEL_URL`. Veja [o modelo de ambiente](../../../painel/.env.example).
3. Cadastre o webhook HTTPS `/api/webhooks/abacatepay` para `subscription.completed`, `subscription.renewed`, `subscription.payment_failed`, `subscription.cancelled`, `checkout.refunded` e `checkout.lost`. Use um segredo próprio com pelo menos 32 caracteres e a chave pública de assinatura HMAC publicada na [documentação oficial](https://docs.abacatepay.com/pages/notificacoes/seguranca). O backend valida ambos antes de processar. O evento `checkout.completed` não altera o Premium, pois duplica a confirmação de assinatura.
4. Ative `ABACATEPAY_CHECKOUT_HABILITADO=true` no ambiente de teste. Para Pix Automático, confirme a liberação na AbacatePay em teste e produção, depois configure `ABACATEPAY_PIX_AUTOMATICO=true`.
5. Em um build de teste do app, use `--dart-define=CANETA_CHECKOUT_ABACATE=true` e `--dart-define=CANETA_COBRANCA_URL=https://...` com a URL HTTPS do backend. Verifique pagamento, renovação, falha, cancelamento, estorno e retomada de checkout. Confira em especial `currentPeriodEnd` na consulta de assinatura, porque ele define a validade e a confirmação fica em retentativa se a resposta não trouxer o campo.
6. Uma reserva fica vinculada a um checkout e impede dois links de assinatura em paralelo. Se a tentativa falhar antes da resposta e o provedor confirmar que nenhum checkout existe para a referência, o operador pode encerrar a reserva após verificar o ambiente e aguardar o fim da tentativa. Encerrar uma reserva local não cancela um checkout externo. Confirme com o provedor antes de liberar uma segunda compra.
7. Em produção, separe as chaves, produtos e webhook dos usados no teste. Confira a tarifa de cartão e a aprovação de Pix Automático com a AbacatePay. As compras de teste nunca devem usar a base de produção.

## Distribuição

A cobrança externa vem desligada nos builds móveis. O checkout abre no navegador por padrão. A ativação em versões distribuídas depende do fluxo aprovado para cada loja. Compras nativas, validação de transações e notificações de App Store e Google Play precisam ser integradas para completar a etapa 6. Os produtos nas lojas e os testes em dispositivos também dependem das contas de distribuição. A exclusão da conta de um assinante exige cancelar a recorrência antes de remover sua identificação; esse fluxo está na etapa 7.
