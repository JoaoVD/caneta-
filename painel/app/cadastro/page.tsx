import Link from "next/link";
import { cadastrar } from "../acoes";

export default async function Cadastro({ searchParams }: { searchParams: Promise<{ erro?: string }> }) {
  const { erro } = await searchParams;
  return <section className="cartao formulario">
    <h1>Criar conta de médico</h1>
    {erro && <p role="alert" className="erro">Não foi possível criar a conta. Confira os dados e tente de novo.</p>}
    <form action={cadastrar}>
      <label>Nome completo<input name="nome" autoComplete="name" minLength={2} maxLength={120} required /></label>
      <label>E-mail<input name="email" type="email" autoComplete="email" required /></label>
      <label>Senha<input name="senha" type="password" autoComplete="new-password" minLength={8} required /></label>
      <button>Criar conta</button>
    </form>
    <Link href="/entrar">Já tenho conta</Link>
  </section>;
}
