import { describe, expect, it } from "vitest";
// Node 타입 없이 실제 CSS 원문을 읽는다.
import css from "./global.css?raw";

/** :root 또는 다크 블록에서 토큰 맵을 뽑는다. */
function tokensFrom(block: string): Record<string, string> {
  const out: Record<string, string> = {};
  for (const [, name, value] of block.matchAll(/(--[a-z-]+):\s*([^;]+);/g)) {
    out[name] = value.trim();
  }
  return out;
}

const rootBlock = css.slice(
  css.indexOf(":root {"),
  css.indexOf("}", css.indexOf(":root {")),
);
const darkStart = css.indexOf(':root[data-theme="dark"] {');
const darkBlock = css.slice(darkStart, css.indexOf("\n}", darkStart));

const light = tokensFrom(rootBlock);
const dark = tokensFrom(darkBlock);

function channel(v: number): number {
  const c = v / 255;
  return c <= 0.03928 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4;
}

function luminance(hex: string): number {
  const h = hex.replace("#", "");
  const full = h.length === 3 ? [...h].map((c) => c + c).join("") : h;
  const r = parseInt(full.slice(0, 2), 16);
  const g = parseInt(full.slice(2, 4), 16);
  const b = parseInt(full.slice(4, 6), 16);
  return 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b);
}

function contrast(a: string, b: string): number {
  const la = luminance(a);
  const lb = luminance(b);
  return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05);
}

