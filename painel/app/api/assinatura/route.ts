import { objeto } from "../../../dados/abacatepay";
import { abrirCheckout, cancelarRenovacao } from "../../../dados/checkout-abacatepay";
import { respostaCobranca, usuarioDaCobranca } from "../../../dados/cobranca";

export async function POST(pedido: Request) {
  try {
    const usuario = await usuarioDaCobranca(pedido);
    if (!usuario) return respostaCobranca({}, 401);
    const parametros = objeto(await pedido.json().catch(() => null));
    return abrirCheckout(usuario.id, parametros.plano);
  } catch {
    return respostaCobranca({ mensagem: "Não foi possível abrir o checkout. Tente novamente." }, 503);
  }
}

export async function DELETE(pedido: Request) {
  try {
    const usuario = await usuarioDaCobranca(pedido);
    if (!usuario) return respostaCobranca({}, 401);
    return cancelarRenovacao(usuario.id);
  } catch {
    return respostaCobranca({ mensagem: "Não foi possível cancelar agora. Tente novamente." }, 503);
  }
}
