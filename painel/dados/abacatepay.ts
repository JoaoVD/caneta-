import { createHmac, timingSafeEqual } from "node:crypto";

export const ciclos = { mensal: "MONTHLY", trimestral: "QUARTERLY", anual: "ANNUALLY" } as const;
export type Plano = keyof typeof ciclos;

export function planoValido(valor: unknown): valor is Plano {
  return typeof valor === "string" && Object.hasOwn(ciclos, valor);
}

export class ErroAbacate extends Error {
  constructor(readonly status: number) {
    super("Resposta inválida da AbacatePay");
  }
}

export async function abacate<T>(caminho: string, corpo?: object): Promise<T> {
  const chave = process.env.ABACATEPAY_API_KEY;
  if (!chave) throw new ErroAbacate(503);
  const resposta = await fetch(`https://api.abacatepay.com/v2/${caminho}`, {
    method: corpo ? "POST" : "GET",
    headers: { Authorization: `Bearer ${chave}`, "Content-Type": "application/json" },
    body: corpo ? JSON.stringify(corpo) : undefined,
    cache: "no-store",
    redirect: "error",
    signal: AbortSignal.timeout(10_000),
  });
  if (!resposta.ok) throw new ErroAbacate(resposta.status);
  const envelope = await resposta.json();
  if (envelope.success !== true || envelope.data == null) throw new ErroAbacate(502);
  return envelope.data as T;
}

export function urlCheckout(valor: string): string | null {
  try {
    const url = new URL(valor);
    return url.origin === "https://app.abacatepay.com"
      && !url.username && !url.password && url.pathname.startsWith("/pay/") ? url.href : null;
  } catch {
    return null;
  }
}

function iguais(a: string, b: string) {
  const primeira = Buffer.from(a);
  const segunda = Buffer.from(b);
  return primeira.length === segunda.length && timingSafeEqual(primeira, segunda);
}

export function confirmarWebhook(corpo: Buffer, assinatura: string, enviado: string, segredo: string, chavePublica: string) {
  if (segredo.length < 32 || !chavePublica || !iguais(enviado, segredo)) return false;
  const esperado = createHmac("sha256", chavePublica).update(corpo).digest("base64");
  return iguais(assinatura, esperado);
}

export const objeto = (valor: unknown): Record<string, unknown> =>
  valor && typeof valor === "object" && !Array.isArray(valor) ? valor as Record<string, unknown> : {};
export const dataIso = (valor: unknown): valor is string =>
  typeof valor === "string" && /^\d{4}-\d{2}-\d{2}T/.test(valor) && Number.isFinite(Date.parse(valor));

export type CheckoutAbacate = {
  id: string;
  externalId: string;
  url: string;
  amount: number;
  status: string;
  devMode: boolean;
  items: { id: string; quantity: number }[];
};

export type AssinaturaAbacate = {
  id: string;
  checkoutId: string;
  amount: number;
  status: string;
  devMode: boolean;
  currentPeriodStart?: string;
  currentPeriodEnd?: string;
  updatedAt: string;
  canceledAt?: string;
};
