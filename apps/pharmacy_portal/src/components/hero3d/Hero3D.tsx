import { LocalizedContent } from "../../features/localization/LocalizedContent";
import { lazy, Suspense, useEffect, useState, type ReactNode } from "react";
import { useScrollProgress } from "./useScrollProgress";

// 소개 탭에서만 쓰는 무거운 코드다. 다른 탭의 초기 번들에 들어가면 안 된다.
const NeighborhoodScene = lazy(() => import("./NeighborhoodScene"));

/** WebGL을 실제로 만들 수 있는지 확인한다. 지원 여부는 기기마다 다르다. */
function canUseWebGL(): boolean {
  try {
    const canvas = document.createElement("canvas");
    return Boolean(
      window.WebGLRenderingContext &&
      (canvas.getContext("webgl2") || canvas.getContext("webgl")),
    );
  } catch {
    return false;
  }
}

/**
 * 히어로 3D 씬. 못 돌리거나 돌리면 안 되는 상황에서는 [fallback]을 그대로 보여준다.
 *
 * - 모션 감소 설정: 3D를 아예 띄우지 않는다
 * - WebGL 미지원: 폴백
 * - 좁은 화면: 저품질 모드로 낮춰서 띄운다
 */
export function Hero3D({ fallback }: { fallback: ReactNode }) {
  const [mode, setMode] = useState<"pending" | "fallback" | "high" | "low">(
    "pending",
  );
  const { ref, progress, visible } = useScrollProgress<HTMLDivElement>(
    mode === "high" || mode === "low",
  );
  const [fogColor, setFogColor] = useState("#080e17");

  useEffect(() => {
    const reduced = window.matchMedia("(prefers-reduced-motion: reduce)");
    const narrow = window.matchMedia("(max-width: 900px)");

    const decide = () => {
      // 안개 색은 실제 페이지 배경 토큰에서 읽어 라이트/다크 어느 쪽에도 맞춘다.
      const canvasToken = getComputedStyle(document.documentElement)
        .getPropertyValue("--canvas")
        .trim();
      if (canvasToken) setFogColor(canvasToken);
      if (reduced.matches || !canUseWebGL()) {
        setMode("fallback");
        return;
      }
      setMode(narrow.matches ? "low" : "high");
    };

    decide();
    reduced.addEventListener("change", decide);
    narrow.addEventListener("change", decide);
    return () => {
      reduced.removeEventListener("change", decide);
      narrow.removeEventListener("change", decide);
    };
  }, []);

  if (mode === "pending" || mode === "fallback") {
    return <LocalizedContent>{<>{fallback}</>}</LocalizedContent>;
  }

  return (
    <LocalizedContent>
      {
        <div className="hero3d" ref={ref}>
          {/* 화면 밖이면 캔버스를 내려 CPU와 배터리를 아낀다. */}
          {visible && (
            <Suspense fallback={fallback}>
              <NeighborhoodScene
                progress={progress}
                quality={mode}
                fogColor={fogColor}
              />
            </Suspense>
          )}
          <p className="srOnly">
            처방전을 확인하고, 주변 약국에 조제 가능 여부를 문의하고, 약국이
            직접 응답하면 환자가 방문할 곳을 고르는 과정을 보여주는 장식용 3차원
            그림입니다.
          </p>
        </div>
      }
    </LocalizedContent>
  );
}
