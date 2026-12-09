// Serviço HTTP da análise da foto do prato. A foto passa pela memória e é
// descartada: nunca é gravada nem registrada em log.

import type { Reconhecedor } from "./google.ts";
import { type Alimento, lerEntrada, lerRespostaDoModelo, montarPedido, somar } from "./nucleo.ts";

type Fetch = (url: string | URL, init?: RequestInit) => Promise<Response>;

/** O que o serviço usa do Supabase, sempre com o token da própria pessoa. */
export interface Banco {
  rpc(token: string, nome: string, params: Record<string, unknown>): Promise<unknown>;
  alimentos(token: string): Promise<Alimento[]>;
}

/** Erro do PostgREST: status HTTP e mensagem. */
type ErroBanco = { status: number; mensagem: string };

export function bancoPostgrest(config: { url: string; chavePublica: string; fetch?: Fetch }): Banco {
  const chamar = async (token: string, caminho: string, init: RequestInit = {}) => {
    const resposta = await (config.fetch ?? fetch)(`${config.url}/rest/v1/${caminho}`, {
      ...init,
      headers: {
        apikey: config.chavePublica,
        authorization: `Bearer ${token}`,
        "content-type": "application/json",
      },
    });
    const dados = await resposta.json().catch(() => null);
    if (!resposta.ok) {
      throw { status: resposta.status, mensagem: String(dados?.message ?? "") } satisfies ErroBanco;
    }
    return dados;
  };
  return {
    rpc: (token, nome, params) =>
      chamar(token, `rpc/${nome}`, { method: "POST", body: JSON.stringify(params) }),
    alimentos: (token) => chamar(token, "alimentos?select=codigo,nome&order=codigo"),
  };
}

const responder = (status: number, corpo: unknown) =>
  new Response(JSON.stringify(corpo), {
    status,
    headers: { "content-type": "application/json", "cache-control": "no-store" },
  });

type Reserva = {
  permitido: boolean;
  premium: boolean;
  restantes: number | null;
  id?: string;
  motivo?: string;
};
type ItemCalculado = { proteina_g: number };

export function criarServico(deps: { banco: Banco; reconhecer: Reconhecedor }) {
  return async (pedido: Request): Promise<Response> => {
    if (pedido.method !== "POST") return responder(405, { erro: "metodo" });
    const token = pedido.headers.get("authorization")?.match(/^Bearer (.+)$/)?.[1];
    if (!token) return responder(401, { erro: "sem_login" });

    let entrada;
    try {
      entrada = lerEntrada(await pedido.json());
    } catch {
      return responder(400, { erro: "foto_invalida" });
    }

    let reserva: Reserva;
    try {
      reserva = await deps.banco.rpc(token, "reservar_analise_prato", {}) as Reserva;
    } catch (e) {
      const erro = e as ErroBanco;
      if (erro?.status === 401) return responder(401, { erro: "sem_login" });
      if (erro?.mensagem?.includes("cadastro")) return responder(403, { erro: "cadastro" });
      if (erro?.mensagem?.includes("aceite")) return responder(403, { erro: "consentimento" });
      console.error("analisar-prato: falha ao reservar");
      return responder(500, { erro: "interno" });
    }
    if (!reserva.permitido) {
      const erro = reserva.motivo === "limite_diario" ? "limite_diario" : "limite";
      return responder(429, { erro, restantes: 0 });
    }

    let resposta;
    try {
      const alimentos = await deps.banco.alimentos(token);
      resposta = lerRespostaDoModelo(
        await deps.reconhecer(montarPedido(entrada, alimentos)),
        alimentos,
      );
    } catch {
      console.error("analisar-prato: falha no modelo");
      // a análise não aconteceu: devolve a reserva para não contar no limite
      if (reserva.id) {
        await deps.banco.rpc(token, "devolver_analise_prato", { p_id: reserva.id }).catch(() => {
          console.error("analisar-prato: falha ao devolver a reserva");
        });
      }
      return responder(502, { erro: "modelo" });
    }

    const comum = { premium: reserva.premium, restantes: reserva.restantes };
    if (!resposta.eComida || resposta.itens.length === 0) {
      return responder(200, {
        e_comida: resposta.eComida,
        itens: [],
        proteina_g: 0,
        carboidrato_g: 0,
        gordura_g: 0,
        kcal: 0,
        ...comum,
      });
    }

    let itens: ItemCalculado[];
    try {
      itens = await deps.banco.rpc(token, "proteina_dos_itens", {
        p_itens: resposta.itens.map(({ codigo, nome, gramas, proteina_g_ia }) => ({
          codigo,
          nome,
          gramas,
          proteina_g_ia,
        })),
      }) as ItemCalculado[];
    } catch {
      console.error("analisar-prato: falha ao calcular proteína");
      return responder(500, { erro: "interno" });
    }
    const proteina = Math.round(itens.reduce((s, i) => s + i.proteina_g, 0) * 10) / 10;
    return responder(200, {
      e_comida: true,
      itens,
      proteina_g: proteina,
      ...somar(resposta.itens),
      ...comum,
    });
  };
}
