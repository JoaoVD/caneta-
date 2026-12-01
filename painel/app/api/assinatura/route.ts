import { abacate, ciclos, dataIso, ErroAbacate, objeto, planoValido, urlCheckout, type CheckoutAbacate, type Plano, type AssinaturaAbacate } from "../../../dados/abacatepay";
import { bancoCobranca, respostaCobranca, usuarioDaCobranca } from "../../../dados/cobranca";

type Reserva = {
  id: string;
  novo: boolean;
  plano: Plano;
  produto: string;
  valor_centavos: number;
  checkout_externo: string | null;
  assinatura_externa: string | null;
};

export async function POST(pedido: Request) {
  if (process.env.ABACATEPAY_CHECKOUT_HABILITADO !== "true") {
    return respostaCobranca({ mensagem: "Checkout indisponível." }, 503);
  }
  try {
    const usuario = await usuarioDaCobranca(pedido);
    if (!usuario) return respostaCobranca({}, 401);
    const parametros = objeto(await pedido.json().catch(() => null));
    const plano = parametros.plano;
    if (!planoValido(plano)) return respostaCobranca({ mensagem: "Selecione um plano." }, 400);
    const produto = process.env[`ABACATEPAY_PRODUTO_${plano.toUpperCase()}`];
    if (!produto || !process.env.PAINEL_URL) throw new ErroAbacate(503);
    const retorno = new URL("/assinatura/retorno", process.env.PAINEL_URL).href;
    const banco = bancoCobranca();
    const { data: preco, error: erroPreco } = await banco.from("precos").select("valor_centavos").eq("plano", plano).single();
    if (erroPreco) throw new Error("Preço indisponível");
    const catalogo = await abacate<{ id: string; price: number; cycle: string; currency: string; status: string; devMode: boolean }>(
      `products/get?id=${encodeURIComponent(produto)}`,
    );
    if (catalogo.id !== produto || catalogo.price !== preco.valor_centavos
        || catalogo.cycle !== ciclos[plano] || catalogo.currency !== "BRL" || catalogo.status !== "ACTIVE"
        || catalogo.devMode !== (process.env.ABACATEPAY_AMBIENTE !== "producao")) {
      throw new ErroAbacate(503);
    }
    const { data, error } = await banco.rpc("reservar_checkout_abacate", {
      p_paciente: usuario.id, p_plano: plano, p_produto: produto,
    });
    if (error) {
      if (error.message === "premium já ativo") return respostaCobranca({ mensagem: "Seu Premium já está ativo." }, 409);
      throw new Error("Reserva indisponível");
    }
    const reserva = data as Reserva;
    if (reserva.plano !== plano) {
      return respostaCobranca({ mensagem: `Você já iniciou o plano ${reserva.plano}. Selecione esse plano para continuar.` }, 409);
    }
    if (reserva.assinatura_externa) {
      return respostaCobranca({ mensagem: "Já existe uma assinatura para esta conta." }, 409);
    }

    let checkout: CheckoutAbacate | undefined;
    if (reserva.novo) {
      try {
        checkout = await abacate<CheckoutAbacate>("subscriptions/create", {
          externalId: reserva.id, items: [{ id: produto, quantity: 1 }],
          methods: process.env.ABACATEPAY_PIX_AUTOMATICO === "true" ? ["CARD", "PIX"] : ["CARD"],
          completionUrl: retorno, returnUrl: retorno,
        });
      } catch (erro) {
        // Resposta explicitamente rejeitada. Após timeout, conserve a referência
        // e procure o checkout existente antes de autorizar qualquer nova cobrança.
        if (erro instanceof ErroAbacate && [401, 403, 422].includes(erro.status)) {
          await banco.from("abacate_checkouts").update({ encerrado_em: new Date().toISOString() })
            .eq("id", reserva.id).is("checkout_externo", null);
        }
        throw erro;
      }
    } else {
      const encontrados = await abacate<CheckoutAbacate[]>(`subscriptions/checkouts/list?externalId=${reserva.id}&limit=2`);
      if (encontrados.length === 1) checkout = encontrados[0];
    }
    if (!checkout) return respostaCobranca({ mensagem: "Aguardando o checkout. Tente novamente em instantes." }, 409);
    if (checkout.externalId !== reserva.id || checkout.amount !== reserva.valor_centavos
        || checkout.devMode !== (process.env.ABACATEPAY_AMBIENTE !== "producao")
        || checkout.items.length !== 1 || checkout.items[0].id !== reserva.produto || checkout.items[0].quantity !== 1) {
      throw new ErroAbacate(502);
    }
    if (["EXPIRED", "CANCELLED", "REFUNDED"].includes(checkout.status)) {
      await banco.from("abacate_checkouts").update({ checkout_externo: checkout.id, encerrado_em: new Date().toISOString() })
        .eq("id", reserva.id).is("assinatura_externa", null);
      return respostaCobranca({ mensagem: "Checkout encerrado. Selecione o plano novamente." }, 409);
    }
    const url = urlCheckout(checkout.url);
    if (checkout.status !== "PENDING" || !url) {
      return respostaCobranca({ mensagem: "Aguardando confirmação. Atualize seu acesso pelo app." }, 409);
    }
    const { error: erroVinculo } = await banco.from("abacate_checkouts").update({ checkout_externo: checkout.id }).eq("id", reserva.id);
    if (erroVinculo) throw new Error("Checkout sem vínculo");
    return respostaCobranca({ url });
  } catch {
    return respostaCobranca({ mensagem: "Não foi possível abrir o checkout. Tente novamente." }, 503);
  }
}

export async function DELETE(pedido: Request) {
  try {
    const usuario = await usuarioDaCobranca(pedido);
    if (!usuario) return respostaCobranca({}, 401);
    const banco = bancoCobranca();
    const { data: reserva, error } = await banco.from("abacate_checkouts")
      .select("id,assinatura_externa,checkout_externo,produto,valor_centavos").eq("paciente_id", usuario.id).is("encerrado_em", null).maybeSingle();
    if (error) throw new Error("Assinatura indisponível");
    if (!reserva?.assinatura_externa) return respostaCobranca({ mensagem: "Nenhuma renovação ativa para cancelar." }, 409);
    const externa = reserva.assinatura_externa;
    const atual = await abacate<AssinaturaAbacate>(`subscriptions/get?id=${encodeURIComponent(externa)}`);
    const cancelada = atual.status === "CANCELLED" ? atual : await abacate<AssinaturaAbacate>("subscriptions/cancel", { id: externa });
    const ocorreu = cancelada.canceledAt ?? cancelada.updatedAt;
    if (cancelada.id !== externa || cancelada.status !== "CANCELLED"
        || cancelada.checkoutId !== reserva.checkout_externo || !dataIso(ocorreu)
        || cancelada.devMode !== (process.env.ABACATEPAY_AMBIENTE !== "producao")) {
      throw new ErroAbacate(502);
    }
    const { error: erroRegistro } = await banco.rpc("evento_abacate", {
      p_evento: `cancelamento:${externa}:${ocorreu}`, p_referencia: reserva.id,
      p_checkout: reserva.checkout_externo, p_assinatura: externa,
      p_tipo: "cancelado", p_produto: reserva.produto,
      p_valor: reserva.valor_centavos, p_ocorreu: ocorreu,
    });
    if (erroRegistro) throw new Error("Cancelamento pendente de confirmação");
    return respostaCobranca({ mensagem: "Renovação cancelada. Você mantém o acesso até o fim do período pago." });
  } catch {
    return respostaCobranca({ mensagem: "Não foi possível cancelar agora. Tente novamente." }, 503);
  }
}
