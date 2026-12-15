// Immersive mode for PICO OS 6 (and any WebXR headset): cards on a ring around the user.
// Point with a controller ray or a hand pinch. Select a card to open its panel.
// With no XR session (desktop "3D preview"), the same scene runs in the window:
// drag to look around, click to select, Esc to leave.
import * as THREE from 'three';
import { layout, domainOf, tagOf, PRESETS } from './app.js';

const RADIUS = 2.2;            // metres from the user to the wall
const CARD_W = 0.56, CARD_H = 0.35, GAP = 0.06;
const ROW_Y = [1.95, 1.55, 1.15]; // metres above the floor
const COLORS = { ai: '#6cb6ff', chip: '#ffb86b', text: '#e8edf5', muted: '#93a1b8', card: '#182233', line: '#2a3850', accent: '#7ee0b5' };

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

function roundRect(ctx, x, y, w, h, r) {
  ctx.beginPath(); ctx.roundRect(x, y, w, h, r);
}

function cardTexture(card, hot) {
  const cv = document.createElement('canvas'); cv.width = 512; cv.height = 320;
  const g = cv.getContext('2d');
  g.fillStyle = COLORS.card; roundRect(g, 4, 4, 504, 312, 28); g.fill();
  g.lineWidth = hot ? 8 : 3; g.strokeStyle = hot ? COLORS.accent : COLORS.line; g.stroke();
  g.fillStyle = card.kind === 'chip' ? COLORS.chip : COLORS.ai;
  g.font = '600 22px system-ui, sans-serif';
  g.fillText(tagOf(card).toUpperCase(), 30, 52);
  g.fillStyle = COLORS.text; g.font = '600 32px system-ui, sans-serif';
  wrapText(g, card.headline, 30, 100, 452, 40, 5);
  g.fillStyle = COLORS.muted; g.font = '20px system-ui, sans-serif';
  g.fillText(card.date, 30, 296);
  const t = new THREE.CanvasTexture(cv); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 4;
  return t;
}

/** Put one mesh per card on a ring around the origin. Newest in front, then right and left. */
export function buildWall(scene, cards) {
  const step = (CARD_W + GAP) / RADIUS;
  return layout(cards.length).map((pos, i) => {
    const c = cards[i];
    const mat = new THREE.MeshBasicMaterial({ map: cardTexture(c, false), transparent: true });
    const m = new THREE.Mesh(new THREE.PlaneGeometry(CARD_W, CARD_H), mat);
    const a = pos.side * step;
    m.position.set(Math.sin(a) * RADIUS, ROW_Y[pos.row], -Math.cos(a) * RADIUS);
    m.lookAt(0, ROW_Y[pos.row] - (pos.row - 1) * 0.15, 0);
    m.userData = { card: c, hot: false };
    scene.add(m);
    return m;
  });
}

// Panel: 1024 x 768 canvas, buttons are rectangles in canvas pixels.
function panelButtons(playing) {
  const b = [];
  const row1 = [[playing ? '❚❚ Pause episode' : '▶ Play episode', 'play'], ['Open source', 'source'], ['Close', 'close']];
  row1.forEach(([label, id], i) => b.push({ id, label, x: 40 + i * 320, y: 470, w: 300, h: 64 }));
  PRESETS.forEach((q, i) => b.push({ id: `ask${i}`, label: q, q, x: 40 + i * 320, y: 552, w: 300, h: 64 }));
  return b;
}

export function drawPanel(g, card, ui) {
  g.clearRect(0, 0 , 1024, 768);
  g.fillStyle = '#141b27'; roundRect(g, 4, 4, 1016, 760, 36); g.fill();
  g.lineWidth = 3; g.strokeStyle = COLORS.line; g.stroke();
  g.fillStyle = card.kind === 'chip' ? COLORS.chip : COLORS.ai; g.font = '600 24px system-ui, sans-serif';
  g.fillText(`${tagOf(card).toUpperCase()} · ${card.date}`, 40, 60);
  g.fillStyle = COLORS.text; g.font = '600 40px system-ui, sans-serif';
  let y = wrapText(g, card.headline, 40, 116, 944, 48, 3);
  g.font = '28px system-ui, sans-serif'; g.fillStyle = '#cfd7e4';
  y = wrapText(g, card.summary || 'The summary is on the DailyChat episode page.', 40, y + 14, 944, 38, 4);
  g.fillStyle = COLORS.ai; g.font = '24px system-ui, sans-serif';
  const src = card.sources.length ? card.sources.map(domainOf).join('  ·  ') : 'Links on the DailyChat episode page';
  wrapText(g, `Sources: ${src}`, 40, Math.min(y + 18, 440), 944, 30, 1);
  for (const b of panelButtons(ui.playing)) {
    g.fillStyle = ui.hot === b.id ? '#22324a' : '#0b0f17'; roundRect(g, b.x, b.y, b.w, b.h, 32); g.fill();
    g.lineWidth = 2; g.strokeStyle = b.id === 'play' ? COLORS.accent : COLORS.line; g.stroke();
    g.fillStyle = COLORS.text; g.font = '24px system-ui, sans-serif'; g.textAlign = 'center';
    g.fillText(b.label, b.x + b.w / 2, b.y + 41, b.w - 20); g.textAlign = 'left';
  }
  if (ui.answer) {
    g.fillStyle = ui.answerErr ? COLORS.chip : COLORS.text; g.font = '24px system-ui, sans-serif';
    wrapText(g, ui.answer, 40, 664, 944, 30, 3);
  }
}

