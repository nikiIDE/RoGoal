// Small touches that make the home screen answer back.
export function greetingFor(state, hour) {
  if (state === 'linked') return 'Studio is linked. What are we building?';
  if (state === 'busy') return 'One moment, I am reading your place.';
  const part = hour < 5 ? 'Still up?' : hour < 12 ? 'Good morning.' : hour < 18 ? 'Good afternoon.' : 'Good evening.';
  return `${part} I'm at your service.`;
}

export function mountButler(element, isStill) {
  let current = '';
  let typing;
  return {
    say(state) {
      const text = greetingFor(state, new Date().getHours());
      if (!element || text === current) return;
      current = text;
      typing?.kill();
      element.setAttribute('aria-label', text);
      if (!window.gsap || isStill()) {
        element.textContent = text;
        return;
      }
      const cursor = { length: 0 };
      typing = window.gsap.to(cursor, {
        length: text.length, duration: text.length * 0.028, ease: 'none', delay: 0.15,
        onUpdate: () => { element.textContent = text.slice(0, Math.round(cursor.length)); },
      });
    },
  };
}

// Cards lean toward the pointer, like panes of glass.
export function mountTilt(cards, isStill, degrees = 9) {
  const gsap = window.gsap;
  if (!gsap) return;
  for (const card of cards) {
    gsap.set(card, { transformPerspective: 700 });
    const tiltX = gsap.quickTo(card, 'rotationX', { duration: 0.5, ease: 'power3' });
    const tiltY = gsap.quickTo(card, 'rotationY', { duration: 0.5, ease: 'power3' });
    card.addEventListener('pointermove', (event) => {
      if (isStill()) return;
      const box = card.getBoundingClientRect();
      tiltY(((event.clientX - box.left) / box.width - 0.5) * degrees * 2);
      tiltX((0.5 - (event.clientY - box.top) / box.height) * degrees * 2);
    });
    card.addEventListener('pointerleave', () => { tiltX(0); tiltY(0); });
  }
}
