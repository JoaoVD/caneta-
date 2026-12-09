// Acesso à Vertex AI: token OAuth da conta de serviço (JWT RS256) e chamada
// ao Gemini numa região fixa, para o processamento ficar no Brasil.

type Fetch = (url: string | URL, init?: RequestInit) => Promise<Response>;

const ESCOPO = "https://www.googleapis.com/auth/cloud-platform";

function base64url(bytes: Uint8Array): string {
  let binario = "";
  for (const b of bytes) binario += String.fromCharCode(b);
  return btoa(binario).replaceAll("+", "-").replaceAll("/", "_").replace(/=+$/, "");
}

const textoBase64url = (texto: string) => base64url(new TextEncoder().encode(texto));

async function chavePrivada(pem: string): Promise<CryptoKey> {
  const corpo = pem.replace(/-----[^-]+-----/g, "").replace(/\s+/g, "");
  const bytes = Uint8Array.from(atob(corpo), (c) => c.charCodeAt(0));
  return await crypto.subtle.importKey(
    "pkcs8",
    bytes,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
}

/** Troca a chave da conta de serviço (JSON do Google Cloud) por um token de acesso. */
export async function tokenDoGoogle(
  contaDeServicoJson: string,
  opcoes: { fetch?: Fetch; agora?: () => number } = {},
): Promise<string> {
  const conta = JSON.parse(contaDeServicoJson) as {
    client_email: string;
    private_key: string;
    token_uri?: string;
  };
  const destino = conta.token_uri ?? "https://oauth2.googleapis.com/token";
  const agora = Math.floor((opcoes.agora ?? Date.now)() / 1000);
  const cabecalho = textoBase64url(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const carga = textoBase64url(JSON.stringify({
    iss: conta.client_email,
    scope: ESCOPO,
    aud: destino,
    iat: agora,
    exp: agora + 3600,
  }));
  const assinatura = new Uint8Array(
    await crypto.subtle.sign(
      "RSASSA-PKCS1-v1_5",
      await chavePrivada(conta.private_key),
      new TextEncoder().encode(`${cabecalho}.${carga}`),
    ),
  );
  const resposta = await (opcoes.fetch ?? fetch)(destino, {
    method: "POST",
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: `${cabecalho}.${carga}.${base64url(assinatura)}`,
    }).toString(),
  });
  if (!resposta.ok) throw new Error("token do Google indisponível");
  const dados = await resposta.json();
  if (typeof dados.access_token !== "string") throw new Error("token do Google indisponível");
  return dados.access_token;
}

/** Função que manda o pedido ao Gemini e devolve a resposta crua. */
export type Reconhecedor = (pedido: unknown) => Promise<unknown>;

export function reconhecedorVertex(config: {
  projeto: string;
  local: string;
  modelo: string;
  token: () => Promise<string>;
  fetch?: Fetch;
}): Reconhecedor {
  const url = `https://${config.local}-aiplatform.googleapis.com/v1/projects/${config.projeto}` +
    `/locations/${config.local}/publishers/google/models/${config.modelo}:generateContent`;
  return async (pedido) => {
    const resposta = await (config.fetch ?? fetch)(url, {
      method: "POST",
      headers: {
        authorization: `Bearer ${await config.token()}`,
        "content-type": "application/json",
      },
      body: JSON.stringify(pedido),
    });
    if (!resposta.ok) throw new Error("modelo indisponível");
    return await resposta.json();
  };
}
