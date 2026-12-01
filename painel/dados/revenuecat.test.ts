import assert from "node:assert/strict";
import test from "node:test";
import { direitoLoja } from "./revenuecat";

const produtos = ["caneta_mensal,caneta:mensal", "caneta:trimestral", "caneta_anual"];
const assinatura = {
  subscriber: {
    entitlements: { premium: {
      product_identifier: "caneta",
      expires_date: "2026-12-25T10:00:00Z",
      grace_period_expires_date: "2026-12-27T10:00:00Z",
    } },
    subscriptions: { caneta: { store: "play_store", is_sandbox: false, product_plan_identifier: "trimestral" } },
  },
};

test("resolve o plano da loja e usa o vencimento da tolerância", () => {
  assert.deepEqual(direitoLoja(assinatura, produtos, false), {
    origem: "google_play", plano: "trimestral", validade: "2026-12-27T10:00:00.000Z",
  });
});

test("rejeita sandbox de outro ambiente e plano não mapeado", () => {
  assert.equal(direitoLoja(assinatura, produtos, true), null);
  assert.equal(direitoLoja(assinatura, ["caneta", "", ""], false), null);
  assert.equal(direitoLoja({}, produtos, false), null);
});
