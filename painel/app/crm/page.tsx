import Link from "next/link";
import { redirect } from "next/navigation";
import { contaAutenticada } from "../../dados/supabase";
import { enviarCrm } from "../acoes";

const ufs = "AC AL AP AM BA CE DF ES GO MA MT MS MG PA PB PR PE PI RJ RN RS RO RR SC SP SE TO".split(" ");

export default async function Crm({ searchParams }: { searchParams: Promise<{ erro?: string }> }) {
  const { cliente, id } = await contaAutenticada();
  const { data: perfil } = await cliente.from("perfis").select("papel").eq("id", id).maybeSingle();
  if (perfil?.papel !== "medico") redirect("/");
  const { data: medico } = await cliente.from("medicos").select("crm,uf,especialidade,celular").eq("id", id).maybeSingle();
  const { erro } = await searchParams;
  return <section className="cartao formulario">
    <h1>Seu registro profissional</h1>
    <p>O painel libera o acompanhamento depois da verificação do CRM.</p>
    {erro && <p role="alert" className="erro">Não foi possível enviar o CRM. Confira os dados e tente de novo.</p>}
    <form action={enviarCrm}>
      <div className="duas-colunas">
        <label>CRM<input name="crm" defaultValue={medico?.crm} inputMode="numeric" pattern="[0-9]{1,12}" required /></label>
        <label>UF<select name="uf" defaultValue={medico?.uf ?? ""} required>
          <option value="" disabled>Selecione</option>
          {ufs.map((uf) => <option key={uf}>{uf}</option>)}
        </select></label>
      </div>
      <label>Especialidade<input name="especialidade" defaultValue={medico?.especialidade} maxLength={100} required /></label>
      <label>Celular (opcional)<input name="celular" defaultValue={medico?.celular ?? ""} type="tel" autoComplete="tel" maxLength={24} /></label>
      <button>Enviar para verificação</button>
    </form>
    <Link href="/">Voltar</Link>
  </section>;
}
