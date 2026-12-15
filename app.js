// News Wall: the day's AI and chip news as a wall of cards around the user.
// Flat mode: a CSS 3D ring in any browser (PICO browser window, desktop, phone).
// Immersive mode: WebXR (xr.js, three.js), loaded only when the user enters it.

const params = new URLSearchParams(location.search);
const DATA_URL = params.get('data') || 'data/cards.json';
const ASK_URL = params.get('ask') || 'api/ask';
export const PRESETS = ['Why does this matter?', 'Explain it in simple words', 'What should I watch for next?'];

const $ = (s) => document.querySelector(s);
const state = { data: null, cards: [], filter: 'all', rot: 0, open: null, xr: null };

// ---------- data ----------
/** "AI · Safety", or just "Chips" when the topic repeats the kind. */
export function tagOf(c) {
  const k = c.kind === 'chip' ? 'Chips' : 'AI';
  return !c.topic || c.topic.toLowerCase() === k.toLowerCase() ? k : `${k} · ${c.topic}`;
}

export function domainOf(url) {
  try { return new URL(url).hostname.replace(/^www\./, ''); } catch { return url; }
}

/** Column order: newest card in front (col 0), then right, left, right, left… */
export function layout(n, rows = 3) {
  const cols = Math.max(1, Math.ceil(n / rows));
  return Array.from({ length: n }, (_, i) => {
    const col = Math.floor(i / rows), row = i % rows;
    const side = col === 0 ? 0 : (col % 2 ? 1 : -1) * Math.ceil(col / 2);
    return { col, row, side, cols };
  });
}

async function loadData() {
  const res = await fetch(DATA_URL, { cache: 'no-cache' });
  if (!res.ok) throw new Error(`cards: HTTP ${res.status}`);
  const data = await res.json();
  if (!Array.isArray(data.cards) || data.cards.length === 0) throw new Error('cards: 0 cards in the data file');
  return data;
}

// ---------- flat wall ----------
const CARD_STEP_PX = 262, ROW_PX = 172, RADIUS_PX = 620;

function renderWall() {
  const ring = $('#ring');
  ring.textContent = '';
  const step = CARD_STEP_PX / RADIUS_PX; // radians per column
  layout(state.cards.length).forEach((pos, i) => {
    const c = state.cards[i];
    const el = document.createElement('button');
    el.className = `card ${c.kind}`;
    el.dataset.id = c.id;
    el.innerHTML = `<span class="tag"></span><h3></h3><span class="muted" style="font-size:12px;margin-top:auto"></span>`;
    el.querySelector('.tag').textContent = tagOf(c);
    el.querySelector('h3').textContent = c.headline;
    el.children[2].textContent = c.date;
    const a = pos.side * step * 180 / Math.PI;
    const y = (pos.row - 1) * ROW_PX;
    const tilt = (1 - pos.row) * 7;
    el.style.transform = `rotateY(${a}deg) translateZ(${-RADIUS_PX}px) translateY(${y}px) rotateX(${tilt}deg)`;
    el.addEventListener('click', () => openCard(c.id));
    ring.appendChild(el);
  });
  applyFilter();
  spin(0);
}

function spin(delta) {
  state.rot += delta;
  const maxDeg = (Math.ceil(state.cards.length / 6) * CARD_STEP_PX / RADIUS_PX) * 180 / Math.PI;
  state.rot = Math.max(-maxDeg, Math.min(maxDeg, state.rot));
  // Small windows (phone, short laptop screen): shrink the whole ring so 3 rows fit under the top bar.
  const fit = Math.min(1, (window.innerHeight - 150) / 640);
  $('#ring').style.transform = `scale(${fit}) translateZ(${RADIUS_PX - 200}px) rotateY(${state.rot}deg)`;
}

function applyFilter() {
  document.querySelectorAll('.card').forEach((el) => {
    const c = state.cards.find((x) => x.id === el.dataset.id);
    el.classList.toggle('dim', state.filter !== 'all' && c.kind !== state.filter);
  });
  document.querySelectorAll('.filters .chip').forEach((b) => b.classList.toggle('on', b.dataset.filter === state.filter));
}

