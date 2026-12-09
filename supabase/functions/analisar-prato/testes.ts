// Asserções mínimas para `deno test`, sem dependência externa.

export function assertEquals(atual: unknown, esperado: unknown, msg?: string) {
  const a = JSON.stringify(atual);
  const e = JSON.stringify(esperado);
  if (a !== e) throw new Error(`${msg ?? "valores diferentes"}\n  atual:    ${a}\n  esperado: ${e}`);
}

export function assertThrows(
  fn: () => unknown,
  _tipo: ErrorConstructor,
  trecho: string,
) {
  try {
    fn();
  } catch (e) {
    const m = e instanceof Error ? e.message : String(e);
    if (!m.includes(trecho)) throw new Error(`erro sem "${trecho}": ${m}`);
    return;
  }
  throw new Error(`esperava erro com "${trecho}"`);
}

export async function assertRejects(fn: () => Promise<unknown>, trecho: string) {
  try {
    await fn();
  } catch (e) {
    const m = e instanceof Error ? e.message : String(e);
    if (!m.includes(trecho)) throw new Error(`erro sem "${trecho}": ${m}`);
    return;
  }
  throw new Error(`esperava erro com "${trecho}"`);
}
