import type { Metadata } from "next";
import { redefinirSenha } from "./acoes";

export const metadata: Metadata = { referrer: "no-referrer", robots: { index: false, follow: false } };

export default async function Redefinir({ searchParams }: {
  searchParams: Promise<{ token_hash?: string; resultado?: string }>;
}) {
  const { token_hash: token, resultado } = await searchParams;
  const podeRedefinir = typeof token === "string" && /^[a-zA-Z0-9_-]{16,256}$/.test(token);
  return <section className="cartao">
    <h1>Redefinir sua senha</h1>
    {resultado === "pronto" ? <p role="status">Senha atualizada. Volte ao Caneta+ e entre com a nova senha.</p>
      : podeRedefinir ? <form action={redefinirSenha} className="pilha">
        {resultado === "senha" && <p className="erro" role="alert">Use pelo menos 8 caracteres e confira se as senhas são iguais.</p>}
        <input type="hidden" name="token" value={token} />
        <label>Nova senha<input type="password" name="senha" minLength={8} maxLength={128} autoComplete="new-password" required /></label>
        <label>Confirme a nova senha<input type="password" name="confirmacao" minLength={8} maxLength={128} autoComplete="new-password" required /></label>
        <button>Salvar nova senha</button>
      </form> : <p role="alert">{resultado === "falha"
        ? "Não foi possível atualizar a senha. Solicite um novo link no Caneta+."
        : "Este link expirou ou já foi usado. Solicite um novo no Caneta+."}</p>}
  </section>;
}
