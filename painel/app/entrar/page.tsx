import Link from "next/link";
import { entrar } from "../acoes";

export default async function Entrar({ searchParams }: { searchParams: Promise<{ erro?: string; confirme?: string }> }) {
  const params = await searchParams;
  return <section className="cartao formulario">
    <h1>Entrar no Caneta+</h1>
    {params.erro && <p role="alert" className="erro">Não foi possível entrar. Confira seus dados ou tente de novo.</p>}
    {params.confirme && <p role="status">Abra o link enviado ao seu e-mail para confirmar a conta.</p>}
    <form action={entrar}>
      <label>E-mail<input name="email" type="email" autoComplete="email" required /></label>
      <label>Senha<input name="senha" type="password" autoComplete="current-password" required /></label>
      <button>Entrar</button>
    </form>
    <Link href="/cadastro">Criar conta de médico</Link>
  </section>;
}
