# Configuração de deploy

| Ambiente | Supabase (ref) | Região | Arquivo de variáveis do app |
|---|---|---|---|
| Desenvolvimento | `<preencher>` | `sa-east-1` | `app/env/dev.json` (não versionado) |
| Produção | `<preencher>` | `sa-east-1` | `app/env/prod.json` (não versionado) |

`app/env/<ambiente>.json` tem a forma:

```json
{ "SUPABASE_URL": "https://<ref>.supabase.co", "SUPABASE_ANON_KEY": "<chave anon>" }
```

## Pré-requisitos (uma vez)
- Supabase CLI instalada e `supabase login`.
- Conta Apple Developer (Programa de Pequenas Empresas) e Google Play Console.
- Bundle id / application id: `br.com.canetaplus.app`.
- Chaves de assinatura do Android guardadas fora do repositório.
- Gateway de pagamento escolhido e webhooks apontando para as Edge Functions (etapa 6).

## Nunca versionar
Chaves de serviço do Supabase (`service_role`), arquivos `app/env/*.json`, keystores, certificados e perfis de provisionamento.
