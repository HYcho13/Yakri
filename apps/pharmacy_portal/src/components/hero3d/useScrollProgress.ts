import { useEffect, useRef, useState } from 'react';

/**
 * 대상 요소가 화면을 지나가는 동안의 진행도(0~1)를 읽는다.
 *
 * 스크롤을 가로채지 않는다. 페이지는 평소대로 움직이고 우리는 위치만 관찰한다.
 * (스크롤 하이재킹은 Awwwards 심사의 유저빌리티 항목에서 감점 요인이다.)
 */
export function useScrollProgress<T extends HTMLElement>(enabled: boolean) {
  const ref = useRef<T>(null);
  const progress = useRef(0);
  const [visible, setVisible] = useState(false);

  useEffect(() => {
    if (!enabled) return;
    const node = ref.current;
    if (!node) return;

    let frame = 0;
    const measure = () => {
      frame = 0;
      const rect = node.getBoundingClientRect();
      const span = rect.height + window.innerHeight;
      const passed = window.innerHeight - rect.top;
      progress.current = Math.min(1, Math.max(0, passed / span));
    };
    const onScroll = () => {
      if (frame) return;
      frame = window.requestAnimationFrame(measure);
    };

    measure();
    window.addEventListener('scroll', onScroll, { passive: true });
    window.addEventListener('resize', onScroll);

    // 화면 밖일 때는 렌더 루프를 멈춰 배터리와 CPU를 아낀다.
    const observer = new IntersectionObserver(
      ([entry]) => setVisible(entry.isIntersecting),
      { rootMargin: '120px' },
    );
    observer.observe(node);

    return () => {
      if (frame) window.cancelAnimationFrame(frame);
      window.removeEventListener('scroll', onScroll);
      window.removeEventListener('resize', onScroll);
      observer.disconnect();
    };
  }, [enabled]);

  return { ref, progress, visible };
}
