import type { Habitos } from "./relatorios";

export type PacienteResumo = {
  id: string;
  nome: string;
  idade: number;
  medicamento: string | null;
  alertas: number;
  variacao_peso_kg: number | null;
  adesao_pct: number | null;
  premium: boolean;
  proximo_retorno: string | null;
};

export type Peso = { medido_em: string; peso_kg: number; cintura_cm: number | null };
export type Aplicacao = { aplicada_em: string; dose_texto: string; local: string };
export type Sintoma = Record<string, string | number | string[] | null> & { dia: string; nota: string | null };
export type Alerta = { id: string; tipo: string; referencia: string; visto_em: string | null };
export type FichaPaciente = {
  nome: string;
  premium: boolean;
  proximo_retorno: string | null;
  adesao_pct: number | null;
  tratamento: { medicamento: string; dose_texto: string; frequencia: string } | null;
  pesos: Peso[];
  aplicacoes: Aplicacao[];
  sintomas: Sintoma[];
  alertas: Alerta[];
  agua: { dia: string; ml: number }[] | null;
  habitos: Habitos | null;
};

export const sintomas = {
  nausea: "Náusea", vomito: "Vômito", intestino_preso: "Intestino preso",
  azia: "Azia", cansaco: "Cansaço", tontura: "Tontura", falta_apetite: "Falta de apetite",
  diarreia: "Diarreia",
};

export const alertas: Record<string, string> = {
  aplicacao_atrasada: "Aplicação atrasada",
  sintoma_persistente: "Sintoma persistente",
  sinal_alarme: "Sinal de alarme informado",
  perda_peso_rapida: "Variação de peso sinalizada",
  sem_registros: "Sem registros recentes",
  tratamento_encerrado: "Tratamento encerrado",
};

export const locais: Record<string, string> = {
  abdome_esq: "Abdome esquerdo", abdome_dir: "Abdome direito",
  coxa_esq: "Coxa esquerda", coxa_dir: "Coxa direita",
  braco_esq: "Braço esquerdo", braco_dir: "Braço direito",
};

export const numero = new Intl.NumberFormat("pt-BR", { maximumFractionDigits: 1 });
export const data = (valor: string | null) => valor
  ? new Intl.DateTimeFormat("pt-BR", { timeZone: "America/Sao_Paulo", dateStyle: "short" })
      .format(new Date(valor.length === 10 ? `${valor}T12:00:00-03:00` : valor))
  : "—";
export const hojeBrasil = () => new Intl.DateTimeFormat("sv-SE", { timeZone: "America/Sao_Paulo" }).format(new Date());
export const uuidValido = (valor: string) => /^[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i.test(valor);
