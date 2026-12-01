import { type SupabaseClient } from "@supabase/supabase-js";
import { data, hojeBrasil, numero, sintomas } from "./pacientes";

export type TipoRelatorio = "diario" | "mensal";
export type Habitos = {
  proteina: { media_g: number | null; dias_com_meta: number; dias_na_meta: number; dias_registrados: number;
    dias: { dia: string; total_g: number; meta_g: number | null }[] };
  treinos: { feitos: number; parciais: number; nao_feitos: number; dias: { dia: string; resultado: string }[] };
};

type Diario = {
  paciente: string;
  dia: string;
  aplicacao: boolean;
  agua_ml: number;
  peso: number | null;
  sintomas: Record<string, number | string | string[] | null> | null;
  habitos: Habitos | null;
};
type Mensal = {
  paciente: string;
  mes: string;
  inicio: string;
  fim: string;
  aplicacoes: { previstas: number; registradas: number; adesao_pct: number | null };
  peso: { inicio: number | null; fim: number | null; variacao: number | null };
  agua: { media_ml: number | null; dias_na_meta: number; dias_no_mes: number };
  sintomas_por_semana: (Record<string, number | string | null> & { semana_inicio: string })[];
  observacoes: string[];
  habitos: Habitos | null;
};
export type Relatorio = Diario | Mensal;

export const resultadosTreino: Record<string, string> = {
  feito: "Feito", parcial: "Parcial", nao_feito: "Não feito",
};

export function periodoRelatorio(tipo: TipoRelatorio, recebido?: string) {
  const hoje = hojeBrasil();
  const mensal = tipo === "mensal";
  const padrao = mensal ? hoje.slice(0, 7) : hoje;
  const valor = recebido ?? padrao;
  const completo = mensal ? `${valor}-01` : valor;
  if (!/^\d{4}-\d{2}-\d{2}$/.test(completo) || completo < "1900-01-01" || completo > hoje) return null;
  const convertido = new Date(`${completo}T12:00:00Z`);
  if (!Number.isFinite(+convertido) || convertido.toISOString().slice(0, 10) !== completo) return null;
  return { valor, completo, maximo: padrao };
}

export function carregarRelatorio(cliente: SupabaseClient, id: string, tipo: TipoRelatorio, dia: string) {
  return tipo === "diario"
    ? cliente.rpc("relatorio_diario", { p_paciente: id, p_dia: dia })
    : cliente.rpc("relatorio_mensal", { p_paciente: id, p_mes: dia });
}

const medida = (valor: number | null, unidade: string) => valor === null ? "—" : `${numero.format(valor)} ${unidade}`;

function diasNaMeta(alcancou: number, comMeta: number) {
  return comMeta > 0 ? `${alcancou} de ${comMeta} (${Math.round(100 * alcancou / comMeta)}%)` : "—";
}

function intensidades(registro: Record<string, unknown> | null) {
  return Object.entries(sintomas)
    .filter(([codigo]) => typeof registro?.[codigo] === "number")
    .map(([codigo, nome]) => `${nome} ${registro?.[codigo]}/3`).join(" · ");
}

export function organizarRelatorio(relatorio: Relatorio) {
  const diario = "dia" in relatorio;
  const titulo = diario ? "Relatório diário" : "Relatório mensal";
  const periodo = diario ? data(relatorio.dia) : `${data(relatorio.inicio)} a ${data(relatorio.fim)}`;
  const secoes = diario ? [
    { titulo: "Registros do dia", linhas: [
      relatorio.aplicacao ? "Aplicação registrada" : "Nenhuma aplicação registrada",
      `Peso: ${medida(relatorio.peso, "kg")}`,
      `Água: ${medida(relatorio.agua_ml, "ml")}`,
    ] },
    { titulo: "Sintomas", linhas: [
      intensidades(relatorio.sintomas) || "Nenhuma intensidade registrada.",
      ...(Array.isArray(relatorio.sintomas?.alarmes) && relatorio.sintomas.alarmes.length
        ? ["Foram registrados sinais de alarme neste dia."] : []),
    ] },
    { titulo: "Observações do paciente", linhas: typeof relatorio.sintomas?.nota === "string" ? [relatorio.sintomas.nota] : [] },
  ] : [
    { titulo: "Aplicações", linhas: [
      `Previstas: ${relatorio.aplicacoes.previstas}`,
      `Registradas: ${relatorio.aplicacoes.registradas}`,
      `Adesão: ${relatorio.aplicacoes.adesao_pct === null ? "—" : `${relatorio.aplicacoes.adesao_pct}%`}`,
    ] },
    { titulo: "Peso", linhas: [
      `Primeiro registro: ${medida(relatorio.peso.inicio, "kg")}`,
      `Último registro: ${medida(relatorio.peso.fim, "kg")}`,
      `Variação no período: ${medida(relatorio.peso.variacao, "kg")}`,
    ] },
    { titulo: "Água", linhas: [
      `Média nos dias registrados: ${medida(relatorio.agua.media_ml, "ml")}`,
      `Dias na meta: ${diasNaMeta(relatorio.agua.dias_na_meta, relatorio.agua.dias_no_mes)}`,
    ] },
    { titulo: "Sintomas por semana", linhas: relatorio.sintomas_por_semana
      .map((semana) => `${data(semana.semana_inicio)} · ${intensidades(semana) || "Sem intensidade registrada"}`) },
    { titulo: "Observações do paciente", linhas: relatorio.observacoes },
  ];

  const habitos = relatorio.habitos;
  if (habitos) {
    secoes.push({
      titulo: "Proteína",
      linhas: [
        `${diario ? "Total registrado" : "Média nos dias registrados"}: ${medida(habitos.proteina.media_g, "g")}`,
        `Dias na meta: ${diasNaMeta(habitos.proteina.dias_na_meta, habitos.proteina.dias_com_meta)}`,
      ],
    }, {
      titulo: "Treinos",
      linhas: diario
        ? habitos.treinos.dias.map(({ resultado }) => resultadosTreino[resultado] ?? resultado)
        : [`Feitos: ${habitos.treinos.feitos}`, `Parciais: ${habitos.treinos.parciais}`, `Não feitos: ${habitos.treinos.nao_feitos}`],
    });
  }
  return { titulo, periodo, paciente: relatorio.paciente, secoes };
}