function bindStage() {
  const stage = $('#stage');
  let x0 = null, moved = 0;
  stage.addEventListener('pointerdown', (e) => { x0 = e.clientX; moved = 0; });
  window.addEventListener('pointermove', (e) => {
    if (x0 === null) return;
    const dx = e.clientX - x0; x0 = e.clientX; moved += Math.abs(dx);
    if (moved > 4) stage.classList.add('dragging');
    spin(-dx * 0.12);
  });
  window.addEventListener('pointerup', () => { x0 = null; stage.classList.remove('dragging'); });
  // A drag must not open a card.
  stage.addEventListener('click', (e) => { if (moved > 6) { e.stopPropagation(); e.preventDefault(); } }, true);
  stage.addEventListener('wheel', (e) => { spin(-(e.deltaX || e.deltaY) * 0.05); e.preventDefault(); }, { passive: false });
  window.addEventListener('resize', () => spin(0));
  window.addEventListener('keydown', (e) => {
    if (e.target.tagName === 'INPUT') return;
    if (e.key === 'ArrowLeft') spin(8);
    if (e.key === 'ArrowRight') spin(-8);
    if (e.key === 'Escape') closeCard();
  });
  document.querySelectorAll('.filters .chip').forEach((b) =>
    b.addEventListener('click', () => { state.filter = b.dataset.filter; applyFilter(); }));
}

// ---------- detail ----------
function openCard(id) {
  const c = state.cards.find((x) => x.id === id);
  if (!c) return;
  state.open = c;
  $('#d-topic').textContent = tagOf(c);
  $('#d-date').textContent = c.date;
  $('#d-headline').textContent = c.headline;
  $('#d-summary').textContent = c.summary || 'The summary is on the DailyChat episode page.';
  const src = $('#d-sources');
  src.textContent = '';
  if (c.sources.length) {
    src.append('Sources: ');
    c.sources.forEach((u) => {
      const a = document.createElement('a');
      a.href = u; a.target = '_blank'; a.rel = 'noopener'; a.textContent = `${domainOf(u)} ↗`;
      src.appendChild(a);
    });
  } else {
    src.textContent = 'Source links are on the DailyChat episode page.';
  }
  $('#d-episode').href = c.episode;
  $('#answer').hidden = true;
  $('#ask-input').value = '';
  $('#detail').hidden = false;
  history.replaceState(null, '', `#${encodeURIComponent(c.id)}`);
}

function closeCard() {
  $('#detail').hidden = true;
  state.open = null;
  history.replaceState(null, '', location.pathname + location.search);
}

// ---------- AI follow-up ----------
/** Ask the AI service about one card. Returns the answer text. Throws with a plain message on failure. */
export async function ask(card, question) {
  let res;
  try {
    res = await fetch(ASK_URL, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ card: { id: card.id, headline: card.headline, summary: card.summary, sources: card.sources, date: card.date }, question }),
    });
  } catch {
    throw new Error('The AI service is not reachable. Start server/ask_server.py, or open the page with ?ask=<service URL>.');
  }
  const body = await res.json().catch(() => ({}));
  if (!res.ok || !body.answer) throw new Error(body.error || `The AI service answered HTTP ${res.status}.`);
  return body.answer;
}

async function askFlat(question) {
  const c = state.open;
  if (!c || !question.trim()) return;
  const out = $('#answer');
  out.hidden = false; out.className = 'answer'; out.textContent = 'Thinking…';
  try { out.textContent = await ask(c, question.trim()); }
  catch (e) { out.className = 'answer err'; out.textContent = e.message; }
}

function bindDetail() {
  $('#close').addEventListener('click', closeCard);
  const pre = $('.presets');
  PRESETS.forEach((q) => {
    const b = document.createElement('button');
    b.className = 'chip'; b.type = 'button'; b.textContent = q;
    b.addEventListener('click', () => { $('#ask-input').value = q; askFlat(q); });
    pre.appendChild(b);
  });
  $('#ask-form').addEventListener('submit', (e) => { e.preventDefault(); askFlat($('#ask-input').value); });
}

