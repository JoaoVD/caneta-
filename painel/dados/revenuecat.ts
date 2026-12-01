import { bancoCobranca } from "./cobranca";

type Plano = "mensal" | "trimestral" | "anual";
type Origem = "app_store" | "google_play";

type Receita = {
  request_date?: string;
  subscriber?: {
    entitlements?: Record<string, { product_identifier?: string; expires_date?: string; grace_period_expires_date?: string }>;
    subscriptions?: Record<string, { is_sandbox?: boolean; store?: string; product_plan_identifier?: string }>;
  };
};

export function direitoLoja(dados: Receita, produtos: string[], sandbox: boolean) {
  const direito = dados.subscriber?.entitlements?.premium;
  const produto = direito?.product_identifier;
  const assinatura = produto && dados.subscriber?.subscriptions?.[produto];
  if (!produto || !assinatura || assinatura.is_sandbox !== sandbox) return null;
  const origem: Origem | null = assinatura.store === "app_store" || assinatura.store === "play_store"
    ? assinatura.store === "app_store" ? "app_store" : "google_play"
    : null;
  const codigoPlano = assinatura.product_plan_identifier ? `${produto}:${assinatura.product_plan_identifier}` : produto;
  const posicao = produtos.findIndex((lista) => lista.split(",").some((id) => {
    const codigo = id.trim();
    return codigo && (codigo === codigoPlano || (codigo === produto && assinatura.product_plan_identifier == null));
  }));
  const plano: Plano | undefined = (["mensal", "trimestral", "anual"] as const)[posicao];
  const vence = Date.parse(direito.expires_date ?? "");
  const tolerancia = Date.parse(direito.grace_period_expires_date ?? "");
  if (!plano || !origem || !Number.isFinite(vence)) return null;
  return { plano, origem, validade: new Date(Math.max(vence, Number.isFinite(tolerancia) ? tolerancia : 0)).toISOString() };
}

export async function sincronizarLoja(usuario: string) {
  const chave = process.env.REVENUECAT_API_KEY;
  const ambiente = process.env.REVENUECAT_AMBIENTE;
  const produtos = [process.env.REVENUECAT_PRODUTO_MENSAL, process.env.REVENUECAT_PRODUTO_TRIMESTRAL, process.env.REVENUECAT_PRODUTO_ANUAL];
  if (!chave || (ambiente !== "sandbox" && ambiente !== "producao") ||
      produtos.some((lista) => !lista?.trim())) throw new Error("Compras nas lojas indisponíveis");
  const resposta = await fetch(`https://api.revenuecat.com/v1/subscribers/${encodeURIComponent(usuario)}`, {
    headers: { Authorization: `Bearer ${chave}` },
    cache: "no-store",
    signal: AbortSignal.timeout(8_000),
  });
  if (!resposta.ok) throw new Error("Consulta de assinatura indisponível");
  const dados = await resposta.json() as Receita;
  const consultado = Date.parse(dados.request_date ?? "");
  if (!dados.subscriber || !Number.isFinite(consultado)) throw new Error("Resposta de assinatura inválida");
  const direito = direitoLoja(dados, produtos.map((produto) => produto ?? ""), ambiente === "sandbox");
  const { error } = await bancoCobranca().rpc("atualizar_direito_loja", {
    p_paciente: usuario,
    p_origem: direito?.origem ?? null,
    p_plano: direito?.plano ?? null,
    p_validade: direito?.validade ?? null,
    p_consultado_em: new Date(consultado).toISOString(),
  });
  if (error) throw new Error("Não foi possível atualizar a assinatura");
}
