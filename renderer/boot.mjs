// Opening sequence: the globe assembles, says hello, then the screen folds open.
const FAILSAFE_MS = 7000; // never trap the user if frames stop (hidden window)

export function playBoot({ root, mountOrb, isStill, enabled, onReveal }) {
  const gsap = window.gsap;
  if (!root) return;
  if (!enabled || !gsap || isStill()) {
    root.remove();
    return;
  }

  const core = root.querySelector('.boot-core');
  const line = root.querySelector('#bootLine');
  const listeners = new AbortController();
  root.hidden = false;
  const orb = mountOrb(root.querySelector('canvas'), isStill, { count: 900 });
  orb.setMood('busy');

  const say = (text) => {
    line.textContent = text;
    gsap.fromTo(line, { opacity: 0, rotationX: -80, y: 8 }, { opacity: 1, rotationX: 0, y: 0, duration: 0.45, ease: 'back.out(1.6)' });
  };

  let done = false;
  const finish = () => {
    if (done) return;
    done = true;
    clearTimeout(failsafe);
    timeline.kill();
    listeners.abort();
    orb.dispose();
    root.remove();
  };

  const timeline = gsap.timeline({ onComplete: finish })
    .fromTo(core, { opacity: 0, scale: 0.6 }, { opacity: 1, scale: 1, duration: 1, ease: 'expo.out' }, 0)
    .call(say, ['Waking up'], 0.1)
    .call(say, ['Reading your workspace'], 0.95)
    .call(() => { orb.setMood('linked'); say('At your service.'); line.classList.add('ready'); }, [], 1.8)
    .to(core, { opacity: 0, scale: 1.6, duration: 0.5, ease: 'power3.in' }, 2.7)
    .call(onReveal, [], 3)
    .to(root.querySelector('.boot-top'), { rotationX: 90, duration: 0.8, ease: 'power4.inOut' }, 3)
    .to(root.querySelector('.boot-bottom'), { rotationX: -90, duration: 0.8, ease: 'power4.inOut' }, 3);
  const failsafe = setTimeout(finish, FAILSAFE_MS);

  // any click or key fast-forwards instead of cutting
  const hurry = (event) => {
    event.preventDefault();
    event.stopPropagation();
    timeline.timeScale(7);
  };
  root.addEventListener('pointerdown', hurry, { signal: listeners.signal });
  window.addEventListener('keydown', hurry, { capture: true, signal: listeners.signal });
}
