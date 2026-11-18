import { readFile, writeFile } from "node:fs/promises";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { createHash } from "node:crypto";
import { stripTypeScriptTypes } from "node:module";
import { createWorker, PSM } from "tesseract.js";
const app = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const data = resolve(
  process.argv[2] ?? join(app, "../../data/samples/printed_inventory_20261117"),
);
// Compile the actual pure parser under test; substitute only its CSV header import.
const parserSource = (await readFile(
  join(app, "src/features/inventory/printedInventory.ts"),
  "utf8",
)).replace(
  /import\s*\{\s*inventoryCsvHeader\s*\}\s*from\s*"\.\/inventoryRepository";/,
  'const inventoryCsvHeader = "약품코드,약품명,재고수량,단위,재고기준시각";',
);
const js = stripTypeScriptTypes(parserSource);
const { parsePrintedInventoryText, confirmedPrintedInventoryCsv } =
  await import(
    `data:text/javascript;base64,${Buffer.from(js).toString("base64")}`
  );
const worker = await createWorker(["kor", "eng"], 1, {
  langPath: join(app, "public/ocr"),
  cacheMethod: "none",
});
const output = {
  evaluated_at: new Date().toISOString(),
  engine:
    "tesseract.js 7.0.0 / core7.0.0 / kor+eng best_int (Node worker, same model and parameters as browser, browser execution separate)",
  scope:
    "Two controlled rendered images; not real pharmacy OCR accuracy or model training",
  files: [],
};
const publicRows = JSON.parse(
  await readFile(join(data, "public_table.json"), "utf8"),
);
const expectedSynthetic = [{
  product_code: "QA-PRINT-001",
  display_name: "Synthetic stock item A",
  quantity: "12",
  unit: "tablets",
  as_of: "",
}, {
  product_code: "QA-PRINT-002",
  display_name: "Synthetic stock item B",
  quantity: "0",
  unit: "capsules",
  as_of: "",
}];
try {
  await worker.setParameters({
    tessedit_pageseg_mode: PSM.AUTO,
    preserve_interword_spaces: "1",
  });
  for (
    const filename of ["public_template_print.png", "synthetic_stock_print.png"]
  ) {
    const image = await readFile(join(data, filename));
    const started = performance.now();
    const result = await worker.recognize(image);
    const text = result.data.text;
    await writeFile(join(data, filename.replace(".png", ".ocr.txt")), text);
    const drafts = parsePrintedInventoryText(text);
    let commitReady = false;
    try {
      confirmedPrintedInventoryCsv(drafts);
      commitReady = true;
    } catch {}
    const normalize = (value) =>
      value.replace(/\s+/g, " ").trim().toLowerCase();
    const expectedTokens = filename.startsWith("public")
      ? publicRows.slice(1).flat()
      : expectedSynthetic.flatMap(
        (row) => [row.product_code, row.display_name, row.quantity, row.unit],
      );
    const normalized = normalize(text);
    const tokens = expectedTokens.map((token) => ({
      token,
      found: normalized.includes(normalize(token)),
    }));
    output.files.push({
      filename,
      image_sha256: createHash("sha256").update(image).digest("hex"),
      elapsed_ms: Math.round(performance.now() - started),
      expected_cell_tokens: tokens.length,
      recovered_cell_tokens: tokens.filter((row) => row.found).length,
      token_checks: tokens,
      draft_rows: drafts,
      draft_count: drafts.length,
      commit_ready_without_review: commitReady,
      synthetic_expected_match: filename.startsWith("synthetic")
        ? JSON.stringify(drafts) === JSON.stringify(expectedSynthetic)
        : null,
    });
  }
} finally {
  await worker.terminate();
}
await writeFile(
  join(data, "web_ocr_metrics.json"),
  JSON.stringify(output, null, 2) + "\n",
);
for (const row of output.files) {
  console.log(
    `${row.filename}: cell strings ${row.recovered_cell_tokens}/${row.expected_cell_tokens}, draft rows ${row.draft_count}, commit-ready ${row.commit_ready_without_review}, synthetic match ${row.synthetic_expected_match}`,
  );
}
if (
  output.files.some((row) => row.commit_ready_without_review) ||
  output.files.find((row) => row.filename.startsWith("synthetic"))
      ?.synthetic_expected_match !== true
) process.exitCode = 1;
