#!/usr/bin/env bash
# Verificação única do projeto: formato, análise, testes e guardas de arquitetura.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]:-$0}")/.."

forbid_grep() {
  local message="$1"
  shift
  local status=0
  grep "$@" || status=$?
  if [[ "$status" -eq 0 ]]; then
    echo "Erro: $message" >&2
    exit 1
  elif [[ "$status" -gt 1 ]]; then
    exit "$status"
  fi
}

dart format --output=none --set-exit-if-changed lib test tool
flutter analyze
flutter test

forbid_grep "lib/game/ não pode importar package:flutter." -rn "package:flutter" lib/game
forbid_grep "Color(0x...) só pode existir em lib/app/tema.dart." -rnE --exclude=tema.dart "Color\(0x" lib/ui lib/app
