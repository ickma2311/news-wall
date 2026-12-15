// News Wall in 3D. Everything the user does happens in this scene:
//  - Wall view: all news cards on a ring around the user; filters and today's episode float nearby.
//  - Dive view: the chosen card flies to the user and opens into a 3D layout:
//    headline and summary, source tiles, podcast tile, AI question tiles and the answer.
// Runs in a WebXR session on a headset (controller ray or hand pinch), or in the window as a 3D view
// (drag to look, click to select, Esc to go back).
import * as THREE from 'three';
import { layout, domainOf, tagOf, PRESETS } from './app.js';

const C = { ai: '#6cb6ff', chip: '#ffb86b', ink: '#e8edf5', muted: '#93a1b8', card: '#182233', line: '#2a3850', accent: '#7ee0b5', panel: '#141b27' };
const RADIUS = 2.2;
const CARD_W = 0.56, CARD_H = 0.35, GAP = 0.06;
const ROW_Y = [1.95, 1.55, 1.15];
const PX = 900; // canvas pixels per metre for tiles

/** Draw wrapped text. Returns the y after the last line. */
export function wrapText(ctx, text, x, y, maxW, lineH, maxLines = 99) {
  const words = String(text).split(/\s+/);
  let line = '', n = 0;
  for (let i = 0; i < words.length; i++) {
    const test = line ? `${line} ${words[i]}` : words[i];
    if (ctx.measureText(test).width > maxW && line) {
      n++;
      if (n === maxLines) { ctx.fillText(`${line}…`, x, y); return y + lineH; }
      ctx.fillText(line, x, y); y += lineH; line = words[i];
    } else line = test;
  }
  if (line) { ctx.fillText(line, x, y); y += lineH; }
  return y;
}

function rr(g, x, y, w, h, r) { g.beginPath(); g.roundRect(x, y, w, h, r); }

/** A 3D tile whose face is drawn on a canvas. mesh.userData.tile.draw(fn) redraws it. */
function makeTile(w, h, draw) {
  const cv = document.createElement('canvas');
  cv.width = Math.round(w * PX); cv.height = Math.round(h * PX);
  const g = cv.getContext('2d');
  const tex = new THREE.CanvasTexture(cv); tex.colorSpace = THREE.SRGBColorSpace; tex.anisotropy = 4;
  const mesh = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshBasicMaterial({ map: tex, transparent: true, opacity: 1 }));
  // A thin back plate gives each tile some thickness when seen from the side.
  const back = new THREE.Mesh(new THREE.BoxGeometry(w * 0.98, h * 0.98, 0.012), new THREE.MeshBasicMaterial({ color: 0x0d1422, transparent: true, opacity: 0.9 }));
  back.position.z = -0.008; mesh.add(back);
  mesh.userData.tile = {
    draw(fn = draw) { g.clearRect(0, 0, cv.width, cv.height); fn(g, cv.width, cv.height); tex.needsUpdate = true; },
  };
  mesh.userData.tile.draw();
  return mesh;
}

function cardFace(card, { big = false } = {}) {
  return (g, W, H) => {
    rr(g, 3, 3, W - 6, H - 6, big ? 36 : 26); g.fillStyle = C.card; g.fill();
    g.lineWidth = big ? 6 : 3; g.strokeStyle = big ? C.accent : C.line; g.stroke();
    const p = big ? 46 : 28;
    g.fillStyle = card.kind === 'chip' ? C.chip : C.ai;
    g.font = `600 ${big ? 30 : 20}px system-ui, sans-serif`;
    g.fillText(`${tagOf(card).toUpperCase()} · ${card.date}`, p, p + (big ? 26 : 18));
    g.fillStyle = C.ink; g.font = `700 ${big ? 48 : 30}px system-ui, sans-serif`;
    const y = wrapText(g, card.headline, p, p + (big ? 96 : 66), W - 2 * p, big ? 58 : 38, big ? 3 : 5);
    if (big) {
      g.fillStyle = '#cfd7e4'; g.font = '33px system-ui, sans-serif';
      wrapText(g, card.summary || 'The summary is on the DailyChat episode page.', p, y + 22, W - 2 * p, 45, 4);
    }
  };
}

