// Núcleo da análise da foto do prato: sem rede, sem Deno.env, só regras.
// A IA identifica os itens e estima gramas; a proteína dos itens conhecidos
// é calculada no banco pela TACO (`proteina_dos_itens`).

export type Alimento = { codigo: string; nome: string };

export type Entrada = { imagem: string; tipo: "image/jpeg" | "image/png" };

export type ItemIA = {
  codigo: string | null;
  nome: string;
  gramas: number;
  proteina_g_ia: number;
  carboidrato_g: number;
  gordura_g: number;
  kcal: number;
};

export type RespostaIA = { eComida: boolean; itens: ItemIA[] };

/** Base64 de até ~2 MB de imagem. */
const TAMANHO_MAXIMO_BASE64 = 2_800_000;
const MAXIMO_ITENS = 20;

export function lerEntrada(corpo: unknown): Entrada {
  const c = corpo as Record<string, unknown> | null;
  const imagem = c?.imagem;
  const tipo = c?.tipo;
  if (
    typeof imagem !== "string" || imagem.length === 0 ||
    imagem.length > TAMANHO_MAXIMO_BASE64 ||
    !/^[A-Za-z0-9+/]+={0,2}$/.test(imagem) ||
    (tipo !== "image/jpeg" && tipo !== "image/png")
  ) {
    throw new Error("foto inválida");
  }
  return { imagem, tipo };
}

const numero = { type: "NUMBER" } as const;

/** Esquema da resposta no formato do Gemini (`responseSchema`). */
export const ESQUEMA = {
  type: "OBJECT",
  properties: {
    e_comida: { type: "BOOLEAN" },
    itens: {
      type: "ARRAY",
      items: {
        type: "OBJECT",
        properties: {
          codigo: { type: "STRING", nullable: true },
          nome: { type: "STRING" },
          gramas: numero,
          proteina_g: numero,
          carboidrato_g: numero,
          gordura_g: numero,
          kcal: numero,
        },
        required: ["codigo", "nome", "gramas", "proteina_g", "carboidrato_g", "gordura_g", "kcal"],
      },
    },
  },
  required: ["e_comida", "itens"],
};

export function instrucao(alimentos: Alimento[]): string {
  const lista = alimentos.map((a) => `- ${a.codigo}: ${a.nome}`).join("\n");
  return [
    "Você analisa a foto de uma refeição de uma pessoa no Brasil.",
    "Liste cada alimento visível no prato com o nome em português e os gramas aproximados como servidos.",
    "Quando um item for um destes alimentos, preencha `codigo` com o código da lista; senão, use null:",
    lista,
    "Estime também proteína, carboidrato e gordura em gramas e as calorias (kcal) de cada item.",
    "Se a foto não mostrar comida, responda e_comida = false e itens vazio.",
    "Responda só com os dados pedidos, sem conselhos.",
  ].join("\n");
}

export function montarPedido(entrada: Entrada, alimentos: Alimento[]) {
  return {
    contents: [{
      role: "user",
      parts: [
        { inlineData: { mimeType: entrada.tipo, data: entrada.imagem } },
        { text: instrucao(alimentos) },
      ],
    }],
    generationConfig: {
      temperature: 0.2,
      responseMimeType: "application/json",
      responseSchema: ESQUEMA,
    },
  };
}

function valor(v: unknown, maximo: number): number | null {
  return typeof v === "number" && Number.isFinite(v) && v >= 0 && v <= maximo ? v : null;
}

export function lerRespostaDoModelo(resposta: unknown, alimentos: Alimento[]): RespostaIA {
  let dados: Record<string, unknown>;
  try {
    // deno-lint-ignore no-explicit-any
    const texto = (resposta as any).candidates[0].content.parts[0].text;
    dados = JSON.parse(texto);
    if (typeof dados !== "object" || dados === null || !Array.isArray(dados.itens)) {
      throw new Error();
    }
  } catch {
    throw new Error("resposta do modelo fora do formato");
  }
  if (dados.e_comida !== true) return { eComida: false, itens: [] };

  const codigos = new Set(alimentos.map((a) => a.codigo));
  const itens: ItemIA[] = [];
  for (const bruto of dados.itens as Record<string, unknown>[]) {
    const nome = typeof bruto?.nome === "string" ? bruto.nome.trim().slice(0, 80) : "";
    const gramas = valor(bruto?.gramas, 2000);
    const proteina = valor(bruto?.proteina_g, 300);
    if (!nome || gramas === null || proteina === null) continue;
    itens.push({
      codigo: typeof bruto.codigo === "string" && codigos.has(bruto.codigo) ? bruto.codigo : null,
      nome,
      gramas: Math.round(gramas),
      proteina_g_ia: proteina,
      carboidrato_g: valor(bruto.carboidrato_g, 500) ?? 0,
      gordura_g: valor(bruto.gordura_g, 500) ?? 0,
      kcal: valor(bruto.kcal, 5000) ?? 0,
    });
    if (itens.length === MAXIMO_ITENS) break;
  }
  return { eComida: true, itens };
}

const umaCasa = (n: number) => Math.round(n * 10) / 10;

export function somar(itens: ItemIA[]) {
  return {
    carboidrato_g: umaCasa(itens.reduce((s, i) => s + i.carboidrato_g, 0)),
    gordura_g: umaCasa(itens.reduce((s, i) => s + i.gordura_g, 0)),
    kcal: Math.round(itens.reduce((s, i) => s + i.kcal, 0)),
  };
}
