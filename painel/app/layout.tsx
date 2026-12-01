import type { Metadata } from "next";
import Link from "next/link";
import "./estilos.css";

export const metadata: Metadata = {
  title: "Caneta+ | Painel médico",
  robots: { index: false, follow: false },
};

export default function Layout({ children }: Readonly<{ children: React.ReactNode }>) {
  return <html lang="pt-BR">
    <body>
      <header className="barra">
        <div className="largura">
          <Link href="/" prefetch={false} className="marca" aria-label="Caneta+, início">Caneta<span>+</span></Link>
          <span className="produto">Painel médico</span>
        </div>
      </header>
      <main className="largura corpo">{children}</main>
    </body>
  </html>;
}
