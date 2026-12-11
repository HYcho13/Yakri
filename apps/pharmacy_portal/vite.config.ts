import { defineConfig } from "vite";
import react from "@vitejs/plugin-react";
import { fileURLToPath } from "node:url";

export default defineConfig({
  plugins: [react()],
  server: {
    port: 4173,
    fs: { allow: [fileURLToPath(new URL(".", import.meta.url)), fileURLToPath(new URL("../patient_app/assets/data/", import.meta.url)),
      // Public synthetic CSV fixtures only; do not expose the repository root.
      fileURLToPath(new URL("../../data/samples/generated/database_sample_v2_20261117/", import.meta.url)),
    ] },
  },
  // 테마 테스트가 global.css 원문을 ?raw로 읽는다. 기본값(css:false)은 빈 문자열로 스텁한다.
  test: { css: true },
});