// ---------- podcast ----------
export function fmtDuration(s) {
  const m = Math.floor(s / 60), r = Math.round(s % 60);
  return `${m}:${String(r).padStart(2, '0')}`;
}

export function toggleEpisode() {
  const audio = $('#audio');
  if (!audio.src) return false;
  if (audio.paused) audio.play().catch(() => {}); else audio.pause();
  return !audio.paused;
}

function bindAudio(ep) {
  const audio = $('#audio'), btn = $('#play');
  if (!ep || !ep.audio) { btn.textContent = 'No episode today'; return; }
  audio.src = ep.audio;
  btn.disabled = false;
  const label = () => {
    btn.textContent = audio.paused ? `▶ Play episode ${ep.date} (${fmtDuration(ep.duration_s || 0)})` : '❚❚ Pause episode';
    btn.classList.toggle('playing', !audio.paused);
  };
  audio.addEventListener('play', label);
  audio.addEventListener('pause', label);
  btn.addEventListener('click', toggleEpisode);
  label();
}

// ---------- immersive ----------
async function enter3D(session, mode) {
  if (state.xr) state.xr.end();
  const { startXR } = await import('./xr.js');
  document.body.classList.add('in3d');
  state.xr = await startXR({
    session, mode, cards: state.cards, episode: state.data.episode_of_the_day, ask, toggleEpisode, audio: $('#audio'),
    onExit: () => { state.xr = null; document.body.classList.remove('in3d'); },
  });
  return state.xr;
}

async function bindXR() {
  // Desktop and flat browsers: the same 3D scene in the window, with the mouse as the pointer.
  $('#preview3d').addEventListener('click', () => enter3D(null, 'preview').catch((e) => alert(`3D view did not start: ${e.message}`)));
  $('#to2d').addEventListener('click', () => state.xr?.end());
  if (!navigator.xr) return;
  const modes = [];
  for (const m of ['immersive-ar', 'immersive-vr']) {
    try { if (await navigator.xr.isSessionSupported(m)) modes.push(m); } catch { /* not supported */ }
  }
  if (!modes.length) return;
  const btn = $('#xr');
  btn.hidden = false;
  btn.textContent = modes[0] === 'immersive-ar' ? 'Enter passthrough wall' : 'Enter VR wall';
  btn.addEventListener('click', async () => {
    btn.disabled = true;
    try {
      // Ask for the session first, inside the tap, so the browser keeps the user gesture.
      const session = await navigator.xr.requestSession(modes[0], { optionalFeatures: ['local-floor', 'hand-tracking'] });
      await enter3D(session, modes[0]);
    } catch (e) {
      alert(`Immersive mode did not start: ${e.message}`);
    } finally { btn.disabled = false; }
  });
}

function visibleCards() {
  return state.filter === 'all' ? state.cards : state.cards.filter((c) => c.kind === state.filter);
}

// ---------- start ----------
async function main() {
  bindStage();
  bindDetail();
  try {
    state.data = await loadData();
  } catch (e) {
    $('#dayline').textContent = `Could not load the news: ${e.message}`;
    return;
  }
  state.cards = state.data.cards;
  const ep = state.data.episode_of_the_day;
  const today = new Date().toISOString().slice(0, 10);
  const nAi = state.cards.filter((c) => c.kind === 'ai').length;
  $('#dayline').textContent = `${state.cards.length} cards (${nAi} AI, ${state.cards.length - nAi} chips) · ` +
    (ep ? (ep.date === today ? `today's episode ${ep.date}` : `newest episode ${ep.date}`) : 'no episode');
  renderWall();
  bindAudio(ep);
  bindXR();
  const hash = decodeURIComponent(location.hash.slice(1));
  window.newsWall = { state, openCard, closeCard, spin, enter3D };
  // The app is 3D: open the 3D wall by default. ?view=2d opens the flat list instead.
  if (params.get('view') !== '2d') {
    try { await enter3D(null, 'preview'); } catch (e) { $('#dayline').textContent += ` · 3D view failed: ${e.message}`; }
  } else if (hash) openCard(hash); // for tests and the console
}

if (typeof document !== 'undefined' && document.querySelector('#ring')) main();
