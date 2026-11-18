import { copyFile, mkdir, readdir, writeFile } from "node:fs/promises";
import { createRequire } from "node:module";
import { dirname, join } from "node:path";
const require = createRequire(import.meta.url);
const output = new URL("../public/ocr/", import.meta.url);
await mkdir(output, { recursive: true });
const tesseract = dirname(require.resolve("tesseract.js/package.json"));
const core = dirname(require.resolve("tesseract.js-core/package.json"));
await copyFile(
  join(tesseract, "dist/worker.min.js"),
  new URL("worker.min.js", output),
);
await copyFile(
  join(tesseract, "LICENSE.md"),
  new URL("tesseract.LICENSE.txt", output),
);
await copyFile(
  join(tesseract, "dist/worker.min.js.LICENSE.txt"),
  new URL("worker.LICENSE.txt", output),
);
await copyFile(join(core, "LICENSE"), new URL("core.LICENSE.txt", output));
for (const name of await readdir(core)) {
  if (/\.wasm(?:\.js)?$/.test(name)) {
    await copyFile(join(core, name), new URL(name, output));
  }
}
for (const lang of ["kor", "eng"]) {
  const base = dirname(
    require.resolve(`@tesseract.js-data/${lang}/package.json`),
  );
  await copyFile(
    join(base, `4.0.0_best_int/${lang}.traineddata.gz`),
    new URL(`${lang}.traineddata.gz`, output),
  );
}
await writeFile(
  new URL("NOTICE.txt", output),
  "Browser-local inventory OCR. Tesseract.js 7.0.0 (Apache-2.0), tesseract.js-core 7.0.0 (Apache-2.0), official tessdata_best integer Korean/English models (Apache-2.0), distributed via @tesseract.js-data/* 1.0.0 (MIT package wrapper). Sources: https://github.com/naptha/tesseract.js https://github.com/naptha/tesseract.js-core https://github.com/tesseract-ocr/tessdata_best . No user images are sent to these hosts. Assets are hosted by YakRi and loaded on demand only.\n",
);
console.log(
  "Prepared same-origin Korean/English OCR assets (loaded on demand).",
);
