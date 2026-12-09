import { assertEquals, assertRejects } from "./testes.ts";
import { reconhecedorVertex, tokenDoGoogle } from "./google.ts";

type Chamada = { url: string; init?: RequestInit };

function base64url(bytes: Uint8Array) {
  return btoa(String.fromCharCode(...bytes)).replaceAll("+", "-").replaceAll("/", "_").replace(/=+$/, "");
}
function deBase64url(texto: string) {
  const b = atob(texto.replaceAll("-", "+").replaceAll("_", "/") + "==".slice(0, (4 - texto.length % 4) % 4));
  return Uint8Array.from(b, (c) => c.charCodeAt(0));
}

async function contaDeServico() {
  const chaves = await crypto.subtle.generateKey(
    {
      name: "RSASSA-PKCS1-v1_5",
      modulusLength: 2048,
      publicExponent: new Uint8Array([1, 0, 1]),
      hash: "SHA-256",
    },
    true,
    ["sign", "verify"],
  );
  const pkcs8 = new Uint8Array(await crypto.subtle.exportKey("pkcs8", chaves.privateKey));
  const pem = `-----BEGIN PRIVATE KEY-----\n${
    btoa(String.fromCharCode(...pkcs8)).match(/.{1,64}/g)!.join("\n")
  }\n-----END PRIVATE KEY-----\n`;
  return {
    publica: chaves.publicKey,
    json: JSON.stringify({
      client_email: "caneta@projeto.iam.gserviceaccount.com",
      private_key: pem,
      token_uri: "https://oauth2.googleapis.com/token",
    }),
  };
}

Deno.test("token: JWT RS256 assinado com a chave da conta de serviço", async () => {
  const conta = await contaDeServico();
  const chamadas: Chamada[] = [];
  const token = await tokenDoGoogle(conta.json, {
    agora: () => 1_700_000_000_000,
    fetch: (url, init) => {
      chamadas.push({ url: String(url), init });
      return Promise.resolve(Response.json({ access_token: "tok-123", expires_in: 3600 }));
    },
  });
  assertEquals(token, "tok-123");
  assertEquals(chamadas[0].url, "https://oauth2.googleapis.com/token");
  const corpo = new URLSearchParams(String(chamadas[0].init?.body));
  assertEquals(corpo.get("grant_type"), "urn:ietf:params:oauth:grant-type:jwt-bearer");
  const [cab, carga, assinatura] = corpo.get("assertion")!.split(".");
  assertEquals(JSON.parse(new TextDecoder().decode(deBase64url(cab))), { alg: "RS256", typ: "JWT" });
  const c = JSON.parse(new TextDecoder().decode(deBase64url(carga)));
  assertEquals(
    [c.iss, c.scope, c.aud, c.iat, c.exp],
    [
      "caneta@projeto.iam.gserviceaccount.com",
      "https://www.googleapis.com/auth/cloud-platform",
      "https://oauth2.googleapis.com/token",
      1_700_000_000,
      1_700_003_600,
    ],
  );
  const valida = await crypto.subtle.verify(
    "RSASSA-PKCS1-v1_5",
    conta.publica,
    deBase64url(assinatura),
    new TextEncoder().encode(`${cab}.${carga}`),
  );
  assertEquals(valida, true);
  assertEquals(base64url(new Uint8Array([251, 255])), "-_8");
});

Deno.test("token: falha do Google vira erro sem expor detalhes", async () => {
  const conta = await contaDeServico();
  await assertRejects(
    () => tokenDoGoogle(conta.json, { fetch: () => Promise.resolve(new Response("nope", { status: 400 })) }),
    "token do Google indisponível",
  );
});

Deno.test("Vertex: chama o modelo na região configurada com o token", async () => {
  const chamadas: Chamada[] = [];
  const reconhecer = reconhecedorVertex({
    projeto: "caneta-mais",
    local: "southamerica-east1",
    modelo: "gemini-3.8-flash",
    token: () => Promise.resolve("tok-123"),
    fetch: (url, init) => {
      chamadas.push({ url: String(url), init });
      return Promise.resolve(Response.json({ candidates: [] }));
    },
  });
  const resposta = await reconhecer({ contents: [] });
  assertEquals(resposta, { candidates: [] });
  assertEquals(
    chamadas[0].url,
    "https://southamerica-east1-aiplatform.googleapis.com/v1/projects/caneta-mais/locations/southamerica-east1/publishers/google/models/gemini-3.8-flash:generateContent",
  );
  assertEquals(new Headers(chamadas[0].init?.headers).get("authorization"), "Bearer tok-123");
});

Deno.test("Vertex: erro do modelo vira erro genérico", async () => {
  const reconhecer = reconhecedorVertex({
    projeto: "p",
    local: "southamerica-east1",
    modelo: "m",
    token: () => Promise.resolve("t"),
    fetch: () => Promise.resolve(new Response("quota", { status: 429 })),
  });
  await assertRejects(() => reconhecer({}), "modelo indisponível");
});
