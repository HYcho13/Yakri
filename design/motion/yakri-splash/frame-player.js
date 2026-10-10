// Actual Flutter frames: 13 columns × 7 rows, 60 fps, 0–1500 ms.
// No video decoder or per-video clocks: every canvas uses one shared timeline.
(() => {
  const surfaces = [...document.querySelectorAll('canvas[data-atlas]')];
  const play = document.querySelector('#play');
  const pause = document.querySelector('#pause');
  const seek = document.querySelector('#seek');
  const clock = document.querySelector('#clock');
  const speed = document.querySelector('#speed');
  const status = document.querySelector('#player-status');
  const still = document.querySelector('#still');
  let ready = false, running = false, time = 1050, last = 0, raf = 0;
  const images = [];
  const say = value => { if (status) status.textContent = value; };
  const stop = () => { running = false; cancelAnimationFrame(raf); };
  function draw(value) {
    time = Math.max(0, Math.min(1500, value));
    const frame = Math.min(90, Math.round(time * 60 / 1000));
    surfaces.forEach((surface, index) => {
      if (!images[index]) return;
      surface.getContext('2d').drawImage(
        images[index], (frame % 13) * 260, Math.floor(frame / 13) * 563,
        260, 563, 0, 0, surface.width, surface.height,
      );
      surface.dataset.frame = String(frame);
    });
    seek.value = String(Math.round(time));
    clock.value = Math.round(time) + ' / 1500 ms';
  }
  function tick(now) {
    if (!running) return;
    const elapsed = (now - last) * Number(speed.value);
    last = now;
    draw(time + elapsed);
    if (time >= 1500) {
      stop();
      // The app fades out. A review page has no destination screen, so leave
      // the completed brand visible instead of ending on an empty canvas.
      draw(1050);
      say('재생 완료 · 비교를 위해 완성 프레임으로 돌아왔어요.');
    } else raf = requestAnimationFrame(tick);
  }
  play.disabled = true;
  seek.disabled = true;
  say('실제 Flutter 프레임을 불러오는 중…');
  Promise.all(surfaces.map((surface, index) => new Promise((resolve, reject) => {
    const image = new Image();
    image.onload = () => {
      if (image.naturalWidth !== 3380 || image.naturalHeight !== 3941) {
        reject(new Error('Invalid frame atlas'));
        return;
      }
      images[index] = image;
      // Do not leave a failed sibling blank if other images loaded correctly.
      draw(time);
      resolve();
    };
    image.onerror = () => reject(new Error('Frame load failed'));
    image.src = surface.dataset.atlas;
  }))).then(() => {
    ready = true;
    play.disabled = false;
    seek.disabled = false;
    draw(1050);
    say('준비 완료 · 프레임 직접 재생');
  }).catch(() => {
    say('프레임을 불러오지 못했어요. 페이지를 새로고침해 주세요.');
  });
  play.onclick = () => {
    if (!ready) return;
    stop();
    draw(0);
    running = true;
    last = performance.now();
    say('재생 중');
    raf = requestAnimationFrame(tick);
  };
  pause.onclick = () => { stop(); say('일시정지'); };
  seek.oninput = () => {
    stop();
    draw(Number(seek.value));
    say('선택한 프레임');
  };
  if (still) still.onclick = () => { stop(); draw(1050); say('완성 프레임'); };
  document.addEventListener('visibilitychange', () => {
    if (document.hidden && running) { stop(); say('일시정지'); }
  });
  window.addEventListener('pagehide', stop);
})();
