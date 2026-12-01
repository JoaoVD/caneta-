import Link from "next/link";
import { redirect } from "next/navigation";
import QRCode from "qrcode";
import { contaAutenticada } from "../dados/supabase";
import { data, numero, type PacienteResumo } from "../dados/pacientes";
import { sair } from "./acoes";

export default async function Inicio({ searchParams }: { searchParams: Promise<{ p?: string }> }) {
  const { cliente, id } = await contaAutenticada();
  const { data: perfil, error } = await cliente.from("perfis").select("nome,papel").eq("id", id).maybeSingle();
  if (error || !perfil) return <p role="alert">Não foi possível carregar sua conta.</p>;
  if (perfil.papel === "admin") redirect("/admin");
  if (perfil.papel !== "medico") return <section className="cartao">
    <h1>Painel médico</h1>
    <p>Use a conta vinculada ao seu registro profissional.</p>
    <form action={sair}><button>Sair</button></form>
  </section>;

  const { data: medico, error: erroMedico } = await cliente.from("medicos")
    .select("status,codigo,crm,uf").eq("id", id).maybeSingle();
  if (erroMedico) return <p role="alert">Não foi possível carregar o registro profissional.</p>;
  if (!medico) redirect("/crm");
  if (medico.status !== "verificado") return <section className="cartao formulario">
    <h1>{medico.status === "pendente" ? "CRM em verificação" : "CRM não verificado"}</h1>
    <p>CRM {medico.crm}/{medico.uf.trim()}. Você pode conferir os dados enviados.</p>
    <Link className="botao secundario" href="/crm">Revisar cadastro</Link>
    <form action={sair}><button className="secundario">Sair</button></form>
  </section>;

  const consulta = await searchParams;
  const p = Number(consulta.p);
  const pagina = Number.isInteger(p) && p > 0 && p <= 10000 ? p : 1;
  const { data: linhas, error: erroLista } = await cliente.rpc("painel_pacientes", { p_pagina: pagina });
  const pacientes = (linhas ?? []) as PacienteResumo[];
  const qr = await QRCode.toDataURL(medico.codigo, { width: 96, margin: 2 });
  return <>
    <div className="cabecalho linha">
      <div><p className="sobretitulo">{perfil.nome} · CRM {medico.crm}/{medico.uf.trim()}</p><h1>Pacientes</h1></div>
      <form action={sair}><button className="secundario">Sair</button></form>
    </div>
    <section className="cartao codigo linha" aria-labelledby="codigo">
      <div>
        <h2 id="codigo">Código de vínculo</h2>
        <p>Compartilhe com o paciente para que ele autorize o acesso no Caneta+.</p>
        <strong>{medico.codigo}</strong>
      </div>
      {/* Imagem gerada localmente e incluída no documento, sem compartilhar o código com serviços externos. */}
      <img src={qr} width={96} height={96} alt="QR code do seu código de vínculo" />
    </section>
    {erroLista ? <p className="erro" role="alert">Não foi possível carregar seus pacientes. Atualize a página.</p> :
      pacientes.length === 0 ? <section className="cartao">Nenhum paciente nesta página.</section> :
      <section className="cartao tabela">
        <table>
          <thead><tr><th>Paciente</th><th>Medicamento</th><th>Alertas</th><th>Peso no mês</th><th>Adesão no mês</th><th>Retorno</th></tr></thead>
          <tbody>{pacientes.map((paciente) => <tr key={paciente.id}>
            <th scope="row"><Link href={`/pacientes/${paciente.id}`} prefetch={false}>{paciente.nome}</Link><small>{paciente.idade} anos · {paciente.premium ? "Premium" : "Gratuito"}</small></th>
            <td>{paciente.medicamento ?? "—"}</td>
            <td>{paciente.alertas > 0 ? <span className="etiqueta alerta">{paciente.alertas}</span> : "—"}</td>
            <td>{paciente.variacao_peso_kg === null ? "—" : `${numero.format(paciente.variacao_peso_kg)} kg`}</td>
            <td>{paciente.adesao_pct === null ? "—" : `${paciente.adesao_pct}%`}</td>
            <td>{data(paciente.proximo_retorno)}</td>
          </tr>)}</tbody>
        </table>
      </section>}
    <nav className="linha paginacao" aria-label="Paginação dos pacientes">
      {pagina > 1 && <Link href={`/?p=${pagina - 1}`} prefetch={false}>Página anterior</Link>}
      {pacientes.length === 30 && pagina < 10000 && <Link href={`/?p=${pagina + 1}`} prefetch={false}>Próxima página</Link>}
    </nav>
  </>;
}
