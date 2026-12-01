import { PDFDocument, StandardFonts, rgb, type PDFFont } from "pdf-lib";
import { organizarRelatorio, type Relatorio } from "./relatorios";

function textoDaFonte(texto: string, fonte: PDFFont) {
  return Array.from(texto.normalize("NFC").replace(/\r\n?/g, "\n"), (caractere) => {
    if (caractere === "\n") return caractere;
    try {
      fonte.encodeText(caractere);
      return caractere;
    } catch {
      return "?";
    }
  }).join("");
}

function quebrar(texto: string, fonte: PDFFont, tamanho: number, limite: number) {
  const linhas: string[] = [];
  for (const paragrafo of textoDaFonte(texto, fonte).split("\n")) {
    let linha = "";
    for (const palavra of paragrafo.trim().split(/\s+/)) {
      const nova = linha ? `${linha} ${palavra}` : palavra;
      if (fonte.widthOfTextAtSize(nova, tamanho) <= limite) {
        linha = nova;
        continue;
      }
      if (linha) linhas.push(linha);
      linha = "";
      for (const caractere of palavra) {
        if (fonte.widthOfTextAtSize(linha + caractere, tamanho) > limite) {
          linhas.push(linha);
          linha = "";
        }
        linha += caractere;
      }
    }
    linhas.push(linha);
  }
  return linhas;
}

export async function gerarPdf(relatorio: Relatorio) {
  const doc = await PDFDocument.create();
  const regular = await doc.embedFont(StandardFonts.Helvetica);
  const negrito = await doc.embedFont(StandardFonts.HelveticaBold);
  const { titulo, periodo, paciente, secoes } = organizarRelatorio(relatorio);
  doc.setTitle(`Caneta+ | ${titulo}`);
  const verde = rgb(0.06, 0.46, 0.43);
  const escuro = rgb(0.06, 0.12, 0.11);
  const margem = 42;
  const altura = 842;
  const largura = 595;
  let pagina = doc.addPage([largura, altura]);
  let y = altura - margem;
  const linha = (texto: string, tamanho: number, fonte: PDFFont, destaque = false) => {
    for (const parte of quebrar(texto, fonte, tamanho, largura - 2 * margem)) {
      if (y < margem + 20) {
        pagina = doc.addPage([largura, altura]);
        y = altura - margem;
      }
      pagina.drawText(parte, { x: margem, y, size: tamanho, font: fonte, color: destaque ? verde : escuro });
      y -= tamanho + 5;
    }
  };

  linha("Caneta+", 25, negrito, true);
  linha(titulo, 19, negrito);
  linha(paciente, 12, regular);
  linha(periodo, 12, regular);
  y -= 14;
  for (const secao of secoes) {
    if (y < margem + 55) {
      pagina = doc.addPage([largura, altura]);
      y = altura - margem;
    }
    linha(secao.titulo, 14, negrito, true);
    for (const texto of secao.linhas.length ? secao.linhas : ["Sem registros."]) linha(texto, 11, regular);
    y -= 12;
  }
  const paginas = doc.getPages();
  paginas.forEach((p, i) => p.drawText(`Caneta+ · ${i + 1} / ${paginas.length}`, {
    x: margem, y: 24, size: 9, font: regular, color: verde,
  }));
  return doc.save();
}