export async function startXR({ session = null, mode = 'preview', cards, ask, toggleEpisode, audio }) {
  const preview = !session;
  const renderer = new THREE.WebGLRenderer({ antialias: true, alpha: mode === 'immersive-ar' });
  renderer.setPixelRatio(window.devicePixelRatio);
  renderer.setSize(window.innerWidth, window.innerHeight);
  renderer.xr.enabled = !preview;
  if (!preview) renderer.xr.setReferenceSpaceType('local-floor');
  renderer.domElement.style.cssText = 'position:fixed;inset:0;width:100%;height:100%;z-index:10';
  document.body.appendChild(renderer.domElement);

  const scene = new THREE.Scene();
  if (mode !== 'immersive-ar') scene.background = new THREE.Color('#0b0f17');
  const camera = new THREE.PerspectiveCamera(preview ? 50 : 70, window.innerWidth / window.innerHeight, 0.05, 50);
  const look = { yaw: 0, pitch: -0.05 };
  const aimCamera = () => { camera.rotation.set(look.pitch, look.yaw, 0, 'YXZ'); };
  if (preview) { camera.position.set(0, 1.6, 0); aimCamera(); }
  scene.add(new THREE.AmbientLight(0xffffff, 1));

  const meshes = buildWall(scene, cards);

  // Detail panel, placed in front of the user when a card opens.
  const pcv = document.createElement('canvas'); pcv.width = 1024; pcv.height = 768;
  const pg = pcv.getContext('2d');
  const ptex = new THREE.CanvasTexture(pcv); ptex.colorSpace = THREE.SRGBColorSpace;
  const panel = new THREE.Mesh(new THREE.PlaneGeometry(1.2, 0.9), new THREE.MeshBasicMaterial({ map: ptex, transparent: true }));
  panel.visible = false; scene.add(panel);
  const ui = { card: null, hot: null, answer: '', answerErr: false, playing: !audio.paused };
  const redraw = () => { if (ui.card) { drawPanel(pg, ui.card, ui); ptex.needsUpdate = true; } };
  audio.addEventListener('play', () => { ui.playing = true; redraw(); });
  audio.addEventListener('pause', () => { ui.playing = false; redraw(); });

  function openPanel(card) {
    ui.card = card; ui.answer = ''; ui.answerErr = false;
    const dir = new THREE.Vector3(); camera.getWorldDirection(dir); dir.y = 0; dir.normalize();
    const head = new THREE.Vector3(); camera.getWorldPosition(head);
    panel.position.copy(head).addScaledVector(dir, 1.3); panel.position.y = Math.max(1.1, head.y + (preview ? 0.02 : -0.05));
    panel.lookAt(head.x, panel.position.y, head.z);
    panel.visible = true; redraw();
  }

  async function pressButton(id) {
    const card = ui.card;
    if (id === 'close') { panel.visible = false; ui.card = null; return; }
    if (id === 'play') { toggleEpisode(); return; }
    if (id === 'source') {
      const url = card.sources[0] || card.episode;
      if (!preview) await renderer.xr.getSession()?.end();
      window.open(url, '_blank', 'noopener');
      return;
    }
    const b = panelButtons(ui.playing).find((x) => x.id === id);
    if (b?.q) {
      ui.answer = 'Thinking…'; ui.answerErr = false; redraw();
      try { ui.answer = await ask(card, b.q); } catch (e) { ui.answer = e.message; ui.answerErr = true; }
      if (ui.card === card) redraw();
    }
  }

  // Controllers and hands share the same target ray and select event.
  const ray = new THREE.Raycaster();
  const tmp = new THREE.Matrix4();
  const controllers = [0, 1].map((i) => {
    const ctl = renderer.xr.getController(i);
    const line = new THREE.Line(new THREE.BufferGeometry().setFromPoints([new THREE.Vector3(), new THREE.Vector3(0, 0, -1)]),
      new THREE.LineBasicMaterial({ color: COLORS.accent }));
    line.scale.z = 4; ctl.add(line); scene.add(ctl);
    ctl.addEventListener('select', () => onSelect(ctl));
    return ctl;
  });

  // Desktop preview: the mouse is the pointer.
  const mouse = { preview: true, ndc: new THREE.Vector2(0, 0), active: false };
  if (preview) controllers.push(mouse);

  function hit(ctl) {
    if (ctl.preview) {
      if (!ctl.active) return null;
      ray.setFromCamera(ctl.ndc, camera);
    } else {
      tmp.identity().extractRotation(ctl.matrixWorld);
      ray.ray.origin.setFromMatrixPosition(ctl.matrixWorld);
      ray.ray.direction.set(0, 0, -1).applyMatrix4(tmp);
    }
    const targets = panel.visible ? [panel, ...meshes] : meshes;
    return ray.intersectObjects(targets, false)[0];
  }

  function buttonAt(uv) {
    const x = uv.x * 1024, y = (1 - uv.y) * 768;
    return panelButtons(ui.playing).find((b) => x >= b.x && x <= b.x + b.w && y >= b.y && y <= b.y + b.h);
  }

  function onSelect(ctl) {
    const h = hit(ctl);
    if (!h) return;
    if (h.object === panel) { const b = buttonAt(h.uv); if (b) pressButton(b.id); return; }
    openPanel(h.object.userData.card);
  }

  function setHot(mesh, on) {
    if (mesh.userData.hot === on) return;
    mesh.userData.hot = on;
    mesh.material.map.dispose();
    mesh.material.map = cardTexture(mesh.userData.card, on);
    mesh.scale.setScalar(on ? 1.06 : 1);
  }

  renderer.setAnimationLoop(() => {
    const hotCards = new Set(); let hotBtn = null;
    for (const ctl of controllers) {
      const h = hit(ctl);
      if (!h) continue;
      if (h.object === panel) hotBtn = buttonAt(h.uv)?.id || null; else hotCards.add(h.object);
    }
    meshes.forEach((m) => setHot(m, hotCards.has(m)));
    if (hotBtn !== ui.hot) { ui.hot = hotBtn; redraw(); }
    renderer.render(scene, camera);
  });

  let ended = false;
  function cleanup() {
    if (ended) return;
    ended = true;
    renderer.setAnimationLoop(null);
    renderer.domElement.remove();
    exitBtn?.remove();
    window.removeEventListener('keydown', onKey);
    meshes.forEach((m) => { m.material.map.dispose(); m.material.dispose(); m.geometry.dispose(); });
    ptex.dispose(); renderer.dispose();
  }

  const onKey = (e) => { if (e.key === 'Escape') cleanup(); };
  let exitBtn = null;
  if (preview) {
    const el = renderer.domElement;
    let drag = null;
    const toNdc = (e) => mouse.ndc.set((e.clientX / window.innerWidth) * 2 - 1, -(e.clientY / window.innerHeight) * 2 + 1);
    el.addEventListener('pointerdown', (e) => { drag = { x: e.clientX, y: e.clientY, moved: 0 }; });
    el.addEventListener('pointermove', (e) => {
      mouse.active = true; toNdc(e);
      if (!drag) return;
      const dx = e.clientX - drag.x, dy = e.clientY - drag.y;
      drag.x = e.clientX; drag.y = e.clientY; drag.moved += Math.abs(dx) + Math.abs(dy);
      look.yaw += dx * 0.004; look.pitch = Math.max(-0.8, Math.min(0.8, look.pitch + dy * 0.004)); aimCamera();
    });
    el.addEventListener('pointerup', (e) => { if (drag && drag.moved < 6) { toNdc(e); onSelect(mouse); } drag = null; });
    window.addEventListener('keydown', onKey);
    exitBtn = document.createElement('button');
    exitBtn.className = 'btn exit3d'; exitBtn.textContent = 'Leave 3D preview (Esc)';
    exitBtn.addEventListener('click', cleanup);
    document.body.appendChild(exitBtn);
    window.addEventListener('resize', () => {
      camera.aspect = window.innerWidth / window.innerHeight; camera.updateProjectionMatrix();
      renderer.setSize(window.innerWidth, window.innerHeight);
    });
  } else {
    session.addEventListener('end', cleanup);
    await renderer.xr.setSession(session);
  }
  return { scene, camera, look, aimCamera, meshes, panel, openPanel, pressButton, session, end: cleanup };
}
