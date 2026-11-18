import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

export default defineConfig({
  plugins: [react()],
  server: {
    port: 4173,
    fs: { allow: [new URL('.', import.meta.url).pathname, new URL('../patient_app/assets/data/', import.meta.url).pathname,
      // Public synthetic CSV fixtures only; do not expose the repository root.
      new URL('../../data/samples/generated/database_sample_v2_20261117/', import.meta.url).pathname,
    ] },
  },
  // 테마 테스트가 global.css 원문을 ?raw로 읽는다. 기본값(css:false)은 빈 문자열로 스텁한다.
  test: { css: true },
});
