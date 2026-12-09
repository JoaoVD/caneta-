import { abacate, confirmarWebhook, dataIso, objeto, type AssinaturaAbacate } from "../../../../dados/abacatepay";
import { bancoCobranca, respostaCobranca } from "../../../../dados/cobranca";
import { uuidValido } from "../../../../dados/validacao";

const eventos = new Map([
  ["subscription.completed", "pago"], ["subscription.renewed", "pago"],
  ["subscription.payment_failed", "falha"], ["subscription.cancelled", "cancelado"],
  ["checkout.refunded", "estornado"], ["checkout.lost", "estornado"],
]);

export async function POST(pedido: Request) {
  const segredo = process.env.ABACATEPAY_WEBHOOK_SECRET;
  const chavePublica = process.env.ABACATEPAY_WEBHOOK_PUBLIC_KEY;
  if (!segredo || !chavePublica) return respostaCobranca({}, 503);

  const segredoRecebido = pedido.headers.get("X-Webhook-Secret")
    ?? new URL(pedido.url).searchParams.get("webhookSecret") ?? "";
  const corpo = Buffer.from(await pedido.arrayBuffer());
  const assinatura = pedido.headers.get("X-Webhook-Signature") ?? "";
  if (!confirmarWebhook(corpo, assinatura, segredoRecebido, segredo, chavePublica)) {
    return respostaCobranca({}, 401);
  }

  try {
    const evento = objeto(JSON.parse(corpo.toString("utf8")));
    if (evento.apiVersion !== 2 || evento.devMode !== (process.env.ABACATEPAY_AMBIENTE !== "producao")) {
      return respostaCobranca({}, 400);
    }
    const tipo = eventos.get(String(evento.event));
    if (!tipo) return respostaCobranca({});
    const dados = objeto(evento.data);
    const checkout = objeto(dados.checkout);
    const assinatura = objeto(dados.subscription);
    const pagamento = objeto(dados.payment);
    if (typeof evento.id !== "string" || typeof checkout.id !== "string" || !checkout.id.startsWith("bill_")) {
      return respostaCobranca({}, 400);
    }

    const banco = bancoCobranca();
    const referencia = typeof checkout.externalId === "string" && uuidValido(checkout.externalId)
      ? checkout.externalId : null;
    const consulta = banco.from("abacate_checkouts").select("id,produto,valor_centavos");
    const { data: reserva, error: erroReserva } = await (referencia
      ? consulta.eq("id", referencia) : consulta.eq("checkout_externo", checkout.id)).maybeSingle();
    if (erroReserva) return respostaCobranca({}, 503);
    if (!reserva) return respostaCobranca({});

    const item = Array.isArray(checkout.items) && checkout.items.length === 1 ? objeto(checkout.items[0]) : {};
    const origem = tipo === "estornado" ? checkout.updatedAt
      : tipo === "cancelado" ? assinatura.canceledAt ?? assinatura.updatedAt
      : pagamento.updatedAt ?? assinatura.updatedAt;
    const externa = typeof assinatura.id === "string" && assinatura.id.startsWith("subs_") ? assinatura.id : null;
    if (!dataIso(origem) || item.id !== reserva.produto || item.quantity !== 1 || checkout.amount !== reserva.valor_centavos) {
      return respostaCobranca({}, 400);
    }
    const { data: repetido, error: erroEvento } = await banco.from("abacate_eventos").select("id").eq("id", evento.id).maybeSingle();
    if (erroEvento) return respostaCobranca({}, 503);
    if (repetido) return respostaCobranca({});

    let pagoAte: string | null = null;
    if (tipo === "pago") {
      if (!externa || assinatura.currency !== "BRL"
          || !["PAID", "APPROVED"].includes(String(pagamento.status))
          || pagamento.paidAmount !== reserva.valor_centavos) return respostaCobranca({}, 400);
      const confirmada = await abacate<AssinaturaAbacate>(`subscriptions/get?id=${encodeURIComponent(externa)}`);
      if (confirmada.id !== externa || confirmada.checkoutId !== checkout.id || confirmada.amount !== reserva.valor_centavos
          || confirmada.devMode !== evento.devMode || !dataIso(confirmada.currentPeriodEnd)) {
        return respostaCobranca({}, 503);
      }
      pagoAte = confirmada.currentPeriodEnd;
    }

    const { error } = await banco.rpc("evento_abacate", {
      p_evento: evento.id, p_referencia: reserva.id, p_checkout: checkout.id,
      p_assinatura: externa, p_tipo: tipo, p_produto: item.id,
      p_valor: reserva.valor_centavos, p_ocorreu: origem, p_pago_ate: pagoAte,
    });
    return respostaCobranca({}, error ? 503 : 200);
  } catch {
    return respostaCobranca({}, 503);
  }
}
