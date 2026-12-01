import assert from "node:assert/strict";
import { createHmac } from "node:crypto";
import test from "node:test";

import { confirmarWebhook, planoValido, urlCheckout } from "./abacatepay";

test("confirma segredo e assinatura do corpo bruto", () => {
  const segredo = "segredo-de-teste-com-mais-de-32-caracteres";
  const publica = "chave-publica-de-teste";
  const corpo = Buffer.from('{"event":"subscription.renewed"}');
  const assinatura = createHmac("sha256", publica).update(corpo).digest("base64");
  assert.equal(confirmarWebhook(corpo, assinatura, segredo, segredo, publica), true);
  assert.equal(confirmarWebhook(corpo, assinatura, "outro", segredo, publica), false);
  assert.equal(confirmarWebhook(Buffer.from("{}"), assinatura, segredo, segredo, publica), false);
});

test("aceita só os planos cadastrados e URLs do checkout hospedado", () => {
  assert.ok(planoValido("trimestral"));
  assert.ok(!planoValido("constructor"));
  assert.ok(urlCheckout("https://app.abacatepay.com/pay/bill_123"));
  assert.equal(urlCheckout("https://app.abacatepay.com.evil.example/pay/bill_123"), null);
  assert.equal(urlCheckout("http://app.abacatepay.com/pay/bill_123"), null);
});