function buttonFace(label, { sub = '', color = C.ink, border = C.line, fill = '#0f1726', size = 30 } = {}) {
  return (g, W, H) => {
    rr(g, 3, 3, W - 6, H - 6, Math.min(H / 2 - 3, 40)); g.fillStyle = fill; g.fill();
    g.lineWidth = 3; g.strokeStyle = border; g.stroke();
    g.fillStyle = color; g.font = `600 ${size}px system-ui, sans-serif`; g.textAlign = 'center'; g.textBaseline = 'middle';
    g.fillText(label, W / 2, sub ? H / 2 - size * 0.45 : H / 2, W - 30);
    if (sub) { g.fillStyle = color === C.ink ? C.muted : color; g.font = `${Math.round(size * 0.7)}px system-ui, sans-serif`; g.fillText(sub, W / 2, H / 2 + size * 0.65, W - 30); }
    g.textAlign = 'left'; g.textBaseline = 'alphabetic';
  };
}

// ---------- tiny tween system ----------
const ease = (t) => (t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2);
function setOpacity(obj, o) {
  obj.material.opacity = o; obj.visible = o > 0.01;
  obj.children.forEach((ch) => { if (ch.material) ch.material.opacity = Math.min(0.9, o); });
}
function tween(list, obj, to, dur = 0.6) {
  for (let i = list.length - 1; i >= 0; i--) if (list[i].obj === obj) list.splice(i, 1);
  const from = { pos: obj.position.clone(), quat: obj.quaternion.clone(), scale: obj.userData.restScale ?? obj.scale.x, op: obj.material.opacity };
  obj.visible = true;
  list.push({ obj, from, to, t: 0, dur });
}
function stepTweens(list, dt) {
  for (let i = list.length - 1; i >= 0; i--) {
    const tw = list[i]; tw.t = Math.min(1, tw.t + dt / tw.dur); const k = ease(tw.t);
    if (tw.to.pos) tw.obj.position.lerpVectors(tw.from.pos, tw.to.pos, k);
    if (tw.to.quat) tw.obj.quaternion.slerpQuaternions(tw.from.quat, tw.to.quat, k);
    if (tw.to.scale !== undefined) { const s = tw.from.scale + (tw.to.scale - tw.from.scale) * k; tw.obj.scale.setScalar(s); tw.obj.userData.restScale = s; }
    if (tw.to.op !== undefined) setOpacity(tw.obj, tw.from.op + (tw.to.op - tw.from.op) * k);
    if (tw.t >= 1) list.splice(i, 1);
  }
}

/** Pose on a circle of radius r at angle a (0 = straight ahead), facing the user at height lookY. */
function ringPose(a, r, y, lookY = y) {
  const o = new THREE.Object3D();
  o.position.set(Math.sin(a) * r, y, -Math.cos(a) * r);
  o.lookAt(0, lookY, 0);
  return { pos: o.position.clone(), quat: o.quaternion.clone() };
}

