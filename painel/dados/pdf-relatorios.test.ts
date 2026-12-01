import assert from "node:assert/strict";
import test from "node:test";
import { PDFDocument } from "pdf-lib";
import { gerarPdf } from "./pdf-relatorios";
import { organizarRelatorio, periodoRelatorio, type Relatorio } from "./relatorios";

const registro: Relatorio = {
  dia: "2026-12-01",
  paciente: "Iara Nóbrega",
  aplicacao: true,
  agua_ml: 1750,
  peso: 75.2,
  sintomas: { nausea: 2, nota: "Observação clínica de teste." },
  habitos: null,
};

test("prepara o relatório sem uma seção de hábitos quando não há autorização", () => {
  const resumo = organizarRelatorio(registro);
  assert.equal(resumo.titulo, "Relatório diário");
  assert.equal(resumo.periodo, "01/12/2026");
  assert.ok(resumo.secoes.some((secao) => secao.linhas.includes("Náusea 2/3")));
  assert.ok(!resumo.secoes.some((secao) => secao.titulo === "Treinos"));
});

test("produz PDF íntegro e pagina observações longas", async () => {
  const pdf = await gerarPdf({
    ...registro,
    sintomas: { nota: "Observação de acompanhamento com acentos 📝. ".repeat(330) },
  });
  const documento = await PDFDocument.load(pdf);
  assert.equal(documento.getTitle(), "Caneta+ | Relatório diário");
  assert.ok(documento.getPageCount() > 1);
});

test("período rejeita datas impossíveis e formata o mês para a RPC", () => {
  assert.equal(periodoRelatorio("diario", "2000-02-30"), null);
  assert.equal(periodoRelatorio("mensal", "9999-01"), null);
  assert.equal(periodoRelatorio("mensal", "2000-02")?.completo, "2000-02-01");
});
