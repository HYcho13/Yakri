// @vitest-environment jsdom

import { cleanup, render, screen, waitFor } from '@testing-library/react';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { Hero3D } from './Hero3D';

// 3D 청크는 테스트에서 불러오지 않는다. 폴백 판단 로직만 검증한다.
vi.mock('./NeighborhoodScene', () => ({
  default: () => <div data-testid="scene" />,
}));

function stubMatchMedia(matches: Record<string, boolean>) {
  vi.stubGlobal(
    'matchMedia',
    (query: string) =>
      ({
        matches: matches[query] ?? false,
        media: query,
        addEventListener: () => {},
        removeEventListener: () => {},
      }) as unknown as MediaQueryList,
  );
}

function stubWebGL(supported: boolean) {
  vi.spyOn(HTMLCanvasElement.prototype, 'getContext').mockImplementation(
    () => (supported ? ({} as RenderingContext) : null),
  );
  vi.stubGlobal('WebGLRenderingContext', supported ? function () {} : undefined);
}

const REDUCED = '(prefers-reduced-motion: reduce)';
const NARROW = '(max-width: 900px)';

beforeEach(() => {
  vi.stubGlobal('IntersectionObserver', class {
    constructor(private callback: IntersectionObserverCallback) {}
    observe(target: Element) {
      this.callback(
        [{ isIntersecting: true, target } as IntersectionObserverEntry],
        this as unknown as IntersectionObserver,
      );
    }
    disconnect() {}
  });
});

afterEach(() => {
  cleanup();
  vi.restoreAllMocks();
  vi.unstubAllGlobals();
});

describe('Hero3D', () => {
  it('모션 감소 설정이면 3D를 띄우지 않고 폴백을 보여준다', async () => {
    stubMatchMedia({ [REDUCED]: true, [NARROW]: false });
    stubWebGL(true);
    render(<Hero3D fallback={<div data-testid="fallback" />} />);

    await waitFor(() => expect(screen.getByTestId('fallback')).toBeTruthy());
    expect(screen.queryByTestId('scene')).toBeNull();
  });

  it('WebGL을 못 쓰면 폴백을 보여준다', async () => {
    stubMatchMedia({ [REDUCED]: false, [NARROW]: false });
    stubWebGL(false);
    render(<Hero3D fallback={<div data-testid="fallback" />} />);

    await waitFor(() => expect(screen.getByTestId('fallback')).toBeTruthy());
    expect(screen.queryByTestId('scene')).toBeNull();
  });

  it('조건이 맞으면 3D 씬과 대체 텍스트를 함께 둔다', async () => {
    stubMatchMedia({ [REDUCED]: false, [NARROW]: false });
    stubWebGL(true);
    render(<Hero3D fallback={<div data-testid="fallback" />} />);

    // 캔버스는 스크린리더가 읽지 못하므로 설명 문장이 DOM에 남아야 한다.
    await waitFor(() => expect(screen.getByText(/장식용 3차원 그림/)).toBeTruthy());
    await waitFor(() => expect(screen.getByTestId('scene')).toBeTruthy());
    expect(screen.queryByTestId('fallback')).toBeNull();
  });
});
