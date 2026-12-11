#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
build_tmp="$(mktemp -d)"
trap 'rm -rf -- "$build_tmp"' EXIT
export YAKRI_FLUTTER_DEFINES="$build_tmp/flutter-defines.json"
node <<'JS'
const fs = require("node:fs");
const url = process.env.VITE_SUPABASE_URL?.trim();
const key = process.env.VITE_SUPABASE_PUBLISHABLE_KEY?.trim();
let publicKey = Boolean(key?.startsWith("sb_publishable_"));
if (!publicKey && key?.split(".").length === 3) {
  try {
    publicKey = JSON.parse(Buffer.from(key.split(".")[1], "base64url")).role === "anon";
  } catch { /* Reject a malformed legacy key below. */ }
}
const endpoint = URL.canParse(url || "") ? new URL(url) : null;
if (!endpoint || endpoint.protocol !== "https:" ||
    !/^[a-z0-9]+\.supabase\.co$/.test(endpoint.hostname) ||
    endpoint.username || endpoint.password || endpoint.pathname !== "/" ||
    endpoint.search || endpoint.hash || !publicKey) {
  process.exitCode = 1;
  console.error("Render requires the HTTPS Supabase project URL and a public client key.");
} else {
  fs.writeFileSync(process.env.YAKRI_FLUTTER_DEFINES, JSON.stringify({
    SUPABASE_URL: endpoint.origin, SUPABASE_PUBLISHABLE_KEY: key,
  }), { mode: 0o600 });
}
JS

if [[ -z "${FLUTTER_BIN:-}" ]]; then
  flutter_version="3.50.1"
  flutter_dir="${XDG_CACHE_HOME:-$build_tmp}/yakri-flutter-$flutter_version"
  if [[ ! -x "$flutter_dir/bin/flutter" ]]; then
    mkdir -p "$(dirname -- "$flutter_dir")"
    git clone --depth 1 --branch "$flutter_version" https://github.com/flutter/flutter.git "$flutter_dir"
  fi
  FLUTTER_BIN="$flutter_dir/bin/flutter"
fi
export CI=true
cd "$repo_root/apps/pharmacy_portal"
npm ci
npm run presentation:assets
cd "$repo_root/apps/patient_app"
"$FLUTTER_BIN" pub get
"$FLUTTER_BIN" build web --no-pub --no-wasm-dry-run --base-href /live-app/ \
  --dart-define-from-file "$YAKRI_FLUTTER_DEFINES" --dart-define YAKRI_DEMO_MODE=true \
  --output "$build_tmp/live-app"
"$FLUTTER_BIN" build web --no-pub --no-wasm-dry-run --base-href /live-terminal/ \
  --target tool/payment_terminal_showcase.dart --dart-define-from-file "$YAKRI_FLUTTER_DEFINES" \
  --dart-define YAKRI_COUNTER_LIVE_ACCESS=true --output "$build_tmp/live-terminal"

"$FLUTTER_BIN" build web --no-pub --no-wasm-dry-run --base-href /synthetic/ \
  --target tool/synthetic_inquiry_showcase.dart --output "$build_tmp/synthetic"

cd "$repo_root/apps/pharmacy_portal"
VITE_YAKRI_FLUTTER_PREVIEWS=true npm run build
cp -R "$build_tmp/live-app" "$build_tmp/live-terminal" "$build_tmp/synthetic" dist/