export async function startXR({ session = null, mode = 'preview', cards, episode, ask, toggleEpisode, audio, onExit }) {
  const preview = !session;
  const renderer = new THREE.WebGLRenderer({ antialias: true, alpha: mode === 'immersive-ar' });
  renderer.setPixelRatio(window.devicePixelRatio);
  renderer.setSize(window.innerWidth, window.innerHeight);
  renderer.xr.enabled = !preview;
  if (!preview) renderer.xr.setReferenceSpaceType('local-floor');
  renderer.domElement.style.cssText = 'position:fixed;inset:0;width:100%;height:100%;z-index:10;touch-action:none;cursor:grab';
  document.body.appendChild(renderer.domElement);

  const scene = new THREE.Scene();
  const camera = new THREE.PerspectiveCamera(preview ? 60 : 70, window.innerWidth / window.innerHeight, 0.05, 80);
  const look = { yaw: 0, pitch: -0.04 };
  const aimCamera = () => camera.rotation.set(look.pitch, look.yaw, 0, 'YXZ');
  if (preview) { camera.position.set(0, 1.6, 0); aimCamera(); }

  // Space: a dark sky with stars and a floor ring, so the user stands inside a room of news.
  if (mode !== 'immersive-ar') {
    scene.background = new THREE.Color('#070a12');
    const pts = [];
    for (let i = 0; i < 900; i++) {
      const v = new THREE.Vector3().randomDirection().multiplyScalar(30 + Math.random() * 20);
      if (v.y < -5) v.y = -v.y;
      pts.push(v.x, v.y, v.z);
    }
    const starGeo = new THREE.BufferGeometry(); starGeo.setAttribute('position', new THREE.Float32BufferAttribute(pts, 3));
    scene.add(new THREE.Points(starGeo, new THREE.PointsMaterial({ color: 0x8fa6c8, size: 0.06 })));
    const floor = new THREE.Mesh(new THREE.RingGeometry(0.6, RADIUS + 0.4, 96, 1), new THREE.MeshBasicMaterial({ color: 0x0f1a2c, transparent: true, opacity: 0.85, side: THREE.DoubleSide }));
    floor.rotation.x = -Math.PI / 2; scene.add(floor);
    const grid = new THREE.PolarGridHelper(RADIUS + 0.4, 24, 6, 96, 0x1d2d48, 0x1d2d48);
    grid.position.y = 0.002; scene.add(grid);
  }

  const tweens = [];
  const clickable = new Map(); // mesh -> action
  const state = { view: 'wall', filter: 'all', card: null, answer: '', answerErr: false, playing: !audio.paused, hot: null };

  // ---------- wall view: all news around the user ----------
  const step = (CARD_W + GAP) / RADIUS;
  const cardMeshes = layout(cards.length).map((pos, i) => {
    const c = cards[i];
    const m = makeTile(CARD_W, CARD_H, cardFace(c));
    const pose = ringPose(pos.side * step, RADIUS, ROW_Y[pos.row], ROW_Y[pos.row] - (pos.row - 1) * 0.15);
    m.position.copy(pose.pos); m.quaternion.copy(pose.quat);
    m.userData.home = pose; m.userData.card = c;
    scene.add(m);
    clickable.set(m, () => dive(m));
    return m;
  });

  const filterTiles = [['all', 'All'], ['ai', 'AI'], ['chip', 'Chips']].map(([id, label], i) => {
    const m = makeTile(0.26, 0.1, () => {});
    const pose = ringPose((i - 1) * 0.13, RADIUS - 0.1, 2.32, 1.6);
    m.position.copy(pose.pos); m.quaternion.copy(pose.quat);
    m.userData.redraw = () => m.userData.tile.draw(buttonFace(label, { color: state.filter === id ? C.accent : C.ink, border: state.filter === id ? C.accent : C.line, size: 34 }));
    m.userData.redraw();
    scene.add(m);
    clickable.set(m, () => setFilter(id));
    return m;
  });

  const episodeTile = makeTile(0.62, 0.16, () => {});
  {
    const pose = ringPose(0, 1.7, 0.98, 1.6);
    episodeTile.position.copy(pose.pos); episodeTile.quaternion.copy(pose.quat);
    scene.add(episodeTile);
    clickable.set(episodeTile, () => toggleEpisode());
  }
  const drawEpisodeTile = () => episodeTile.userData.tile.draw(buttonFace(
    episode ? `${state.playing ? '❚❚ Pause' : '▶ Play'} DailyChat ${episode.date}` : 'No episode',
    { sub: episode ? `episode of the day · ${Math.round((episode.duration_s || 0) / 60)} min` : '', color: state.playing ? '#062015' : C.ink, fill: state.playing ? C.accent : '#0f1726', border: C.accent, size: 34 },
  ));
  drawEpisodeTile();

  function setFilter(id) {
    state.filter = id;
    filterTiles.forEach((t) => t.userData.redraw());
    cardMeshes.forEach((m) => {
      const on = id === 'all' || m.userData.card.kind === id;
      tween(tweens, m, { op: on ? 1 : 0.12, scale: on ? 1 : 0.92 }, 0.35);
    });
  }

  // ---------- dive view: one news item in 3D ----------
  const diveGroup = new THREE.Group(); scene.add(diveGroup);
  const diveTiles = [];
  let diving = null, bigCard = null, answerTile = null;

  function frontFrame() {
    // Build the dive layout in front of where the user looks now.
    const dir = new THREE.Vector3(); camera.getWorldDirection(dir); dir.y = 0; dir.normalize();
    const head = new THREE.Vector3(); camera.getWorldPosition(head);
    diveGroup.position.set(head.x, 0, head.z);
    diveGroup.rotation.set(0, Math.atan2(-dir.x, -dir.z), 0);
    diveGroup.updateMatrixWorld(true);
    return head.y;
  }

  function addDiveTile(mesh, x, y, z, action, delayMs) {
    const yaw = Math.atan2(-x, -z) ; // face the user
    mesh.rotation.set(0, yaw, 0);
    mesh.position.set(x * 1.3, y, z - 0.6);
    setOpacity(mesh, 0);
    diveGroup.add(mesh); diveTiles.push(mesh);
    if (action) clickable.set(mesh, action);
    setTimeout(() => { if (diveTiles.includes(mesh)) tween(tweens, mesh, { pos: new THREE.Vector3(x, y, z), op: 1 }, 0.55); }, delayMs);
    return mesh;
  }

  function dive(mesh) {
    if (state.view !== 'wall') return;
    state.view = 'dive'; state.card = mesh.userData.card; state.answer = ''; state.answerErr = false; diving = mesh;
    const eye = frontFrame();
    const card = state.card;
    // The wall fades back. The chosen card flies out of the wall to the user.
    cardMeshes.forEach((m) => { if (m !== mesh) tween(tweens, m, { op: 0.07, scale: 0.85 }, 0.5); });
    [...filterTiles, episodeTile].forEach((m) => tween(tweens, m, { op: 0 }, 0.3));
    const target = diveGroup.localToWorld(new THREE.Vector3(0, eye + 0.12, -1.35));
    const q = new THREE.Quaternion().setFromEuler(new THREE.Euler(0, diveGroup.rotation.y, 0));
    tween(tweens, mesh, { pos: target, quat: q, scale: 1.7, op: 1 }, 0.75);
    setTimeout(() => { if (diving === mesh && state.view === 'dive') tween(tweens, mesh, { op: 0 }, 0.2); }, 760);

    bigCard = makeTile(0.98, 0.6, cardFace(card, { big: true }));
    addDiveTile(bigCard, 0, eye + 0.12, -1.35, null, 700);
    bigCard.position.set(0, eye + 0.12, -1.35);

    // Left: podcast and back.
    const pod = makeTile(0.4, 0.3, () => {});
    pod.userData.redraw = () => pod.userData.tile.draw(buttonFace(state.playing ? '❚❚ Pause' : '▶ Play episode', {
      sub: `DailyChat ${episode?.date ?? ''}`, color: state.playing ? '#062015' : C.ink, fill: state.playing ? C.accent : '#0f1726', border: C.accent, size: 40,
    }));
    pod.userData.redraw();
    addDiveTile(pod, -0.8, eye + 0.24, -1.22, () => toggleEpisode(), 850);
    addDiveTile(makeTile(0.4, 0.12, buttonFace('← Back to the wall', { size: 36 })), -0.8, eye - 0.02, -1.22, () => surface(), 900);

    // Right: sources.
    addDiveTile(makeTile(0.4, 0.07, (g, W, H) => { g.fillStyle = C.muted; g.font = '600 30px system-ui'; g.fillText('SOURCES', 10, H * 0.72); }), 0.8, eye + 0.42, -1.22, null, 850);
    const links = card.sources.length ? card.sources.map((u) => [`${domainOf(u)} ↗`, u]) : [['DailyChat episode ↗', card.episode]];
    links.slice(0, 3).forEach(([label, url], i) => {
      addDiveTile(makeTile(0.4, 0.11, buttonFace(label, { color: C.ai, size: 32 })), 0.8, eye + 0.3 - i * 0.14, -1.22, () => openLink(url), 900 + i * 80);
    });
    if (card.sources.length) {
      addDiveTile(makeTile(0.4, 0.11, buttonFace('DailyChat episode ↗', { color: C.ai, size: 30 })), 0.8, eye + 0.3 - Math.min(3, links.length) * 0.14, -1.22, () => openLink(card.episode), 1150);
    }

    // Below: ask AI.
    PRESETS.forEach((qtext, i) => {
      addDiveTile(makeTile(0.42, 0.1, buttonFace(qtext, { size: 28 })), (i - 1) * 0.46, eye - 0.3, -1.3, () => askQ(qtext), 1000 + i * 80);
    });
    answerTile = makeTile(1.36, 0.24, () => {});
    drawAnswer();
    addDiveTile(answerTile, 0, eye - 0.53, -1.32, null, 1200);
  }

  function drawAnswer() {
    answerTile?.userData.tile.draw((g, W, H) => {
      rr(g, 3, 3, W - 6, H - 6, 30); g.fillStyle = C.panel; g.fill(); g.lineWidth = 3; g.strokeStyle = C.line; g.stroke();
      g.font = '600 26px system-ui'; g.fillStyle = C.accent; g.fillText('ASK AI ABOUT THIS NEWS', 30, 46);
      g.font = '30px system-ui'; g.fillStyle = state.answerErr ? C.chip : C.ink;
      wrapText(g, state.answer || 'Pick a question above.', 30, 94, W - 60, 38, 3);
    });
  }

  async function askQ(q) {
    const card = state.card;
    state.answer = `“${q}” … thinking`; state.answerErr = false; drawAnswer();
    try { state.answer = await ask(card, q); } catch (e) { state.answer = e.message; state.answerErr = true; }
    if (state.card === card) drawAnswer();
  }

  function surface() {
    if (state.view !== 'dive') return;
    state.view = 'wall';
    const old = diveTiles.splice(0);
    old.forEach((t) => { clickable.delete(t); tween(tweens, t, { op: 0 }, 0.3); });
    setTimeout(() => old.forEach((t) => { diveGroup.remove(t); t.material.map.dispose(); t.geometry.dispose(); }), 450);
    if (diving) {
      const h = diving.userData.home;
      tween(tweens, diving, { pos: h.pos, quat: h.quat, scale: 1, op: 1 }, 0.75);
    }
    cardMeshes.forEach((m) => {
      if (m === diving) return;
      const on = state.filter === 'all' || m.userData.card.kind === state.filter;
      tween(tweens, m, { op: on ? 1 : 0.12, scale: on ? 1 : 0.92 }, 0.5);
    });
    [...filterTiles, episodeTile].forEach((m) => tween(tweens, m, { op: 1 }, 0.4));
    state.card = null; diving = null; bigCard = null; answerTile = null;
  }

  async function openLink(url) {
    if (!preview) await renderer.xr.getSession()?.end();
    window.open(url, '_blank', 'noopener');
  }

  function onAudio() {
    state.playing = !audio.paused; drawEpisodeTile();
    diveTiles.forEach((t) => t.userData.redraw?.());
  }
  audio.addEventListener('play', onAudio); audio.addEventListener('pause', onAudio);

  // ---------- pointing: controllers, hands, or the mouse ----------
  const ray = new THREE.Raycaster();
  const tmp = new THREE.Matrix4();
  const pointers = [0, 1].map((i) => {
    const ctl = renderer.xr.getController(i);
    const line = new THREE.Line(new THREE.BufferGeometry().setFromPoints([new THREE.Vector3(), new THREE.Vector3(0, 0, -1)]), new THREE.LineBasicMaterial({ color: C.accent }));
    line.scale.z = 4; ctl.add(line); scene.add(ctl);
    ctl.addEventListener('select', () => select(ctl));
    return ctl;
  });
  const mouse = { preview: true, ndc: new THREE.Vector2(), active: false };
  if (preview) pointers.push(mouse);

  function hit(p) {
    if (p.preview) { if (!p.active) return null; ray.setFromCamera(p.ndc, camera); }
    else {
      tmp.identity().extractRotation(p.matrixWorld);
      ray.ray.origin.setFromMatrixPosition(p.matrixWorld);
      ray.ray.direction.set(0, 0, -1).applyMatrix4(tmp);
    }
    const targets = [...clickable.keys()].filter((m) => m.visible && m.material.opacity > 0.3);
    return ray.intersectObjects(targets, false)[0] || null;
  }
  function select(p) { const h = hit(p); if (h) clickable.get(h.object)?.(); }

  const clock = new THREE.Clock();
  renderer.setAnimationLoop(() => {
    stepTweens(tweens, Math.min(0.05, clock.getDelta()));
    let hot = null;
    for (const p of pointers) { const h = hit(p); if (h) { hot = h.object; break; } }
    if (hot !== state.hot) {
      const busy = (o) => tweens.some((t) => t.obj === o);
      if (state.hot && !busy(state.hot)) state.hot.scale.setScalar(state.hot.userData.restScale ?? 1);
      if (hot && !busy(hot)) hot.scale.setScalar((hot.userData.restScale ?? 1) * 1.07);
      state.hot = hot;
      if (preview) renderer.domElement.style.cursor = hot ? 'pointer' : 'grab';
    }
    renderer.render(scene, camera);
  });

  // ---------- lifecycle ----------
  let ended = false;
  const onKey = (e) => {
    if (e.key === 'Escape' && state.view === 'dive') surface();
    if (e.key === 'ArrowLeft') { look.yaw += 0.12; aimCamera(); }
    if (e.key === 'ArrowRight') { look.yaw -= 0.12; aimCamera(); }
  };
  function cleanup() {
    if (ended) return; ended = true;
    renderer.setAnimationLoop(null); renderer.domElement.remove();
    window.removeEventListener('keydown', onKey);
    audio.removeEventListener('play', onAudio); audio.removeEventListener('pause', onAudio);
    scene.traverse((o) => { o.geometry?.dispose(); o.material?.map?.dispose(); o.material?.dispose?.(); });
    renderer.dispose();
    onExit?.();
  }
  window.addEventListener('keydown', onKey);
  if (preview) {
    const el = renderer.domElement;
    let drag = null;
    const toNdc = (e) => mouse.ndc.set((e.clientX / window.innerWidth) * 2 - 1, -(e.clientY / window.innerHeight) * 2 + 1);
    el.addEventListener('pointerdown', (e) => { drag = { x: e.clientX, y: e.clientY, moved: 0 }; mouse.active = true; toNdc(e); });
    el.addEventListener('pointermove', (e) => {
      mouse.active = true; toNdc(e);
      if (!drag) return;
      const dx = e.clientX - drag.x, dy = e.clientY - drag.y;
      drag.x = e.clientX; drag.y = e.clientY; drag.moved += Math.abs(dx) + Math.abs(dy);
      look.yaw += dx * 0.004; look.pitch = Math.max(-0.8, Math.min(0.8, look.pitch + dy * 0.004)); aimCamera();
    });
    el.addEventListener('pointerup', (e) => { if (drag && drag.moved < 6) { toNdc(e); select(mouse); } drag = null; });
    window.addEventListener('resize', () => {
      camera.aspect = window.innerWidth / window.innerHeight; camera.updateProjectionMatrix();
      renderer.setSize(window.innerWidth, window.innerHeight);
    });
  } else {
    session.addEventListener('end', cleanup);
    await renderer.xr.setSession(session);
  }
  return { scene, camera, look, aimCamera, cardMeshes, filterTiles, episodeTile, diveTiles, state, dive, surface, setFilter, askQ, end: cleanup };
}
