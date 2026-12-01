import { type NextRequest } from "next/server";
import { clienteServidor } from "../../../../../dados/supabase";
import { uuidValido } from "../../../../../dados/pacientes";
import { carregarRelatorio, periodoRelatorio, type Relatorio } from "../../../../../dados/relatorios";
import { gerarPdf } from "../../../../../dados/pdf-relatorios";

export async function GET(pedido: NextRequest, { params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  if (!uuidValido(id)) return new Response(null, { status: 404 });
  const cliente = await clienteServidor();
  const { data: sessao, error: erroSessao } = await cliente.auth.getClaims();
  if (erroSessao || !sessao?.claims.sub) return new Response(null, { status: 401 });
  const consulta = pedido.nextUrl.searchParams;
  const tipo = consulta.get("tipo");
  if (tipo !== "diario" && tipo !== "mensal") return new Response(null, { status: 400 });
  const periodo = periodoRelatorio(tipo, consulta.get("periodo") ?? undefined);
  if (!periodo) return new Response(null, { status: 400 });
  const { data, error } = await carregarRelatorio(cliente, id, tipo, periodo.completo);
  if (error || !data) return new Response(null, { status: error?.code === "P0001" ? 404 : 503 });
  const pdf = await gerarPdf(data as Relatorio);
  return new Response(Uint8Array.from(pdf), { headers: {
    "Content-Type": "application/pdf",
    "Content-Disposition": `attachment; filename="caneta-relatorio-${tipo}-${periodo.valor}.pdf"`,
    "Cache-Control": "private, no-store",
    "X-Content-Type-Options": "nosniff",
  } });
}