describe("테마 토큰", () => {
  it("다크 블록이 존재하고 color-scheme을 선언한다", () => {
    expect(darkStart).toBeGreaterThan(-1);
    expect(rootBlock).toContain("color-scheme: light dark");
  });

  it("다크가 재정의하는 모든 키는 라이트에도 있다", () => {
    // 한쪽에만 있는 역할이 생기면 그 화면은 한 모드에서 색이 빈다.
    const missing = Object.keys(dark).filter((key) => !(key in light));
    expect(missing).toEqual([]);
  });

  it("역할 토큰은 라이트와 다크 값이 서로 다르다", () => {
    for (const key of Object.keys(dark)) {
      expect(light[key], `${key}가 두 모드에서 같다`).not.toBe(dark[key]);
    }
  });

  it("브랜드 색조는 다크에서 재정의되지 않는다", () => {
    for (const brand of [
      "--navy",
      "--mint",
      "--teal",
      "--cyan",
      "--header-navy",
      "--on-band",
    ]) {
      expect(dark[brand], `${brand}는 밝기와 무관해야 한다`).toBeUndefined();
    }
  });

  it.each([
    ["--text-primary", "--canvas"],
    ["--text-primary", "--surface"],
    ["--muted", "--canvas"],
    ["--muted", "--surface"],
  ])("다크에서 %s가 %s 위에서 AA 대비를 넘는다", (fg, bg) => {
    expect(contrast(dark[fg], dark[bg])).toBeGreaterThan(4.5);
  });

  it.each([
    ["--success"],
    ["--warning"],
    ["--danger"],
    ["--accent"],
    ["--accent-text"],
    ["--info-text"],
  ])("다크에서 %s가 표면 위에서 AA 대비를 넘는다", (token) => {
    expect(contrast(dark[token], dark["--surface"])).toBeGreaterThan(4.5);
  });

  it("라이트의 작은 글자와 강조 글자가 흰 표면에서 AA 대비를 넘는다", () => {
    expect(contrast(light["--text-faint"], light["--surface"])).toBeGreaterThan(
      4.5,
    );
    expect(
      contrast(light["--accent-text"], light["--surface"]),
    ).toBeGreaterThan(4.5);
  });

  it("흰 글자를 쓰는 진한 채움은 두 모드 모두 대비를 지킨다", () => {
    // .replySuccess / .dangerButton 은 흰 글자를 쓰므로 배경이 충분히 어두워야 한다.
    for (const mode of [light, dark]) {
      expect(contrast("#ffffff", mode["--success-solid"])).toBeGreaterThan(4.5);
      expect(contrast("#ffffff", mode["--danger-solid"])).toBeGreaterThan(4.5);
    }
  });

  it("항상 어두운 브랜드 띠 위 글자가 두 모드에서 읽힌다", () => {
    for (const mode of [light, dark]) {
      expect(contrast(light["--on-band"], mode["--band"])).toBeGreaterThan(4.5);
      expect(
        contrast(light["--on-band-muted"], mode["--band"]),
      ).toBeGreaterThan(4.5);
      expect(
        contrast(light["--on-band-accent"], mode["--band"]),
      ).toBeGreaterThan(4.5);
    }
  });

  it("본문 코드에 하드코딩 색이 남지 않는다", () => {
    const body = css.slice(css.indexOf("* { box-sizing"));
    const hex = [...body.matchAll(/#[0-9a-fA-F]{3,8}\b/g)].map((m) =>
      m[0].toLowerCase(),
    );
    // 마스크 그라디언트의 #000은 색이 아니라 불투명도 스톱이다.
    expect(hex.filter((h) => h !== "#000")).toEqual([]);
  });

  // 라이트는 면끼리 14:1로 구조를 만든다. 다크는 그만큼 벌릴 수 없으니
  // 최소한의 사다리와 또렷한 테두리로 같은 역할을 대신해야 한다.
  it("다크에서 면 사다리가 구별 가능하다", () => {
    expect(contrast(dark["--canvas"], dark["--surface"])).toBeGreaterThan(1.2);
    expect(contrast(dark["--surface"], dark["--band"])).toBeGreaterThan(1.4);
    expect(contrast(dark["--canvas"], dark["--band"])).toBeGreaterThan(1.7);
  });

  it("다크에서 테두리가 표면 위에 보인다", () => {
    // 면 대비가 약한 만큼 테두리가 카드 경계를 대신 그린다.
    expect(contrast(dark["--border"], dark["--surface"])).toBeGreaterThan(1.8);
  });

  it("소프트 배경 위에서도 해당 계열 글자가 읽힌다", () => {
    for (const [fg, bg] of [
      ["--success", "--surface-success"],
      ["--warning", "--surface-warning"],
      ["--danger", "--surface-danger"],
      ["--info-text", "--surface-info"],
      ["--accent-text", "--surface-accent"],
    ]) {
      expect(contrast(dark[fg], dark[bg]), `${fg} on ${bg}`).toBeGreaterThan(
        4.5,
      );
    }
  });

  it("항상 어두운 띠 위 글자는 띠가 밝아져도 대비를 지킨다", () => {
    expect(contrast(light["--on-band-muted"], dark["--band"])).toBeGreaterThan(
      4.5,
    );
    expect(contrast(light["--on-band-accent"], dark["--band"])).toBeGreaterThan(
      4.5,
    );
  });

  it("모서리 둥글기 토큰이 앱과 같은 값이다", () => {
    // apps/patient_app/lib/ui/core/theme/yakri_radius.dart 와 1:1로 맞춘다.
    expect(light["--r-sm"]).toBe("8px");
    expect(light["--r-md"]).toBe("14px");
    expect(light["--r-lg"]).toBe("20px");
    expect(light["--r-xl"]).toBe("24px");
    expect(light["--r-pill"]).toBe("999px");
  });

  it("본문에 스케일 밖 둥글기가 섞이지 않는다", () => {
    // 9, 10, 12, 16, 18, 22, 28 같은 값이 다시 늘면 화면이 미묘하게 어긋난다.
    const body = css.slice(css.indexOf("* { box-sizing"));
    const stray = [...body.matchAll(/border-radius:\s*(\d+)px/g)]
      .map((m) => Number(m[1]))
      // 44px는 기기 목업 외곽, 2px는 2px 선의 끝단 처리라 컴포넌트 스케일이 아니다.
      .filter((v) => v !== 44 && v !== 2);
    expect(stray).toEqual([]);
  });
});
