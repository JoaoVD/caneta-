import { assertEquals, assertThrows } from "./testes.ts";
import { type Alimento, lerEntrada, lerRespostaDoModelo, montarPedido, somar } from "./nucleo.ts";

const alimentos: Alimento[] = [
  { codigo: "frango", nome: "peito de frango grelhado" },
  { codigo: "arroz", nome: "arroz branco cozido" },
];

Deno.test("entrada: aceita JPEG ou PNG em base64 de até 2 MB", () => {
  const e = lerEntrada({ imagem: "aGVsbG8=", tipo: "image/jpeg" });
  assertEquals(e, { imagem: "aGVsbG8=", tipo: "image/jpeg" });
  assertEquals(lerEntrada({ imagem: "aGVsbG8=", tipo: "image/png" }).tipo, "image/png");
});

Deno.test("entrada: recusa o que não for foto válida", () => {
  for (
    const corpo of [
      null,
      {},
      { imagem: "", tipo: "image/jpeg" },
      { imagem: "aGVsbG8=", tipo: "image/gif" },
      { imagem: "não é base64!", tipo: "image/jpeg" },
      { imagem: "A".repeat(2_800_004), tipo: "image/jpeg" },
    ]
  ) {
    assertThrows(() => lerEntrada(corpo), Error, "foto inválida");
  }
});

Deno.test("pedido ao modelo: foto, lista de alimentos e resposta em JSON com esquema", () => {
  const pedido = montarPedido({ imagem: "aGVsbG8=", tipo: "image/jpeg" }, alimentos);
  const partes = pedido.contents[0].parts;
  assertEquals(partes[0], { inlineData: { mimeType: "image/jpeg", data: "aGVsbG8=" } });
  const texto = (partes[1] as { text: string }).text;
  for (const trecho of ["frango: peito de frango grelhado", "arroz: arroz branco cozido", "gramas"]) {
    if (!texto.includes(trecho)) throw new Error(`instrução sem "${trecho}"`);
  }
  assertEquals(pedido.generationConfig.responseMimeType, "application/json");
  assertEquals(
    pedido.generationConfig.responseSchema.required,
    ["e_comida", "itens"],
  );
});

const respostaGemini = (json: unknown) => ({
  candidates: [{ content: { parts: [{ text: JSON.stringify(json) }] } }],
});

Deno.test("resposta do modelo: itens com código só quando é um alimento conhecido", () => {
  const r = lerRespostaDoModelo(
    respostaGemini({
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
        {
          codigo: "inventado",
          nome: "Farofa",
          gramas: 30,
          proteina_g: 1.5,
          carboidrato_g: 20,
          gordura_g: 3,
          kcal: 120,
        },
      ],
    }),
    alimentos,
  );
  assertEquals(r.eComida, true);
  assertEquals(r.itens.map((i: { codigo: string | null }) => i.codigo), ["frango", null]);
  assertEquals(r.itens[0].proteina_g_ia, 30);
  assertEquals(r.itens[1].nome, "Farofa");
});

Deno.test("resposta do modelo: não é comida", () => {
  const r = lerRespostaDoModelo(respostaGemini({ e_comida: false, itens: [] }), alimentos);
  assertEquals(r, { eComida: false, itens: [] });
});

Deno.test("resposta do modelo: descarta itens absurdos e corta em 20", () => {
  const itens = Array.from({ length: 25 }, (_, i) => ({
    codigo: null,
    nome: `Item ${i}`,
    gramas: 50,
    proteina_g: 1,
    carboidrato_g: 1,
    gordura_g: 1,
    kcal: 10,
  }));
  itens.push({ codigo: null, nome: "", gramas: 50, proteina_g: 1, carboidrato_g: 1, gordura_g: 1, kcal: 10 });
  itens.unshift({
    codigo: null,
    nome: "Gigante",
    gramas: 9000,
    proteina_g: 1,
    carboidrato_g: 1,
    gordura_g: 1,
    kcal: 10,
  });
  const r = lerRespostaDoModelo(respostaGemini({ e_comida: true, itens }), alimentos);
  assertEquals(r.itens.length, 20);
  assertEquals(r.itens[0].nome, "Item 0");
});

Deno.test("resposta do modelo: formato inesperado vira erro do modelo", () => {
  for (
    const ruim of [{}, { candidates: [] }, respostaGemini("texto"), {
      candidates: [{ content: { parts: [{ text: "{" }] } }],
    }]
  ) {
    assertThrows(() => lerRespostaDoModelo(ruim, alimentos), Error, "resposta do modelo");
  }
});

Deno.test("somar: totais de carboidrato, gordura e calorias", () => {
  assertEquals(
    somar([
      {
        codigo: null,
        nome: "a",
        gramas: 1,
        proteina_g_ia: 1,
        carboidrato_g: 10.25,
        gordura_g: 2,
        kcal: 100.4,
      },
      { codigo: null, nome: "b", gramas: 1, proteina_g_ia: 1, carboidrato_g: 5, gordura_g: 1.5, kcal: 50 },
    ]),
    { carboidrato_g: 15.3, gordura_g: 3.5, kcal: 150 },
  );
});
