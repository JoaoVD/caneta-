import { assertEquals } from "./testes.ts";
import { type Banco, criarServico } from "./servico.ts";

const FOTO = { imagem: "aGVsbG8=", tipo: "image/jpeg" };

const respostaGemini = (json: unknown) => ({
  candidates: [{ content: { parts: [{ text: JSON.stringify(json) }] } }],
});

class BancoFalso implements Banco {
  chamadas: string[] = [];
  reserva: unknown = { permitido: true, premium: false, restantes: 2, id: "r-1" };
  devolvidas: unknown[] = [];
  erroReserva: { status: number; mensagem: string } | null = null;

  rpc(token: string, nome: string, params: Record<string, unknown>) {
    this.chamadas.push(`${token}:${nome}`);
    if (nome === "reservar_analise_prato") {
      if (this.erroReserva) return Promise.reject(this.erroReserva);
      return Promise.resolve(this.reserva);
    }
    if (nome === "devolver_analise_prato") {
      this.devolvidas.push(params.p_id);
      return Promise.resolve(null);
    }
    if (nome === "proteina_dos_itens") {
      const itens = params.p_itens as {
        codigo: string | null;
        nome: string;
        gramas: number;
        proteina_g_ia: number;
      }[];
      return Promise.resolve(itens.map((i) => ({
        codigo: i.codigo,
        nome: i.nome,
        gramas: i.gramas,
        proteina_g: i.codigo === "frango" ? 38.4 : i.proteina_g_ia,
        proteina_100g: i.codigo === "frango" ? 32 : 5,
        fonte: i.codigo === "frango" ? "taco" : "ia",
      })));
    }
    return Promise.reject(new Error(`rpc inesperada ${nome}`));
  }

  alimentos(token: string) {
    this.chamadas.push(`${token}:alimentos`);
    return Promise.resolve([{ codigo: "frango", nome: "peito de frango grelhado" }]);
  }
}

function pedir(corpo: unknown, cabecalhos: Record<string, string> = { authorization: "Bearer jwt-1" }) {
  return new Request("http://funcao/analisar-prato", {
    method: "POST",
    headers: { "content-type": "application/json", ...cabecalhos },
    body: JSON.stringify(corpo),
  });
}

function montar(resposta: unknown = respostaGemini({
  e_comida: true,
  itens: [
    {
      codigo: "frango",
      nome: "Frango grelhado",
      gramas: 120,
      proteina_g: 30,
      carboidrato_g: 0,
      gordura_g: 4,
      kcal: 170,
    },
    { codigo: null, nome: "Farofa", gramas: 30, proteina_g: 1.5, carboidrato_g: 20, gordura_g: 3, kcal: 120 },
  ],
})) {
  const banco = new BancoFalso();
  const pedidosAoModelo: unknown[] = [];
  let falhaModelo = false;
  const servico = criarServico({
    banco,
    reconhecer: (p) => {
      pedidosAoModelo.push(p);
      return falhaModelo ? Promise.reject(new Error("modelo indisponível")) : Promise.resolve(resposta);
    },
  });
  return { banco, servico, pedidosAoModelo, falhar: () => (falhaModelo = true) };
}

Deno.test("analisa: reserva, pede ao modelo e calcula a proteína pela TACO", async () => {
  const { banco, servico, pedidosAoModelo } = montar();
  const r = await servico(pedir(FOTO));
  assertEquals(r.status, 200);
  const corpo = await r.json();
  assertEquals(banco.chamadas, [
    "jwt-1:reservar_analise_prato",
    "jwt-1:alimentos",
    "jwt-1:proteina_dos_itens",
  ]);
  assertEquals(pedidosAoModelo.length, 1);
  assertEquals(corpo.e_comida, true);
  assertEquals(corpo.itens.map((i: { fonte: string }) => i.fonte), ["taco", "ia"]);
  assertEquals(corpo.proteina_g, 39.9);
  assertEquals([corpo.carboidrato_g, corpo.gordura_g, corpo.kcal], [20, 7, 290]);
  assertEquals([corpo.premium, corpo.restantes], [false, 2]);
  assertEquals(r.headers.get("cache-control"), "no-store");
});

Deno.test("não é comida: responde sem itens", async () => {
  const { servico } = montar(respostaGemini({ e_comida: false, itens: [] }));
  const r = await servico(pedir(FOTO));
  assertEquals(r.status, 200);
  const corpo = await r.json();
  assertEquals([corpo.e_comida, corpo.itens, corpo.proteina_g], [false, [], 0]);
});

