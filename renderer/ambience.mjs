// The globe: a 3D cloud of dots with two orbit rings.
// GSAP only moves numbers in `state`; draw() projects them onto the canvas.
const FRAME_MS = 1000 / 30; // background art, 30fps is plenty
const CAMERA = 4;
const MOODS = {
  idle: { energy: 0, heat: 0.12, spin: 0.2 },
  busy: { energy: 1, heat: 0.85, spin: 1.2 },
  linked: { energy: 0.14, heat: 0.5, spin: 0.34 },
};

const scatter = () => Math.random() * 4 - 2;

function buildGlobe(count) {
  return Array.from({ length: count }, (_, index) => {
    const y = 1 - (index / (count - 1)) * 2;
    const radius = Math.sqrt(1 - y * y);
    const theta = index * Math.PI * (3 - Math.sqrt(5));
    return {
      x: Math.cos(theta) * radius, y, z: Math.sin(theta) * radius,
      from: [scatter(), scatter(), scatter()],
      rank: (index * 37 % count) / count, // decides who turns red first
    };
  });
}

function buildRing(count, radius, lean, speed) {
  return Array.from({ length: count }, (_, index) => ({
    angle: (index / count) * Math.PI * 2, radius, lean, speed,
    fade: (index % (count / 3)) / (count / 3), // three comet-like tails
  }));
}

export function mountOrb(canvas, isStill, { count = 700, rings = true } = {}) {
  const context = canvas?.getContext('2d');
  if (!context) return { setMood() {}, dispose() {} };

  const gsap = window.gsap;
  const globe = buildGlobe(count);
  const orbit = rings ? [...buildRing(90, 1.28, 1.15, 0.55), ...buildRing(90, 1.36, -0.55, -0.35)] : [];
  const state = { form: 1, tiltX: 0.25, tiltY: 0, ...MOODS.idle };
  let angle = 0;
  let clock = 0;
  let pending = 0;
  let mood = 'idle';
  let drawnStill = '';
  let paletteKey = null;
  let ink = '#ddd';
  let accent = '#c8283f';

  function readPalette() {
    if (paletteKey === document.body.dataset.theme) return;
    paletteKey = document.body.dataset.theme;
    const style = getComputedStyle(canvas);
    ink = style.getPropertyValue('--text').trim() || ink;
    accent = style.getPropertyValue('--accent').trim() || accent;
  }

  function draw() {
    const size = canvas.clientWidth;
    if (!size) return;
    const ratio = Math.min(window.devicePixelRatio || 1, 2);
    const pixels = Math.round(size * ratio);
    if (canvas.width !== pixels) canvas.width = canvas.height = pixels;
    context.setTransform(ratio, 0, 0, ratio, 0, 0);
    context.clearRect(0, 0, size, size);
    readPalette();

    const radius = size * (rings ? 0.33 : 0.42);
    const cosY = Math.cos(angle + state.tiltY);
    const sinY = Math.sin(angle + state.tiltY);
    const cosX = Math.cos(state.tiltX);
    const sinX = Math.sin(state.tiltX);

    // tilt around X, then perspective divide
    const plot = (x, y, z, alpha, color, dot) => {
      const ty = y * cosX - z * sinX;
      const tz = y * sinX + z * cosX;
      const scale = CAMERA / (CAMERA - tz);
      const depth = (tz + 1.4) / 2.8;
      context.globalAlpha = Math.max(0, Math.min(1, alpha * (0.18 + depth) * state.form));
      context.fillStyle = color;
      const side = dot * scale;
      context.fillRect(size / 2 + x * radius * scale, size / 2 + ty * radius * scale, side, side);
    };

    const scan = Math.sin(clock * 0.9); // a slow red band sweeping pole to pole
    const unit = rings ? Math.max(1, size / 240) : 1;
    for (let index = 0; index < globe.length; index++) {
      const dot = globe[index];
      const swell = 1 + Math.sin(clock * 2.4 + index) * (0.012 + state.energy * 0.12);
      const x = (dot.x * cosY - dot.z * sinY) * swell;
      const z = (dot.x * sinY + dot.z * cosY) * swell;
      const mix = (target, axis) => dot.from[axis] + (target - dot.from[axis]) * state.form;
      const lit = dot.rank < state.heat * 0.35 || Math.abs(dot.y - scan) < 0.06;
      plot(mix(x, 0), mix(dot.y * swell, 1), mix(z, 2), 0.75, lit ? accent : ink, 1.15 * unit);
    }

    for (const point of orbit) {
      const turn = point.angle + clock * point.speed * (1 + state.energy * 2);
      const x = Math.cos(turn) * point.radius * state.form;
      const flat = Math.sin(turn) * point.radius * state.form;
      plot(x, flat * Math.sin(point.lean) * 0.55, flat * Math.cos(point.lean), 0.15 + point.fade, accent, unit * 1.35);
    }
  }

  function tick(_, deltaTime) {
    pending += deltaTime;
    if (pending < FRAME_MS) return;
    const seconds = Math.min(pending, 100) / 1000;
    pending = 0;
    if (document.hidden || !canvas.clientWidth) return;

    if (isStill()) {
      // one calm frame, redrawn only if something visible changed
      const key = `${canvas.clientWidth}|${document.body.dataset.theme}|${mood}`;
      if (key === drawnStill) return;
      drawnStill = key;
      Object.assign(state, MOODS[mood], { form: 1, energy: 0 });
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

  // without GSAP (stripped test page) a still frame is still shown
  if (!gsap) {
    draw();
    return { setMood, dispose() {} };
  }

  const lookX = gsap.quickTo(state, 'tiltX', { duration: 1.2, ease: 'power3' });
  const lookY = gsap.quickTo(state, 'tiltY', { duration: 1.2, ease: 'power3' });
  const onPointer = (event) => {
    if (isStill() || !canvas.clientWidth) return;
    lookY((event.clientX / window.innerWidth - 0.5) * 1.3);
    lookX(0.25 + (event.clientY / window.innerHeight - 0.5) * 0.8);
  };
  window.addEventListener('pointermove', onPointer, { passive: true });
  if (!isStill()) gsap.fromTo(state, { form: 0 }, { form: 1, duration: 1.9, ease: 'expo.inOut' });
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
