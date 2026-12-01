"use server";

import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { clienteServidor, contaAutenticada } from "../dados/supabase";
import { hojeBrasil, uuidValido } from "../dados/pacientes";

const campo = (form: FormData, nome: string) => String(form.get(nome) ?? "").trim();
const erro = (caminho: string) => redirect(`${caminho}?erro=1`);

export async function entrar(form: FormData) {
  const cliente = await clienteServidor();
  const { error } = await cliente.auth.signInWithPassword({
    email: campo(form, "email"),
    password: String(form.get("senha") ?? ""),
  });
  if (error) erro("/entrar");
  redirect("/");
}

export async function cadastrar(form: FormData) {
  const nome = campo(form, "nome");
  const password = String(form.get("senha") ?? "");
  const painel = process.env.PAINEL_URL;
  if (!painel || nome.length < 2 || nome.length > 120 || password.length < 8) erro("/cadastro");
  const cliente = await clienteServidor();
  const { data, error } = await cliente.auth.signUp({
    email: campo(form, "email"),
    password,
    options: {
      data: { nome, papel: "medico" },
      emailRedirectTo: new URL("/auth/confirmar", painel).toString(),
    },
  });
  if (error) erro("/cadastro");
  if (data.session) redirect("/");
  redirect("/entrar?confirme=1");
}

export async function sair() {
  const cliente = await clienteServidor();
  await cliente.auth.signOut({ scope: "local" });
  redirect("/entrar");
}

export async function enviarCrm(form: FormData) {
  const { cliente, id } = await contaAutenticada();
  const { data: perfil } = await cliente.from("perfis").select("papel").eq("id", id).maybeSingle();
  if (perfil?.papel !== "medico") redirect("/");
  const crm = campo(form, "crm");
  const uf = campo(form, "uf");
  const especialidade = campo(form, "especialidade");
  const celular = campo(form, "celular") || null;
  if (!/^\d{1,12}$/.test(crm) || !ufs.includes(uf) || !especialidade || especialidade.length > 100 ||
      (celular && !/^[+0-9 ()-]{8,24}$/.test(celular))) erro("/crm");
  const { error } = await cliente.from("medicos").upsert({ id, crm, uf, especialidade, celular });
  if (error) erro("/crm");
  redirect("/");
}

const ufs = "AC AL AP AM BA CE DF ES GO MA MT MS MG PA PB PR PE PI RJ RN RS RO RR SC SP SE TO".split(" ");

export async function verificarMedico(form: FormData) {
  const { cliente } = await contaAutenticada();
  const medico = campo(form, "medico");
  const decisao = campo(form, "decisao");
  if (!uuidValido(medico) || !["aprovar", "recusar"].includes(decisao)) erro("/admin");
  const { error } = await cliente.rpc("admin_verificar_medico", {
    p_medico: medico, p_aprovar: decisao === "aprovar",
  });
  if (error) erro("/admin");
  revalidatePath("/admin");
}

export async function agendarRetorno(paciente: string, form: FormData) {
  if (!uuidValido(paciente)) redirect("/");
  const { cliente } = await contaAutenticada();
  const dia = campo(form, "dia");
  if (dia && (!/^\d{4}-\d{2}-\d{2}$/.test(dia) || dia < hojeBrasil())) erro(`/pacientes/${paciente}`);
  const { error } = await cliente.rpc("definir_retorno", { p_paciente: paciente, p_data: dia || null });
  if (error) erro(`/pacientes/${paciente}`);
  redirect(`/pacientes/${paciente}?retorno=1`);
}

export async function marcarAlerta(paciente: string, form: FormData) {
  if (!uuidValido(paciente)) redirect("/");
  const alerta = campo(form, "alerta");
  if (!uuidValido(alerta)) erro(`/pacientes/${paciente}`);
  const { cliente } = await contaAutenticada();
  const { error } = await cliente.rpc("marcar_alerta_visto", { p_alerta: alerta });
  if (error) erro(`/pacientes/${paciente}`);
  redirect(`/pacientes/${paciente}`);
}
