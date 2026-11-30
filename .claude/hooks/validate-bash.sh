#!/usr/bin/env bash
# Hook PreToolUse (Bash) do Caneta+: bloqueia comandos perigosos antes de rodarem.
# Recebe o JSON do Claude Code na entrada padrão; sai com código 2 para bloquear
# (a mensagem em stderr volta para o Claude explicar o bloqueio).

entrada=$(cat)

if command -v jq >/dev/null 2>&1; then
  comando=$(printf '%s' "$entrada" | jq -r '.tool_input.command // empty')
elif command -v python3 >/dev/null 2>&1; then
  comando=$(printf '%s' "$entrada" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("tool_input",{}).get("command",""))')
else
  comando=$entrada
fi

bloquear() {
  echo "Bloqueado pelo hook do Caneta+: $1" >&2
  exit 2
}

case "$comando" in
  *"rm -rf /"*|*"rm -rf ~"*|*'rm -rf $HOME'*)
    bloquear "remoção recursiva da raiz ou da pasta pessoal." ;;
esac

if printf '%s' "$comando" | grep -Eq 'git push.*(--force|-f( |$)|--force-with-lease).*(main|master)|git push.*(main|master).*(--force|-f( |$))'; then
  bloquear "force-push em main não é permitido. Use uma branch e um Pull Request."
fi

if printf '%s' "$comando" | grep -Eq 'supabase db reset.*(--linked|--db-url)'; then
  bloquear "supabase db reset contra um banco remoto apagaria os dados. Use só localmente."
fi

if printf '%s' "$comando" | grep -Eq '(cat|less|head|tail|echo).*(\.env|service_role|env/(dev|prod)\.json)'; then
  bloquear "não exiba arquivos de segredo (.env, chaves service_role, app/env/*.json)."
fi

exit 0