Deno.test("sem login: 401 e nada é chamado", async () => {
  const { banco, servico, pedidosAoModelo } = montar();
  const r = await servico(pedir(FOTO, {}));
  assertEquals([r.status, (await r.json()).erro], [401, "sem_login"]);
  assertEquals([banco.chamadas.length, pedidosAoModelo.length], [0, 0]);
});

Deno.test("foto inválida: 400 antes de gastar uma análise", async () => {
  const { banco, servico } = montar();
  const r = await servico(pedir({ imagem: "x!", tipo: "image/gif" }));
  assertEquals([r.status, (await r.json()).erro], [400, "foto_invalida"]);
  assertEquals(banco.chamadas, []);
});

Deno.test("limite do gratuito: 429 e o modelo não é chamado", async () => {
  const { banco, servico, pedidosAoModelo } = montar();
  banco.reserva = { permitido: false, premium: false, restantes: 0 };
  const r = await servico(pedir(FOTO));
  assertEquals([r.status, (await r.json()).erro], [429, "limite"]);
  assertEquals(pedidosAoModelo.length, 0);
});

Deno.test("teto diário do Premium: 429 com motivo próprio", async () => {
  const { banco, servico, pedidosAoModelo } = montar();
  banco.reserva = { permitido: false, premium: true, restantes: 0, motivo: "limite_diario" };
  const r = await servico(pedir(FOTO));
  assertEquals([r.status, (await r.json()).erro], [429, "limite_diario"]);
  assertEquals(pedidosAoModelo.length, 0);
});

Deno.test("cadastro incompleto, sem consentimento e sessão vencida", async () => {
  const a = montar();
  a.banco.erroReserva = { status: 400, mensagem: "conclua seu cadastro para analisar fotos" };
  const r1 = await a.servico(pedir(FOTO));
  assertEquals([r1.status, (await r1.json()).erro], [403, "cadastro"]);

  const c = montar();
  c.banco.erroReserva = { status: 400, mensagem: "aceite o envio da foto para analisar" };
  const r3 = await c.servico(pedir(FOTO));
  assertEquals([r3.status, (await r3.json()).erro], [403, "consentimento"]);

  const b = montar();
  b.banco.erroReserva = { status: 401, mensagem: "JWT expired" };
  const r2 = await b.servico(pedir(FOTO));
  assertEquals([r2.status, (await r2.json()).erro], [401, "sem_login"]);
});

Deno.test("modelo fora do ar ou resposta estranha: 502 sem detalhes", async () => {
  const a = montar();
  a.falhar();
  const r1 = await a.servico(pedir(FOTO));
  assertEquals([r1.status, await r1.json()], [502, { erro: "modelo" }]);
  // a análise não aconteceu: a reserva volta
  assertEquals(a.banco.devolvidas, ["r-1"]);

  const b = montar({ candidates: [] });
  const r2 = await b.servico(pedir(FOTO));
  assertEquals([r2.status, await r2.json()], [502, { erro: "modelo" }]);
});

Deno.test("só POST", async () => {
  const { servico } = montar();
  const r = await servico(new Request("http://funcao/analisar-prato", { method: "GET" }));
  assertEquals(r.status, 405);
});

Deno.test("PostgREST: token da pessoa, chave pública e erro com status", async () => {
  const { bancoPostgrest } = await import("./servico.ts");
  const chamadas: { url: string; init?: RequestInit }[] = [];
  const banco = bancoPostgrest({
    url: "https://projeto.supabase.co",
    chavePublica: "anon",
    fetch: (url, init) => {
      chamadas.push({ url: String(url), init });
      return Promise.resolve(
        String(url).includes("rpc/")
          ? Response.json({ message: "conclua seu cadastro para analisar fotos" }, { status: 400 })
          : Response.json([{ codigo: "frango", nome: "peito de frango grelhado" }]),
      );
    },
  });
  assertEquals(await banco.alimentos("jwt-1"), [{ codigo: "frango", nome: "peito de frango grelhado" }]);
  const cab = new Headers(chamadas[0].init?.headers);
  assertEquals([cab.get("apikey"), cab.get("authorization")], ["anon", "Bearer jwt-1"]);
  assertEquals(
    chamadas[0].url,
    "https://projeto.supabase.co/rest/v1/alimentos?select=codigo,nome&order=codigo",
  );
  let erro: unknown;
  try {
    await banco.rpc("jwt-1", "reservar_analise_prato", {});
  } catch (e) {
    erro = e;
  }
  assertEquals(erro, { status: 400, mensagem: "conclua seu cadastro para analisar fotos" });
  assertEquals(chamadas[1].url, "https://projeto.supabase.co/rest/v1/rpc/reservar_analise_prato");
});
