import { respostaCobranca, usuarioDaCobranca } from "../../../../dados/cobranca";
import { sincronizarLoja } from "../../../../dados/revenuecat";

export async function POST(pedido: Request) {
  try {
    const usuario = await usuarioDaCobranca(pedido);
    if (!usuario) return respostaCobranca({ mensagem: "Entre para continuar." }, 401);
    await sincronizarLoja(usuario.id);
    return respostaCobranca({ atualizado: true });
  } catch {
    return respostaCobranca({ mensagem: "Não foi possível verificar a compra. Tente de novo." }, 503);
  }
}
