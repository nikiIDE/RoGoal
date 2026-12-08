// The little presence on the home and standby screens: a sphere of dots.
// GSAP only moves numbers in `state`; draw() turns them into pixels.
const COUNT = 520;
const FRAME_MS = 1000 / 30; // it's background art, 30fps is plenty
const MOODS = {
  idle: { energy: 0, heat: 0.1, spin: 0.16 },
  busy: { energy: 1, heat: 0.8, spin: 1.1 },
  linked: { energy: 0.12, heat: 0.45, spin: 0.26 },
};

function buildSphere() {
  return Array.from({ length: COUNT }, (_, index) => {
    const y = 1 - (index / (COUNT - 1)) * 2;
    const radius = Math.sqrt(1 - y * y);
    const theta = index * Math.PI * (3 - Math.sqrt(5));
    return {
      x: Math.cos(theta) * radius, y, z: Math.sin(theta) * radius,
      fromX: Math.random() * 4 - 2, fromY: Math.random() * 4 - 2,
      rank: (index * 37 % COUNT) / COUNT, // decides who turns red first
    };
  });
}

export function mountOrb(canvas, isStill) {
  const context = canvas?.getContext('2d');
  if (!context) return { setMood() {}, dispose() {} };

  const gsap = window.gsap;
  const dots = buildSphere();
  const state = { form: 1, tilt: 0, ...MOODS.idle };
  let angle = 0;
  let clock = 0;
  let pending = 0;
  let size = 0;
  let mood = 'idle';
  let drawnStill = '';

  function draw() {
    const width = canvas.clientWidth;
    if (!width) return;
    const ratio = Math.min(window.devicePixelRatio || 1, 2);
    if (size !== width || canvas.width !== Math.round(width * ratio)) {
      size = width;
      canvas.width = canvas.height = Math.round(width * ratio);
    }
    context.setTransform(ratio, 0, 0, ratio, 0, 0);
    context.clearRect(0, 0, size, size);

    const style = getComputedStyle(canvas);
    const ink = style.getPropertyValue('--text').trim() || '#ddd';
    const accent = style.getPropertyValue('--accent').trim() || '#c8283f';
    const cos = Math.cos(angle);
    const sin = Math.sin(angle);

    for (let index = 0; index < dots.length; index++) {
      const dot = dots[index];
      const x = dot.x * cos - dot.z * sin;
      const z = dot.x * sin + dot.z * cos;
      const scale = size * 0.39 * (1 + Math.sin(clock * 2.4 + index) * (0.012 + state.energy * 0.11));
      const px = size / 2 + (dot.fromX + (x - dot.fromX) * state.form) * scale;
      const py = size / 2 + (dot.fromY + (dot.y + z * state.tilt - dot.fromY) * state.form) * scale;
      const depth = (z + 1) / 2;
      const dotSize = 0.5 + depth * 1.1;

      context.globalAlpha = (0.1 + depth * 0.72) * state.form;
      context.fillStyle = dot.rank < state.heat * 0.5 ? accent : ink;
      context.fillRect(px, py, dotSize, dotSize);
    }
  }

  function tick(_, deltaTime) {
    pending += deltaTime;
    if (pending < FRAME_MS) return;
    const seconds = Math.min(pending, 100) / 1000;
    pending = 0;
    if (document.hidden || !canvas.clientWidth) return;

    if (isStill()) {
      // One calm frame, redrawn only if something visible changed.
      const key = `${canvas.clientWidth}|${document.body.dataset.theme}|${mood}`;
      if (key === drawnStill) return;
      drawnStill = key;
      Object.assign(state, MOODS[mood], { form: 1, energy: 0, tilt: 0 });
    } else {
      drawnStill = '';
      clock += seconds;
      angle += seconds * state.spin;
    }
    draw();
  }

  function setMood(next) {
    if (next === mood || !MOODS[next]) return;
    mood = next;
    if (gsap && !isStill()) gsap.to(state, { ...MOODS[next], duration: 1.1, ease: 'power2.inOut', overwrite: 'auto' });
    else Object.assign(state, MOODS[next]);
  }

  // Without GSAP (or in a stripped test page) we still show a still frame.
  if (!gsap) {
    draw();
    return { setMood, dispose() {} };
  }

  const look = gsap.quickTo(state, 'tilt', { duration: 1.4, ease: 'power3' });
  const onPointer = (event) => {
    if (!isStill() && canvas.clientWidth) look((event.clientY / window.innerHeight - 0.5) * 0.45);
  };
  window.addEventListener('pointermove', onPointer, { passive: true });
  if (!isStill()) gsap.fromTo(state, { form: 0 }, { form: 1, duration: 1.8, ease: 'expo.inOut' });
  gsap.ticker.add(tick);

  return {
    setMood,
    dispose() {
      gsap.ticker.remove(tick);
      gsap.killTweensOf(state);
      window.removeEventListener('pointermove', onPointer);
    },
  };
}
