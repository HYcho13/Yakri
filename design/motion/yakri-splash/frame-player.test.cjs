const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const source = fs.readFileSync(__dirname + '/frame-player.js', 'utf8');

async function player(fail = false) {
  const elements = Object.fromEntries(
    ['play', 'pause', 'seek', 'clock', 'speed', 'player-status', 'still'].map(id => [id, {}]),
  );
  elements.speed.value = '1';
  const draws = [];
  const surfaces = Array.from({ length: 4 }, (_, i) => ({
    dataset: { atlas: 'frame-' + i }, width: 390, height: 844,
    getContext: () => ({ drawImage: (...args) => draws.push(args) }),
  }));
  let nextId = 0;
  const queue = new Map(), events = {};
  const document = {
    querySelector: selector => elements[selector.slice(1)],
    querySelectorAll: () => surfaces,
    addEventListener: (name, fn) => { events[name] = fn; },
    hidden: false,
  };
  class Image {
    naturalWidth = 3380;
    naturalHeight = 3941;
    set src(value) { queueMicrotask(() => fail ? this.onerror() : this.onload()); }
  }
  vm.runInNewContext(source, {
    document, Image, performance: { now: () => 0 },
    window: { addEventListener: () => {} },
    requestAnimationFrame: fn => { queue.set(++nextId, fn); return nextId; },
    cancelAnimationFrame: id => queue.delete(id),
  });
  await new Promise(resolve => setImmediate(resolve));
  return { elements, surfaces, draws, document, events, queue,
    tick: time => {
      const [id, fn] = queue.entries().next().value;
      queue.delete(id);
      fn(time);
    },
  };
}

test('loads actual frames, synchronizes all surfaces, seeks and restores visible end frame', async () => {
  const p = await player();
  assert.equal(p.elements.play.disabled, false);
  assert.ok(p.surfaces.every(s => s.dataset.frame === '63'));
  p.elements.play.onclick();
  p.tick(750);
  assert.ok(p.surfaces.every(s => s.dataset.frame === '45'));
  assert.equal(p.draws.at(-1)[1], (45 % 13) * 260);
  p.elements.pause.onclick();
  assert.equal(p.queue.size, 0);
  p.elements.seek.value = '650';
  p.elements.seek.oninput();
  assert.ok(p.surfaces.every(s => s.dataset.frame === '39'));
  p.elements.play.onclick();
  p.tick(1500);
  assert.equal(p.queue.size, 0);
  assert.ok(p.surfaces.every(s => s.dataset.frame === '63'));
  assert.match(p.elements['player-status'].textContent, /재생 완료/);
});

test('speed and background pause apply to the single shared clock', async () => {
  const p = await player();
  p.elements.speed.value = '.25';
  p.elements.play.onclick();
  p.tick(1000);
  assert.equal(p.elements.seek.value, '250');
  p.document.hidden = true;
  p.events.visibilitychange();
  assert.equal(p.queue.size, 0);
});

test('load failure keeps playback disabled and displays recovery text', async () => {
  const p = await player(true);
  assert.equal(p.elements.play.disabled, true);
  assert.equal(p.elements.seek.disabled, true);
  assert.match(p.elements['player-status'].textContent, /새로고침/);
});
