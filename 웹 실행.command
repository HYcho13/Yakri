#!/bin/zsh
set -e

SCRIPT_DIR="${0:A:h}"
WEB_DIR="$SCRIPT_DIR/apps/pharmacy_portal"

cd "$WEB_DIR"

if [[ ! -d node_modules ]]; then
  echo "Yakri 웹 실행에 필요한 패키지를 처음 한 번 설치합니다."
  npm install
fi

echo "Yakri 웹을 http://127.0.0.1:4173 에서 시작합니다."
(sleep 2 && open "http://127.0.0.1:4173") &
npm run dev -- --host 127.0.0.1

