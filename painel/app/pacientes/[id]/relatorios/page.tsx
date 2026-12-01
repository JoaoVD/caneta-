import Link from "next/link";
import { notFound } from "next/navigation";
import { contaAutenticada } from "../../../../dados/supabase";
import { uuidValido } from "../../../../dados/pacientes";
import { carregarRelatorio, organizarRelatorio, periodoRelatorio, type Relatorio } from "../../../../dados/relatorios";

export default async function Relatorios({ params, searchParams }: {
  params: Promise<{ id: string }>;
  searchParams: Promise<{ tipo?: string; periodo?: string }>;
}) {
  const { id } = await params;
  if (!uuidValido(id)) notFound();
  const { cliente } = await contaAutenticada();
  const consulta = await searchParams;
  const tipo = consulta.tipo === "diario" ? "diario" : "mensal";
  const periodo = periodoRelatorio(tipo, consulta.periodo);
  const padrao = periodoRelatorio(tipo)!;
  const caminho = `/pacientes/${id}/relatorios`;
  const resposta = periodo ? await carregarRelatorio(cliente, id, tipo, periodo.completo) : null;
  if (resposta?.error?.message === "relatório não encontrado") notFound();
  const relatorio = resposta?.data ? organizarRelatorio(resposta.data as Relatorio) : null;

  return <>
    <Link href={`/pacientes/${id}`} prefetch={false}>← Voltar à ficha</Link>
    <div className="cabecalho"><h1>Relatórios</h1></div>
    <nav aria-label="Tipo de relatório" className="linha">
      <Link className={`botao ${tipo === "diario" ? "" : "secundario"}`} aria-current={tipo === "diario" ? "page" : undefined} href={`${caminho}?tipo=diario`} prefetch={false}>Diário</Link>
      <Link className={`botao ${tipo === "mensal" ? "" : "secundario"}`} aria-current={tipo === "mensal" ? "page" : undefined} href={`${caminho}?tipo=mensal`} prefetch={false}>Mensal</Link>
    </nav>
    <section className="cartao">
      <form method="get" className="linha">
        <input type="hidden" name="tipo" value={tipo} />
        <label>{tipo === "diario" ? "Dia" : "Mês"}
          <input type={tipo === "diario" ? "date" : "month"} name="periodo" defaultValue={periodo?.valor ?? padrao.valor} max={padrao.maximo} required />
        </label>
        <button className="secundario">Consultar</button>
      </form>
    </section>
    {!periodo && <p role="alert">Selecione um período válido.</p>}
    {resposta?.error && <p role="alert">{resposta.error.code === "P0001"
      ? "O relatório está disponível para pacientes Premium."
      : "Não foi possível carregar o relatório."}</p>}
    {relatorio && periodo && <>
      <div className="linha cabecalho">
        <div><h2>{relatorio.titulo}</h2><p>{relatorio.paciente} · {relatorio.periodo}</p></div>
        <a className="botao" href={`${caminho}/pdf?tipo=${tipo}&periodo=${periodo.valor}`}>Baixar PDF</a>
      </div>
      {relatorio.secoes.map((secao) => <section className="cartao" key={secao.titulo}>
        <h2>{secao.titulo}</h2>
        {secao.linhas.length ? <ul className="registros">{secao.linhas.map((linha, i) => <li className="observacao" key={i}>{linha}</li>)}</ul> : <p>Sem registros.</p>}
      </section>)}
    </>}
  </>;
}
