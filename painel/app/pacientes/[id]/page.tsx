import Link from "next/link";
import { notFound } from "next/navigation";
import { alertas, data, hojeBrasil, locais, numero, sintomas, uuidValido, type FichaPaciente } from "../../../dados/pacientes";
import { resultadosTreino } from "../../../dados/relatorios";
import { contaAutenticada } from "../../../dados/supabase";
import { agendarRetorno, marcarAlerta } from "../../acoes";
import { Grafico } from "../../componentes/grafico";

export default async function Paciente({ params, searchParams }: {
  params: Promise<{ id: string }>;
  searchParams: Promise<{ erro?: string; retorno?: string }>;
}) {
  const { id } = await params;
  if (!uuidValido(id)) notFound();
  const { cliente } = await contaAutenticada();
  const { data: resposta, error } = await cliente.rpc("painel_ficha", { p_paciente: id });
  if (error?.code === "P0001" || !resposta && !error) notFound();
  if (error) return <p role="alert">Não foi possível carregar a ficha agora.</p>;
  const ficha = resposta as FichaPaciente;
  const consulta = await searchParams;
  const t = ficha.tratamento;
  const confirmarRetorno = agendarRetorno.bind(null, id);
  const confirmarAlerta = marcarAlerta.bind(null, id);
  const pesos = ficha.pesos.slice().reverse().map((p) => ({ rotulo: data(p.medido_em), valor: p.peso_kg }));
  return <>
    <Link href="/" prefetch={false}>← Voltar aos pacientes</Link>
    <div className="cabecalho">
      <p className="sobretitulo">Ficha do paciente</p>
      <h1>{ficha.nome}</h1>
      <p><span className="etiqueta">{ficha.premium ? "Premium" : "Plano gratuito"}</span></p>
    </div>
    <div className="grade">
      <section className="cartao">
        <h2>Tratamento registrado</h2>
        {t ? <p>{t.medicamento} · {t.dose_texto} · {t.frequencia === "diaria" ? "diária" : "semanal"}</p> : <p>Sem tratamento ativo registrado.</p>}
        <p>Adesão no mês <strong>{ficha.adesao_pct === null ? "—" : `${ficha.adesao_pct}%`}</strong></p>
      </section>
      <section className="cartao">
        <h2>Consulta de retorno</h2>
        {consulta.erro && <p role="alert" className="erro">Não foi possível salvar a mudança.</p>}
        {consulta.retorno && <p role="status">Retorno atualizado.</p>}
        <form action={confirmarRetorno}>
          <label>Data do retorno<input type="date" name="dia" min={hojeBrasil()} defaultValue={ficha.proximo_retorno ?? ""} /></label>
          <button>Salvar retorno</button>
        </form>
      </section>
    </div>
    <section className="cartao">
      <h2>Alertas</h2>
      {ficha.alertas.length === 0 && <p>Nenhum alerta registrado.</p>}
      <ul className="registros">{ficha.alertas.map((a) => <li key={a.id} className="linha">
        <div><strong>{alertas[a.tipo] ?? "Alerta"}</strong> · {data(a.referencia)}</div>
        {a.visto_em ? <span className="etiqueta">Visto</span> : <form action={confirmarAlerta}>
          <input type="hidden" name="alerta" value={a.id} /><button className="secundario">Marcar como visto</button>
        </form>}
      </li>)}</ul>
    </section>
    <div className="grade">
      <section className="cartao">
        <h2>Peso</h2>
        <Grafico titulo="Peso registrado" pontos={pesos} unidade="kg" />
        {ficha.pesos.length === 0 && <p>Nenhum peso registrado.</p>}
        <ul className="registros">{ficha.pesos.map((p) =>
          <li key={p.medido_em}>{data(p.medido_em)} · {numero.format(p.peso_kg)} kg
            {p.cintura_cm === null ? "" : ` · Cintura ${numero.format(p.cintura_cm)} cm`}</li>)}</ul>
      </section>
      <section className="cartao">
        <h2>Aplicações</h2>
        {ficha.aplicacoes.length === 0 && <p>Nenhuma aplicação registrada.</p>}
        <ul className="registros">{ficha.aplicacoes.map((a, i) =>
          <li key={`${a.aplicada_em}${i}`}>{data(a.aplicada_em)} · {a.dose_texto} · {locais[a.local] ?? a.local}</li>)}</ul>
      </section>
    </div>
    <section className="cartao">
      <h2>Sintomas</h2>
      {ficha.sintomas.length === 0 && <p>Nenhum sintoma registrado.</p>}
      <ul className="registros">{ficha.sintomas.map((s) => <li key={s.dia}>
        <strong>{data(s.dia)}</strong>
        <p>{Object.entries(sintomas).filter(([c]) => typeof s[c] === "number")
          .map(([c, nome]) => `${nome} ${s[c]}/3`).join(" · ")}</p>
        {s.nota && <p className="observacao">{s.nota}</p>}
      </li>)}</ul>
    </section>
    <section className="cartao">
      <h2>Hábitos e relatórios</h2>
      {!ficha.premium ? <p>Água, alimentação, treino e relatórios aparecem quando o paciente tem Premium.</p> : <>
        <h3>Água</h3>
        <Grafico titulo="Água registrada" unidade="ml" pontos={(ficha.agua ?? []).slice().reverse().map((a) => ({ rotulo: data(a.dia), valor: a.ml }))} />
        {ficha.agua?.length === 0 && <p>Nenhum registro de água.</p>}
        {ficha.habitos ? <>
          <h3>Proteína</h3>
          <Grafico titulo="Proteína registrada" unidade="g" pontos={ficha.habitos.proteina.dias.map((r) => ({ rotulo: data(r.dia), valor: r.total_g }))} />
          {ficha.habitos.proteina.dias.length < 2 && <p>{ficha.habitos.proteina.dias[0]
            ? `${ficha.habitos.proteina.dias[0].total_g} g registrados` : "Nenhum registro de proteína."}</p>}
          <h3>Treinos</h3>
          <ul className="registros">{ficha.habitos.treinos.dias.map((r) => <li key={r.dia}>{data(r.dia)} · {resultadosTreino[r.resultado] ?? r.resultado}</li>)}</ul>
          {ficha.habitos.treinos.dias.length === 0 && <p>Nenhum treino registrado.</p>}
        </> : <p>O paciente pode autorizar o compartilhamento de alimentação e treinos no app.</p>}
        <p><Link href={`/pacientes/${id}/relatorios`} prefetch={false}>Consultar relatórios</Link></p>
      </>}
    </section>
  </>;
}
