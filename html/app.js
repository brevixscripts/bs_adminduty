'use strict';

const RES = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'bs_adminduty';
const post = (name, data) => fetch(`https://${RES}/${name}`, {
    method: 'POST', headers: { 'Content-Type': 'application/json; charset=UTF-8' }, body: JSON.stringify(data || {}),
}).then(r => r.json()).catch(() => null);

const $ = (s, r = document) => r.querySelector(s);
const esc = s => String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const pad = n => String(n).padStart(2, '0');

let LOC = {};
const L = (key, ...args) => {
    let i = 0;
    return String(LOC[key] ?? key).replace(/%[sd]/g, () => (args[i] !== undefined ? args[i++] : (i++, '')));
};

const clock = sec => { sec = Math.max(0, Math.floor(sec)); return `${pad(Math.floor(sec / 3600))}:${pad(Math.floor(sec % 3600 / 60))}:${pad(sec % 60)}`; };
const hours = sec => { sec = Math.floor(sec || 0); return L('ui.fmt_hm', Math.floor(sec / 3600), pad(Math.floor(sec % 3600 / 60))); };
const dur = sec => { sec = Math.max(0, Math.floor(sec || 0)); const h = Math.floor(sec / 3600), m = Math.floor(sec % 3600 / 60); return h ? L('ui.fmt_hm', h, pad(m)) : L('ui.fmt_m', m); };
const money = n => '$' + Number(n || 0).toLocaleString();
const initials = s => (String(s || '?').replace(/[^\p{L}\p{N} ]/gu, '').trim().split(/\s+/).slice(0, 2).map(w => w[0]).join('') || '?').toUpperCase();
const avInner = (url, text) => `<b>${esc(initials(text))}</b>${url ? `<img src="${esc(url)}" alt="" onerror="this.remove()">` : ''}`;
const hexRgb = h => { const m = /^#?([\da-f]{2})([\da-f]{2})([\da-f]{2})$/i.exec(h || ''); return m ? `${parseInt(m[1], 16)}, ${parseInt(m[2], 16)}, ${parseInt(m[3], 16)}` : '122, 61, 255'; };

const ICONS = {
    home: '<path d="M3 10.5 12 3l9 7.5V20a1 1 0 0 1-1 1h-5v-6h-6v6H4a1 1 0 0 1-1-1z"/>',
    users: '<circle cx="9" cy="8" r="3.5"/><path d="M2 20v-1a5 5 0 0 1 5-5h4a5 5 0 0 1 5 5v1"/><path d="M16 4.5a3.5 3.5 0 0 1 0 7M22 20v-1a5 5 0 0 0-3-4.6"/>',
    car: '<path d="M5 17h14v-5l-2-5H7l-2 5z"/><path d="M5 12h14"/><circle cx="8" cy="17" r="2"/><circle cx="16" cy="17" r="2"/>',
    globe: '<circle cx="12" cy="12" r="10"/><path d="M2 12h20M12 2a15 15 0 0 1 0 20M12 2a15 15 0 0 0 0 20"/>',
    list: '<path d="M8 6h13M8 12h13M8 18h13M3 6h.01M3 12h.01M3 18h.01"/>',
    key: '<circle cx="7.5" cy="15.5" r="4.5"/><path d="m11 12 10-10M17 6l3 3M14 9l2 2"/>',
    x: '<path d="M18 6 6 18M6 6l12 12"/>',
    search: '<circle cx="11" cy="11" r="7"/><path d="m20 20-3.5-3.5"/>',
    lock: '<rect x="4" y="11" width="16" height="10" rx="2"/><path d="M8 11V7a4 4 0 0 1 8 0v4"/>',
    check: '<path d="M20 6 9 17l-5-5"/>',
    plane: '<path d="M17.8 19.2 16 11l3.5-3.5C21 6 21.5 4 21 3c-1-.5-3 0-4.5 1.5L13 8 4.8 6.2c-.5-.1-.9.1-1.1.5l-.3.5c-.2.5-.1 1 .3 1.3L9 12l-2 3H4l-1 1 3 2 2 3 1-1v-3l3-2 3.5 5.3c.3.4.8.5 1.3.3l.5-.2c.4-.3.6-.7.5-1.2z"/>',
    ghost: '<path d="M9 10h.01M15 10h.01M12 2a8 8 0 0 0-8 8v12l3-3 2.5 2.5L12 19l2.5 2.5L17 19l3 3V10a8 8 0 0 0-8-8z"/>',
    shield: '<path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"/>',
    tag: '<path d="M20.6 13.4 13.4 20.6a2 2 0 0 1-2.8 0L2 12V2h10l8.6 8.6a2 2 0 0 1 0 2.8z"/><path d="M7 7h.01"/>',
    radar: '<circle cx="12" cy="12" r="10"/><circle cx="12" cy="12" r="6"/><circle cx="12" cy="12" r="2"/><path d="M12 12 19 5"/>',
    jump: '<path d="m17 11-5-5-5 5"/><path d="m17 18-5-5-5 5"/>',
    bolt: '<path d="M13 2 3 14h9l-1 8 10-12h-9z"/>',
    heart: '<path d="M20.8 4.6a5.5 5.5 0 0 0-7.8 0L12 5.7l-1-1.1a5.5 5.5 0 0 0-7.8 7.8l1 1.1L12 21l7.8-7.5 1-1.1a5.5 5.5 0 0 0 0-7.8z"/>',
    nav: '<path d="M3 11 22 2l-9 19-2-8z"/>',
    magnet: '<path d="M6 15 3 12a6.36 6.36 0 0 1 9-9l9 9a6.36 6.36 0 0 1-9 9l-3-3"/><path d="m6 15 3-3M9 18l3-3M3 12l4-4M12 21l4-4"/>',
    undo: '<path d="M9 14 4 9l5-5"/><path d="M4 9h10.5a5.5 5.5 0 0 1 0 11H11"/>',
    eye: '<path d="M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7S2 12 2 12z"/><circle cx="12" cy="12" r="3"/>',
    bag: '<path d="M6 2 3 6v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6l-3-4z"/><path d="M3 6h18"/><path d="M16 10a4 4 0 0 1-8 0"/>',
    snow: '<path d="M12 2v20M4.9 6l14.2 12M4.9 18 19.1 6"/>',
    skull: '<circle cx="9" cy="12" r="1"/><circle cx="15" cy="12" r="1"/><path d="M8 20v2h8v-2"/><path d="M16 20a2 2 0 0 0 1.56-3.25 8 8 0 1 0-11.12 0A2 2 0 0 0 8 20"/>',
    msg: '<path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"/>',
    alert: '<path d="M10.3 3.9 1.8 18a2 2 0 0 0 1.7 3h17a2 2 0 0 0 1.7-3L13.7 3.9a2 2 0 0 0-3.4 0z"/><path d="M12 9v4M12 17h.01"/>',
    door: '<path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><path d="m16 17 5-5-5-5"/><path d="M21 12H9"/>',
    ban: '<circle cx="12" cy="12" r="10"/><path d="m4.9 4.9 14.2 14.2"/>',
    money: '<rect x="2" y="6" width="20" height="12" rx="2"/><circle cx="12" cy="12" r="2.5"/><path d="M6 12h.01M18 12h.01"/>',
    briefcase: '<rect x="2" y="7" width="20" height="14" rx="2"/><path d="M16 21V5a2 2 0 0 0-2-2h-4a2 2 0 0 0-2 2v16"/>',
    gift: '<rect x="3" y="8" width="18" height="4" rx="1"/><path d="M12 8v13M19 12v7a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2v-7M7.5 8a2.5 2.5 0 0 1 0-5C11 3 12 8 12 8s1-5 4.5-5a2.5 2.5 0 0 1 0 5"/>',
    crown: '<path d="m2 4 3 12h14l3-12-6 7-4-7-4 7z"/><path d="M5 20h14"/>',
    refresh: '<path d="M21 12a9 9 0 0 0-15.5-6.2L3 8"/><path d="M3 3v5h5"/><path d="M3 12a9 9 0 0 0 15.5 6.2L21 16"/><path d="M16 16h5v5"/>',
    power: '<path d="M18.4 6.6a9 9 0 1 1-12.8 0"/><path d="M12 2v10"/>',
    wrench: '<path d="M14.7 6.3a1 1 0 0 0 0 1.4l1.6 1.6a1 1 0 0 0 1.4 0l3.8-3.8a6 6 0 0 1-7.9 7.9l-6.9 6.9a2.1 2.1 0 0 1-3-3l6.9-6.9a6 6 0 0 1 7.9-7.9z"/>',
    trash: '<path d="M3 6h18M8 6V4h8v2M19 6l-1 14H6L5 6"/>',
    sparkle: '<path d="m12 3 1.9 5.8 5.8 1.9-5.8 1.9L12 18l-1.9-5.4-5.8-1.9 5.8-1.9z"/>',
    mega: '<path d="m3 11 18-5v12L3 14z"/><path d="M11.6 16.8a3 3 0 1 1-5.8-1.6"/>',
    flip: '<path d="M21 12a9 9 0 1 1-3-6.7L21 8"/><path d="M21 3v5h-5"/>',
    clock: '<circle cx="12" cy="12" r="10"/><path d="M12 6v6l4 2"/>',
    send: '<path d="M22 2 11 13"/><path d="M22 2 15 22l-4-9-9-4z"/>',
    pin: '<path d="M20 10c0 6-8 12-8 12s-8-6-8-12a8 8 0 0 1 16 0z"/><circle cx="12" cy="10" r="3"/>',
    copy: '<rect x="9" y="9" width="13" height="13" rx="2"/><path d="M5 15H4a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v1"/>',
    info: '<circle cx="12" cy="12" r="10"/><path d="M12 16v-4M12 8h.01"/>',
    fuel: '<path d="M3 22V4a2 2 0 0 1 2-2h8a2 2 0 0 1 2 2v18"/><path d="M2 22h14M15 10h2a2 2 0 0 1 2 2v3a2 2 0 0 0 4 0V8l-3-3"/><path d="M6 7h6"/>',
};
const ic = (n, c = '') => `<svg class="i ${c}" viewBox="0 0 24 24">${ICONS[n] || ICONS.info}</svg>`;

const S = {
    open: false, st: null, cfg: null, tab: 'overview', sinceLocal: 0,
    roster: [], sel: null, search: '', rosterTimer: null,
    logs: { rows: [], cat: '', search: '', range: '', cats: [], offset: 0, more: false },
    perms: null, draft: {}, permTab: 'matrix', staff: null, eyeOn: true,
    duty: { range: 'week', target: null, data: null },
};
const FEATURE_ORDER = ['noclip', 'invisible', 'godmode', 'names', 'hidetag', 'blips', 'superjump', 'fastrun', 'stamina'];
const CAT_COLORS = { duty: '#34d399', feature: '#38bdf8', teleport: '#22d3ee', monitor: '#a78bfa', player: '#fbbf24', moderation: '#fb7185', economy: '#fde047', vehicle: '#c084fc', world: '#2dd4bf', perms: '#f472b6', security: '#ef4444', system: '#9ca3af' };

const can = perm => !!(S.st && S.st.duty && S.st.perms && S.st.perms[perm]);
const cap = c => !!(S.st && S.st.caps && S.st.caps[c]);
const onDuty = () => !!(S.st && S.st.duty);
const content = () => $('#content');

function toast(text, kind = 'info') { post('toast', { text, kind }); }

function localToast(text, kind = 'info', duration) {
    const el = document.createElement('div');
    el.className = `toast ${kind}`;
    el.innerHTML = `${ic(kind === 'success' ? 'check' : kind === 'error' ? 'alert' : 'info')}<span>${esc(text)}</span>`;
    $('#toasts').appendChild(el);
    setTimeout(() => { el.classList.add('out'); setTimeout(() => el.remove(), 260); }, duration || 4200);
    while ($('#toasts').children.length > 5) $('#toasts').firstChild.remove();
}

let announceTimer;
function showAnnounce(d) {
    const el = $('#announce');
    const map = { announce: ['announce-k', 'mega', L('ui.ann_announce')], warn: ['warn-k', 'alert', L('ui.ann_warn')], dm: ['dm-k', 'msg', L('ui.ann_dm')] };
    const [cls, icon, title] = map[d.kind] || map.announce;
    el.className = `announce ${cls}`;
    el.innerHTML = `<div class="ic">${ic(icon, 'lg')}</div><div><div class="tt">${title}</div><div class="tx">${esc(d.text)}</div><div class="by">${esc(d.name)}</div></div>`;
    el.hidden = false;
    clearTimeout(announceTimer);
    announceTimer = setTimeout(() => { el.hidden = true; }, d.duration || 9000);
}

function placePicker(m, f) {
    const root = $('#f_' + f.k + '_pp', m), hidden = $('#f_' + f.k, m);
    const cats = f.cats || [];
    let cat = 'all', q = '', sel = '';
    root.innerHTML = `<div class="pp-top"><input class="input pp-q" type="text" placeholder="${esc(L('ui.qtp_search'))}" autocomplete="off"></div>
        <div class="pp-cats"></div><div class="pp-grid"></div>
        ${f.coords ? `<div class="pp-xyz"><span>${esc(L('ui.qtp_coords'))}</span><input class="input" data-c="x" placeholder="X"><input class="input" data-c="y" placeholder="Y"><input class="input" data-c="z" placeholder="Z"></div>` : ''}
        <div class="pp-sel"><span>${esc(L('ui.qtp_selected'))}</span><b>-</b></div>`;
    const grid = root.querySelector('.pp-grid'), catBox = root.querySelector('.pp-cats'), selEl = root.querySelector('.pp-sel b');
    const setSel = (v, label) => { sel = v; hidden.value = v; selEl.textContent = label || '-'; draw(); };
    const draw = () => {
        catBox.innerHTML = [{ id: 'all', label: L('ui.qtp_all') }, ...cats].map(c => `<button type="button" class="pp-cat ${c.id === cat ? 'on' : ''}" data-cat="${esc(c.id)}">${esc(c.label)}</button>`).join('');
        const list = f.places.filter(p => (cat === 'all' || p.cat === cat) && (!q || p.label.toLowerCase().includes(q)));
        grid.innerHTML = list.length ? list.map(p => `<button type="button" class="pp-card ${p.id === sel ? 'on' : ''}" data-id="${esc(p.id)}"><b>${esc(p.label)}</b><small>${Math.round(p.x)}, ${Math.round(p.y)}, ${Math.round(p.z)}</small></button>`).join('') : `<div class="pp-empty">${esc(L('ui.qtp_none'))}</div>`;
    };
    root.addEventListener('click', e => {
        const c = e.target.closest('.pp-cat'); if (c) { cat = c.dataset.cat; draw(); return; }
        const p = e.target.closest('.pp-card'); if (p) { const pl = f.places.find(x => x.id === p.dataset.id); setSel(pl.id, pl.label); root.querySelectorAll('[data-c]').forEach(i => { i.value = ''; }); }
    });
    root.querySelector('.pp-q').addEventListener('input', e => { q = e.target.value.trim().toLowerCase(); draw(); });
    const xyz = () => {
        const v = ['x', 'y', 'z'].map(k => parseFloat(root.querySelector(`[data-c="${k}"]`).value.replace(',', '.')));
        if (v.every(n => Number.isFinite(n))) setSel(`c:${v[0]},${v[1]},${v[2]}`, v.map(n => n.toFixed(1)).join(', '));
    };
    root.querySelectorAll('[data-c]').forEach(i => i.addEventListener('input', xyz));
    draw();
}

function ask({ title, text, fields = [], submit, danger = false }) {
    return new Promise(resolve => {
        const m = $('#modal');
        m.innerHTML = `<form class="mbox"><h2>${esc(title)}</h2>${text ? `<p>${esc(text)}</p>` : ''}
            <div class="fields">${fields.map(f => {
                const id = `f_${f.k}`;
                if (f.type === 'places') return `<div class="field"><label>${esc(f.label)}</label><div class="pp" id="${id}_pp"></div><input type="hidden" id="${id}" value=""></div>`;
                let inp;
                if (f.type === 'select') inp = `<select class="select" id="${id}">${f.options.map(o => `<option value="${esc(o.v)}">${esc(o.l)}</option>`).join('')}</select>`;
                else if (f.type === 'textarea') inp = `<textarea class="textarea" id="${id}" maxlength="${f.max || 200}" placeholder="${esc(f.ph || '')}"></textarea>`;
                else inp = `<input class="input" id="${id}" type="${f.type || 'text'}" ${f.min != null ? `min="${f.min}"` : ''} ${f.max != null ? `max="${f.max}"` : ''} value="${esc(f.value ?? '')}" placeholder="${esc(f.ph || '')}" autocomplete="off">`;
                return `<div class="field"><label for="${id}">${esc(f.label)}</label>${inp}</div>`;
            }).join('')}</div>
            <div class="acts"><button type="button" class="btn" data-m="cancel">${esc(L('ui.cancel'))}</button><button type="submit" class="btn ${danger ? 'danger' : 'primary'}">${esc(submit || L('ui.go'))}</button></div></form>`;
        m.hidden = false;
        fields.forEach(f => { if (f.type === 'places') placePicker(m, f); });
        const first = fields.some(f => f.type === 'places') ? null : m.querySelector('input:not([type=hidden]),textarea,select'); if (first) setTimeout(() => first.focus(), 30);
        const done = v => { m.hidden = true; m.innerHTML = ''; S.modalCancel = null; resolve(v); };
        S.modalCancel = () => done(null);
        m.querySelector('[data-m="cancel"]').onclick = () => done(null);
        m.querySelector('form').onsubmit = e => {
            e.preventDefault();
            const out = {};
            fields.forEach(f => { out[f.k] = $('#f_' + f.k, m).value; });
            done(out);
        };
    });
}

const TABS = [
    { id: 'overview', icon: 'home' },
    { id: 'players', icon: 'users', perm: 'menu' },
    { id: 'self', icon: 'bolt', perm: 'menu' },
    { id: 'vehicle', icon: 'car', perm: 'menu' },
    { id: 'world', icon: 'globe', perm: 'menu' },
    { id: 'dutytime', icon: 'clock', perm: 'menu' },
    { id: 'logs', icon: 'list', perm: 'logs.view', group: true },
    { id: 'perms', icon: 'key', perm: 'perms.manage' },
];

function setRank() {
    const c = (S.st && S.st.color) || '#7a3dff';
    document.documentElement.style.setProperty('--rank', c);
    document.documentElement.style.setProperty('--rank-rgb', hexRgb(c));
}

function renderTop() {
    const st = S.st || {};
    $('#top-mid').innerHTML = `
        <span class="pill rankchip">${ic('crown', 'sm')} ${esc(st.rankLabel || '-')}</span>
        <span class="dutychip ${st.duty ? 'on' : ''}"><span class="dot"></span>${esc(st.duty ? L('ui.on_duty') : L('ui.off_duty'))}
            ${st.duty ? '<span class="mono" data-timer style="color:var(--text-2)">00:00:00</span>' : ''}</span>`;
    $('#btn-close').innerHTML = ic('x');
}

function renderRail() {
    let html = '';
    for (const t of TABS) {
        if (t.group) html += `<div class="grp">${esc(L('ui.group_system'))}</div>`;
        const locked = t.id !== 'overview' && (!onDuty() || (t.perm && !can(t.perm)));
        html += `<button class="nav ${S.tab === t.id ? 'act' : ''} ${locked ? 'na' : ''}" data-act="tab" data-tab="${t.id}">${ic(t.icon)}<span>${esc(L('ui.tab_' + t.id))}</span>${locked ? ic('lock', 'sm lk') : ''}</button>`;
    }
    html += `<div class="sp"></div><div class="me"><small>${esc((S.st && S.st.rankLabel) || '')}</small><b>${esc((S.st && S.st.name) || '')}</b></div>`;
    $('#rail').innerHTML = html;
}

function lockWall(title, text) {
    return `<div class="lockwall">${ic('lock')}<b>${esc(title)}</b><span>${esc(text)}</span></div>`;
}

async function renderTab() {
    stopRosterTimer();
    const c = content();
    c.classList.remove('noscroll');
    const t = TABS.find(x => x.id === S.tab) || TABS[0];
    if (t.id !== 'overview') {
        if (!onDuty()) { c.innerHTML = lockWall(L('ui.lock_off_title'), L('ui.lock_off_text')); return; }
        if (t.perm && !can(t.perm)) { c.innerHTML = lockWall(L('ui.lock_perm_title'), L('ui.lock_perm_text', t.perm)); return; }
    }
    const tab = { overview: tabOverview, players: tabPlayers, self: tabSelf, vehicle: tabVehicle, world: tabWorld, dutytime: tabDuty, logs: tabLogs, perms: tabPerms }[t.id];
    await tab();
    tickTimers();
}

function go(tab) { S.tab = tab; renderRail(); renderTab(); }
function renderAll() { setRank(); renderTop(); renderRail(); renderTab(); }

function elapsed() { return S.st && S.st.duty ? (Date.now() - S.sinceLocal) / 1000 : 0; }
function tickTimers() {
    const t = clock(elapsed());
    document.querySelectorAll('[data-timer]').forEach(e => { e.textContent = t; });
}
setInterval(tickTimers, 1000);

function renderQuick(m) {
    const q = $('#quick');
    if (!m.on) { q.hidden = true; return; }
    q.innerHTML = `<div class="qh"><span>${esc(L('ui.quick_title'))}</span><b>${esc(m.title || '')}</b></div>` +
        m.modes.map((x, i) => `<div class="qm ${x.danger ? 'danger' : ''} ${i === m.index - 1 ? 'act' : ''}">${ic(x.icon)}<span>${esc(x.label)}</span>${x.on !== undefined && x.on !== null ? `<em class="qs ${x.on ? 'on' : ''}">${esc(x.on ? L('ui.on') : L('ui.off'))}</em>` : ''}</div>`).join('') +
        `<div class="qf"><div class="qr"><kbd>${esc(L('ui.wheel'))}</kbd><span>${esc(L('ui.switch'))}</span></div><div class="qr"><kbd>${esc(L('ui.lmb'))}</kbd><span>${esc(m.self ? L('ui.toggle') : L('ui.execute'))}</span></div><div class="qr"><kbd>${esc(L('ui.release'))}</kbd><span>${esc(m.self ? L('ui.release_close') : L('ui.release_cancel'))}</span></div></div>`;
    q.hidden = false;
}

async function tabOverview() {
    const on = onDuty();
    if (on && S.ov) drawOverview(S.ov);
    const ov = on ? await post('overview') : null;
    S.ov = ov;
    if (S.tab !== 'overview') return;
    drawOverview(ov);
}

function drawOverview(ov) {
    const st = S.st, on = onDuty();
    const staff = (ov && ov.staff) || [];
    const sess = (ov && ov.session) || {};
    const quick = on ? FEATURE_ORDER.filter(k => can('self.' + k) && S.cfg.features[k]).map(k => {
        const f = S.cfg.features[k]; const act = st.features && st.features[k];
        return `<button class="btn sm ${act ? 'primary' : ''}" data-act="feat" data-name="${k}" data-feat>${ic(f.icon, 'sm')}${esc(f.label)}</button>`;
    }).join('') : '';

    content().innerHTML = `
        <div class="pagehead"><div><div class="h1">${esc(L('ui.welcome', st.name))}</div><div class="sub">${esc(on ? L('ui.welcome_on') : L('ui.welcome_off'))}</div></div></div>
        <div class="grid g-over">
            <div class="grid">
                <div class="card duty">
                    <div class="ring ${on ? 'on' : ''}" data-act="duty" role="button" title="${esc(L('ui.duty_toggle'))}"><div class="core">${ic('power')}</div></div>
                    <div class="st" style="color:${on ? 'var(--emerald)' : 'var(--text-2)'}">${esc(on ? L('ui.on_duty') : L('ui.off_duty'))}</div>
                    ${on ? '<div class="tm" data-timer>00:00:00</div>' : `<small class="sub">${esc(L('ui.duty_hint'))}</small>`}
                </div>
                ${on ? `<div class="card"><h3>${ic('bolt', 'sm')} ${esc(L('ui.quick_toggles'))}</h3><div class="filters">${quick || `<span class="sub">${esc(L('ui.no_features'))}</span>`}</div></div>` : ''}
            </div>
            <div class="grid">
                ${on ? `<div class="grid g4">
                    <div class="stat"><small>${esc(L('ui.stat_online'))}</small><b>${ov ? ov.online : '-'}</b><span>/ ${ov ? ov.maxClients : '-'}</span></div>
                    <div class="stat"><small>${esc(L('ui.stat_on_duty'))}</small><b>${staff.length}</b><span>${esc(L('ui.stat_admin'))}</span></div>
                    <div class="stat"><small>${esc(L('ui.stat_today'))}</small><b>${hours(sess.today)}</b><span>${esc(L('ui.stat_with_current'))}</span></div>
                    <div class="stat"><small>${esc(L('ui.stat_total'))}</small><b>${hours(sess.total)}</b><span>${esc(L('ui.stat_total_sub'))}</span></div>
                </div>` : ''}
                <div class="card"><h3>${ic('shield', 'sm')} ${esc(L('ui.on_duty_admins'))}</h3>
                    ${staff.length ? staff.map(s => `<div class="row"><div class="avatar" style="--c:${s.color};--c-rgb:${hexRgb(s.color)}">${avInner(s.avatar, s.name)}</div>
                        <div class="grow"><b>${esc(s.name)}</b><small>ID ${s.id}</small></div><span class="pill" style="--c:${s.color};--c-rgb:${hexRgb(s.color)}">${esc(s.label)}</span></div>`).join('')
                        : `<div class="empty">${esc(on ? L('ui.alone') : L('ui.go_on_duty_for_data'))}</div>`}
                </div>
                ${ov && ov.recent && ov.recent.length ? `<div class="card"><h3>${ic('list', 'sm')} ${esc(L('ui.recent_events'))}</h3>${ov.recent.map(logRow).join('')}</div>` : ''}
            </div>
        </div>`;
}

const PLAYER_ACTIONS = [
    { g: 'teleport', items: [
        { id: 'goto', icon: 'nav', perm: 'player.goto' },
        { id: 'bring', icon: 'magnet', perm: 'player.bring' },
        { id: 'return', icon: 'undo', perm: 'player.return' } ] },
    { g: 'monitor', items: [
        { id: 'spectate', icon: 'eye', perm: 'player.spectate' },
        { id: 'inventory', icon: 'bag', perm: 'player.inventory', cap: 'inventory' },
        { id: 'heal', icon: 'heart', perm: 'player.heal' } ] },
    { g: 'state', items: [
        { id: 'freeze', icon: 'snow', perm: 'player.freeze' },
        { id: 'kill', icon: 'skull', perm: 'player.kill', danger: true, confirm: true },
        { id: 'message', icon: 'msg', perm: 'player.message',
            ask: () => ({ title: L('ui.act_message'), submit: L('ui.send'), fields: [{ k: 'text', label: L('ui.message'), type: 'textarea', ph: L('ui.message_ph') }] }) } ] },
    { g: 'punish', items: [
        { id: 'kick', icon: 'door', perm: 'player.kick', danger: true, cap: 'kick',
            ask: () => ({ title: L('ui.kick_title'), submit: 'Kick', danger: true, fields: [{ k: 'reason', label: L('ui.reason'), type: 'textarea', ph: L('ui.min3') }] }) },
        { id: 'jail', icon: 'lock', perm: 'player.jail', danger: true, cap: 'jail',
            ask: () => ({ title: L('ui.jail_title'), submit: 'Jail', danger: true, fields: [{ k: 'minutes', label: L('ui.minutes'), type: 'number', min: 1, value: 15 }, { k: 'reason', label: L('ui.reason'), type: 'textarea', ph: L('ui.min3') }] }) },
        { id: 'unjail', icon: 'undo', perm: 'player.jail', cap: 'jail' },
        { id: 'ban', icon: 'ban', perm: 'player.ban', danger: true, cap: 'ban', dyn: 'ban' } ] },
    { g: 'economy', items: [
        { id: 'givemoney', icon: 'money', perm: 'eco.money', cap: 'money',
            ask: () => ({ title: L('ui.money_title'), submit: L('ui.execute_btn'), fields: [
                { k: 'account', label: L('ui.account'), type: 'select', options: [{ v: 'money', l: L('ui.acc_cash') }, { v: 'bank', l: L('ui.acc_bank') }, { v: 'black_money', l: L('ui.acc_black') }] },
                { k: 'mode', label: L('ui.action'), type: 'select', options: [{ v: 'add', l: L('ui.mode_add') }, { v: 'remove', l: L('ui.mode_remove') }, { v: 'set', l: L('ui.mode_set') }] },
                { k: 'amount', label: L('ui.amount'), type: 'number', min: 0, ph: '0' }] }) },
        { id: 'setjob', icon: 'briefcase', perm: 'player.setjob', cap: 'setjob',
            ask: () => ({ title: L('ui.job_title'), submit: L('ui.set'), fields: [{ k: 'job', label: L('ui.job_name'), ph: 'police' }, { k: 'grade', label: L('ui.job_grade'), type: 'number', min: 0, value: 0 }] }) },
        { id: 'giveitem', icon: 'gift', perm: 'player.giveitem', cap: 'giveitem',
            ask: () => ({ title: L('ui.item_title'), submit: L('ui.give'), fields: [{ k: 'item', label: L('ui.item_name'), ph: 'water' }, { k: 'count', label: L('ui.count'), type: 'number', min: 1, value: 1 }] }) } ] },
    { g: 'rank', items: [{ id: 'setgroup', icon: 'crown', perm: 'player.setgroup', cap: 'setgroup', dyn: 'group' }] },
];

const pingCls = p => p < 80 ? 'ping-good' : p < 160 ? 'ping-mid' : 'ping-bad';
const hpColor = v => v > 60 ? 'var(--emerald)' : v > 30 ? 'var(--amber)' : 'var(--rose)';

async function loadRoster() { S.roster = (await post('roster')) || []; if (!Array.isArray(S.roster)) S.roster = []; }
function stopRosterTimer() { clearInterval(S.rosterTimer); S.rosterTimer = null; }

async function tabPlayers() {
    const c = content(); c.classList.add('noscroll');
    c.innerHTML = `<div class="pagehead"><div><div class="h1">${esc(L('ui.tab_players'))}</div><div class="sub" id="pl-count"></div></div></div>
        <div class="card listcard" style="flex:1">
            <div class="tools"><div class="search" style="flex:1">${ic('search', 'sm')}<input class="input" id="pl-search" placeholder="${esc(L('ui.pl_search'))}" value="${esc(S.search)}" autocomplete="off"></div>
                <button class="btn" data-act="plrefresh">${ic('refresh', 'sm')}</button></div>
            <div class="scroll" id="pl-list"></div>
        </div>`;
    $('#pl-search').oninput = e => { S.search = e.target.value; drawPlayers(); };
    if (S.roster.length) drawPlayers();
    await loadRoster();
    if (S.tab !== 'players') return;
    drawPlayers();
    S.rosterTimer = setInterval(async () => { await loadRoster(); if (S.tab === 'players' && !S.modalOpen) drawPlayers(); }, 2500);
}

function playerRow(p) {
    return `<div class="prow ${S.sel === p.id ? 'sel' : ''}" data-act="selp" data-id="${p.id}">
            <span class="idtag">${p.id}</span>
            <span class="nm"><b>${esc(p.name)}</b><small>${esc(p.char || L('ui.no_character'))}</small></span>
            <span class="nm"><b style="font-weight:500">${esc(p.job)}</b><small>${esc(p.grade)}</small></span>
            <span><span class="num" style="font-size:11px">${p.hp}%</span><div class="mini" style="--bar:${hpColor(p.hp)}"><i style="width:${Math.min(100, p.hp)}%"></i></div></span>
            <span class="num ${pingCls(p.ping)}">${p.ping}</span>
            <span>${p.rank ? ic('crown', 'sm') : p.frozen ? ic('snow', 'sm') : ''}</span></div>`;
}

function drawPlayers() {
    const box = $('#pl-list'); if (!box) return;
    const q = S.search.trim().toLowerCase();
    const list = S.roster.filter(p => !q || [p.id, p.name, p.char, p.job, p.group].join(' ').toLowerCase().includes(q));
    $('#pl-count').textContent = L('ui.pl_count', S.roster.length) + (q ? ' · ' + L('ui.pl_hits', list.length) : '') + ' · ' + L('ui.pl_hint');

    const rows = list.map(p => ({ id: p.id, html: playerRow(p) }));
    const sig = rows.map(r => r.id).join(',') + '|' + S.sel;
    const els = box.querySelectorAll('.prow[data-id]');

    if (box._sig === sig && els.length === rows.length) {
        rows.forEach((r, i) => {
            if (els[i]._h !== r.html) {
                const t = document.createElement('div'); t.innerHTML = r.html;
                const n = t.firstElementChild; n._h = r.html; els[i].replaceWith(n);
            }
        });
        return;
    }
    const keep = box.scrollTop;
    box.innerHTML = `<div class="prow head"><span>ID</span><span>${esc(L('ui.col_player'))}</span><span>${esc(L('ui.col_job'))}</span><span>${esc(L('ui.col_hp'))}</span><span>Ping</span><span></span></div>` +
        (rows.length ? rows.map(r => r.html).join('') : `<div class="empty">${esc(L('ui.no_results'))}</div>`);
    box.querySelectorAll('.prow[data-id]').forEach((el, i) => { el._h = rows[i].html; });
    box._sig = sig;
    box.scrollTop = keep;
}

const sexLabel = s => s === 'm' || s === 'M' ? L('ui.male') : s === 'f' || s === 'F' ? L('ui.female') : (s || '-');

function copyText(text) {
    const done = () => toast(L('ui.copied'), 'success');
    if (navigator.clipboard && navigator.clipboard.writeText) navigator.clipboard.writeText(text).then(done, () => fallbackCopy(text, done));
    else fallbackCopy(text, done);
}
function fallbackCopy(text, done) {
    const t = document.createElement('textarea'); t.value = text; document.body.appendChild(t); t.select();
    try { document.execCommand('copy'); done(); } catch (e) { toast(L('ui.copy_failed'), 'error'); }
    t.remove();
}

function kv(label, value, opt = {}) {
    if (value === undefined || value === null || value === '') value = '-';
    const copy = opt.copy && value !== '-' ? `<button class="cp" data-act="copy" data-v="${esc(value)}" title="${esc(L('ui.copy'))}">${ic('copy', 'sm')}</button>` : '';
    return `<div class="kv2"><span class="k">${esc(label)}</span><span class="v ${opt.mono ? 'mono' : ''} ${opt.cls || ''}" ${opt.live ? `data-live="${opt.live}"` : ''}>${esc(value)}</span>${copy}</div>`;
}

function fmtDate(t) { const d = new Date(t * 1000); return [`${pad(d.getHours())}:${pad(d.getMinutes())}:${pad(d.getSeconds())}`, `${pad(d.getMonth() + 1)}.${pad(d.getDate())}.`]; }

function historyHtml() {
    const h = S.pm && S.pm.history;
    const title = k => `<h3>${ic('alert', 'sm')} ${esc(L(k))}</h3>`;
    if (!h) return `<section class="card wide">${title('ui.history')}<div class="empty">${esc(L('ui.loading'))}</div></section>`;
    if (h.denied) return `<section class="card wide">${title('ui.history')}<div class="lockwall" style="padding:22px">${ic('lock')}<span>${esc(L('ui.history_denied'))}</span></div></section>`;

    const fmt = t => { const [tm, dt] = fmtDate(t); return `${dt} ${tm}`; };
    const hasBans = Array.isArray(h.bans) && cap('banhistory');
    const bans = !hasBans ? '' : h.bans.length ? h.bans.map(b => {
        const perm = !b.exp, expired = b.exp && b.exp * 1000 < Date.now();
        const active = b.active !== 0 && (perm || !expired);
        const st = b.active === 0 ? [L('ui.ban_lifted'), 'var(--muted)', 'var(--text-rgb)'] : perm ? [L('ui.ban_perm'), 'var(--rose)', 'var(--rose-rgb)'] : expired ? [L('ui.ban_expired'), 'var(--muted)', 'var(--text-rgb)'] : [L('ui.ban_active'), 'var(--rose)', 'var(--rose-rgb)'];
        return `<div class="hrow"><div class="grow"><b>#${esc(b.ban_id)} · ${esc(b.reason || '-')}</b><small>${fmt(b.at)} · ${esc(b.banned_by || '?')}${perm ? '' : ' · ' + esc(L('ui.expires')) + ': ' + fmt(b.exp)}</small></div>
            <span class="pill" style="--c:${st[1]};--c-rgb:${st[2]}">${st[0]}</span>
            ${active && can('player.ban') && cap('unban') ? `<button class="btn sm" data-act="unban" data-id="${b.ban_id}">${esc(L('ui.unban'))}</button>` : ''}</div>`;
    }).join('') : `<div class="empty">${esc(L('ui.no_bans'))}</div>`;

    const c = h.counts || {};
    const chips = [['kick', 'Kick'], ['ban', 'Ban'], ['kill', 'Kill'], ['freeze', 'Freeze']].filter(([k]) => (k !== 'ban' && k !== 'kick') || cap(k)).map(([k, l]) => `<div class="chip"><small>${l}</small><b>${c[k] || 0}</b></div>`).join('');
    const acts = (h.actions || []).length ? h.actions.map(a => {
        const col = CAT_COLORS[a.category] || '#999';
        return `<div class="hrow"><div class="grow"><b><code>${esc(a.action)}</code> <span class="pill" style="--c:${col};--c-rgb:${hexRgb(col)}">${esc(a.category)}</span></b><small>${fmt(a.t)} · ${esc(a.admin || '?')}${a.details ? ' · ' + esc(a.details) : ''}</small></div></div>`;
    }).join('') : `<div class="empty">${esc(L('ui.no_actions'))}</div>`;

    return `${hasBans ? `<section class="card wide"><h3>${ic('ban', 'sm')} ${esc(L('ui.ban_history'))} (${h.bans.length})</h3><div class="hlist">${bans}</div></section>` : ''}
        <section class="card wide">${title('ui.mod_history')}<div class="kv" style="grid-template-columns:repeat(auto-fit,minmax(70px,1fr));margin-bottom:10px">${chips}</div><div class="hlist">${acts}</div></section>`;
}

function renderPlayerModal(info) {
    const modal = $('#pmodal');
    const wasShown = !!modal.querySelector('.pm-body');
    const keep = wasShown ? modal.querySelector('.pm-body').scrollTop : 0;
    const st = info.status, I = info.identity, J = info.job, A = info.accounts;

    const groups = PLAYER_ACTIONS.map(g => {
        const items = g.items.filter(a => !a.cap || cap(a.cap));
        if (!items.length) return '';
        return `<div class="agroup"><h4>${esc(L('ui.ag_' + g.g))}</h4><div class="abtns">${items.map(a => {
            const ok = can(a.perm);
            const label = a.id === 'freeze' && info.frozen ? L('ui.act_unfreeze') : L('ui.act_' + a.id);
            return `<button class="abtn ${a.danger ? 'danger' : ''}" data-act="pa" data-a="${a.id}" data-id="${info.id}" ${ok ? '' : `disabled title="${esc(L('ui.no_perm'))}"`}>${ic(a.icon)}<span>${esc(label)}</span>${ok ? '' : ic('lock', 'lk')}</button>`;
        }).join('')}</div></div>`;
    }).join('');

    const ids = info.canIds
        ? (info.identifiers || []).map(x => kv(x.kind, x.value, { mono: true, copy: true })).join('') + kv('IP', info.ip, { mono: true, copy: true })
        : `<div class="lockwall" style="padding:22px">${ic('lock')}<span>${esc(L('ui.ids_denied'))}</span></div>`;

    const pills = `<span class="pill">${esc(info.group)}</span>
        ${info.staffRank ? `<span class="pill" style="--c:var(--rank);--c-rgb:var(--rank-rgb)">${ic('crown', 'sm')} ${esc(info.staffRank)} · ${info.adminRank ? 'ON' : 'OFF'} duty</span>` : ''}
        ${info.frozen ? `<span class="pill" style="--c:var(--sky);--c-rgb:var(--sky-rgb)">${ic('snow', 'sm')} ${esc(L('ui.frozen'))}</span>` : ''}`;

    const identityCard = I ? `<section class="card"><h3>${ic('users', 'sm')} ${esc(L('ui.character'))}</h3>
        ${kv(L('ui.dob'), I.dob)}${kv(L('ui.sex'), I.sex ? sexLabel(I.sex) : null)}${kv(L('ui.height'), I.height ? I.height + ' cm' : null)}${kv(L('ui.phone'), I.phone)}</section>` : '';
    const jobCard = J ? `<section class="card"><h3>${ic('briefcase', 'sm')} ${esc(L('ui.job'))}</h3>
        ${kv(L('ui.job'), J.label || J.name)}${kv('ID', J.name, { mono: true })}${kv(L('ui.grade'), J.gradeLabel)}${kv(L('ui.grade_level'), J.grade, { mono: true })}
        ${kv('Duty', J.onDuty === undefined || J.onDuty === null ? null : (J.onDuty ? 'ON duty' : 'OFF duty'), { cls: J.onDuty ? 'ok' : '' })}</section>` : '';
    const accCard = A ? `<section class="card"><h3>${ic('money', 'sm')} ${esc(L('ui.accounts'))}</h3>
        ${kv(L('ui.acc_cash'), money(A.money), { mono: true })}${kv(L('ui.acc_bank'), money(A.bank), { mono: true })}${kv(L('ui.acc_black'), money(A.black), { mono: true })}
        ${kv(L('ui.total'), money((A.money || 0) + (A.bank || 0)), { mono: true })}</section>` : '';

    modal.innerHTML = `<div class="pm-win ${wasShown ? 'static' : ''}">
        <div class="pm-head">
            <div class="avatar" style="width:50px;height:50px;border-radius:12px;font-size:16px;--c:${info.adminRank ? 'var(--rank)' : 'var(--text-2)'}">${avInner(info.avatar, info.char || info.name)}</div>
            <div style="flex:1;min-width:0"><div class="h1" style="white-space:nowrap;overflow:hidden;text-overflow:ellipsis">${esc(info.name)}</div>
                <div class="sub">${esc(info.char || L('ui.no_character'))} · ID <b class="mono">${info.id}</b> · ping <b class="${pingCls(info.ping)} mono" data-live="ping">${info.ping} ms</b></div></div>
            <div class="pm-pills">${pills}</div>
            <button class="icon-btn" data-act="closepm">${ic('x')}</button>
        </div>
        <div class="pm-body"><div class="pm-grid">
            <section class="card"><h3>${ic('heart', 'sm')} ${esc(L('ui.status'))}</h3>
                <div class="meter" style="margin-bottom:6px"><span>HP</span><div class="tr"><div class="fl" id="pm-hp" style="width:${Math.min(100, st.hp)}%;--bar:${hpColor(st.hp)}"></div></div><span class="vl" id="pm-hpv">${st.hp}%</span></div>
                <div class="meter" style="margin-bottom:10px"><span>AR</span><div class="tr"><div class="fl" id="pm-ar" style="width:${Math.min(100, st.armor)}%;--bar:var(--sky)"></div></div><span class="vl" id="pm-arv">${st.armor}%</span></div>
                ${kv(L('ui.position'), `${st.x}, ${st.y}, ${st.z}`, { mono: true, copy: true, live: 'pos' })}${kv(L('ui.heading'), st.heading + '°', { mono: true, live: 'heading' })}
                ${kv('Routing bucket', st.bucket, { mono: true, live: 'bucket' })}${kv(L('ui.plate'), st.plate, { live: 'plate' })}${kv(L('ui.online_time'), st.online != null ? hours(st.online) : null, { live: 'online' })}</section>
            ${identityCard}${jobCard}${accCard}
            <section class="card wide"><h3>${ic('tag', 'sm')} ${esc(L('ui.identifiers'))}</h3><div class="pm-ids">${ids}</div></section>
            ${historyHtml()}
            <section class="card wide"><h3>${ic('bolt', 'sm')} ${esc(L('ui.actions'))}</h3><div class="pm-actions">${groups}</div></section>
        </div></div></div>`;
    modal.querySelector('.pm-body').scrollTop = keep;
}

async function refreshPlayerModal() {
    const id = S.pm && S.pm.id;
    if (!id) return;
    const info = await post('playerInfo', { id });
    if (!S.pm || S.pm.id !== id) return;
    if (!info || !info.status) {
        $('#pmodal').innerHTML = `<div class="pm-win" style="height:auto">${lockWall(L('ui.player_gone'), L('ui.player_gone_text'))}<div style="padding:0 0 22px;text-align:center"><button class="btn" data-act="closepm">${esc(L('ui.close'))}</button></div></div>`;
        clearInterval(S.pm.timer);
        return;
    }
    S.pm.info = info;
    const sig = JSON.stringify({ ...info, status: null, ping: null });
    const rendered = !!$('#pmodal .pm-body');
    if (!rendered || S.pm.sig !== sig) {
        const selecting = rendered && String(window.getSelection ? window.getSelection() : '').length > 0;
        if (!selecting) { S.pm.sig = sig; renderPlayerModal(info); } else updateLive(info);
    } else updateLive(info);
}

function updateLive(info) {
    const st = info.status, root = $('#pmodal');
    const set = (k, v, cls) => {
        const e = root.querySelector('[data-live="' + k + '"]'); if (!e) return;
        const t = String(v); if (e.textContent !== t) e.textContent = t;
        if (cls !== undefined) e.className = e.className.replace(/ping-(good|mid|bad)/g, '').trim() + ' ' + cls;
        if (k === 'pos') { const cp = e.parentElement.querySelector('.cp'); if (cp) cp.dataset.v = t; }
    };
    set('ping', info.ping + ' ms', pingCls(info.ping));
    set('pos', `${st.x}, ${st.y}, ${st.z}`);
    set('heading', st.heading + '°');
    set('bucket', st.bucket);
    set('plate', st.plate || '-');
    set('online', st.online != null ? hours(st.online) : '-');
    const bar = (id, vid, v, color) => {
        const f = root.querySelector('#' + id), l = root.querySelector('#' + vid);
        if (f) { f.style.width = Math.min(100, v) + '%'; if (color) f.style.setProperty('--bar', color); }
        if (l) l.textContent = v + '%';
    };
    bar('pm-hp', 'pm-hpv', st.hp, hpColor(st.hp));
    bar('pm-ar', 'pm-arv', st.armor);
}

function openPlayerModal(id) {
    closePlayerModal();
    S.sel = id;
    S.pm = { id, info: null, history: null, timer: null };
    const m = $('#pmodal');
    m.innerHTML = `<div class="pm-win"><div class="empty">${esc(L('ui.loading'))}</div></div>`;
    m.hidden = false;
    refreshPlayerModal();
    loadHistory(id);
    S.pm.timer = setInterval(() => { if (!S.modalOpen && $('#modal').hidden) refreshPlayerModal(); }, 2000);
}

function loadHistory(id) {
    post('playerHistory', { id }).then(h => { if (S.pm && S.pm.id === id) { S.pm.history = h || {}; if (S.pm.info) renderPlayerModal(S.pm.info); } });
}

function closePlayerModal() {
    if (S.pm) clearInterval(S.pm.timer);
    S.pm = null; S.sel = null;
    const m = $('#pmodal'); if (m) { m.hidden = true; m.innerHTML = ''; }
    if (S.tab === 'players' && $('#pl-list')) drawPlayers();
}

async function playerAction(id, aid) {
    const def = PLAYER_ACTIONS.flatMap(g => g.items).find(a => a.id === aid);
    const p = S.roster.find(x => x.id === id) || (S.pm && S.pm.info && S.pm.info.id === id ? { id, name: S.pm.info.name, group: S.pm.info.group } : null);
    if (!def || !p) return;
    let data = {};

    S.modalOpen = true;
    try {
        const who = `${p.name} (#${p.id})`;
        if (def.confirm && !(await ask({ title: L('ui.act_' + def.id), text: `${L('ui.confirm_' + def.id)} ${who}`, submit: L('ui.yes'), danger: true }))) return;
        if (def.ask) { data = await ask({ ...def.ask(), text: who }); if (!data) return; }
        if (def.dyn === 'ban') {
            data = await ask({ title: L('ui.ban_title'), text: who, submit: 'Ban', danger: true, fields: [
                { k: 'duration', label: L('ui.duration'), type: 'select', options: S.cfg.banDurations.map(d => ({ v: d.value, l: d.label })) },
                { k: 'reason', label: L('ui.reason'), type: 'textarea', ph: L('ui.min3') }] });
            if (!data) return;
        }
        if (def.dyn === 'group') {
            const mine = (S.st && S.st.level) || 0;
            const opts = [{ v: 'user', l: L('ui.rank_none') }].concat(Object.entries(S.cfg.ranks).filter(([, r]) => r.level < mine).sort((a, b) => a[1].level - b[1].level).map(([k, r]) => ({ v: k, l: `${r.label} (${k})` })));
            data = await ask({ title: L('ui.rank_title'), text: `${who} - ${L('ui.current')}: ${p.group}`, submit: L('ui.change'), fields: [{ k: 'group', label: L('ui.new_rank'), type: 'select', options: opts }] });
            if (!data) return;
        }
    } finally { S.modalOpen = false; }

    const res = await post('action', { action: aid, target: id, data });
    toast((res && res.msg) || L('ui.error'), res && res.ok ? 'success' : 'error');
    if (res && res.ok) {
        if (aid === 'spectate') post('close');
        setTimeout(async () => { await loadRoster(); if (S.tab === 'players') drawPlayers(); refreshPlayerModal(); }, 350);
    }
}

async function tabSelf() {
    const st = S.st;
    const cards = FEATURE_ORDER.filter(k => S.cfg.features[k]).map(k => {
        const f = S.cfg.features[k], ok = can('self.' + k), act = st.features && st.features[k];
        return `<button class="feat ${act ? 'on' : ''} ${ok ? '' : 'lock'}" data-act="feat" data-name="${k}" ${ok ? '' : 'disabled'}>
            <div class="top2"><div class="fi">${ic(f.icon, 'lg')}</div>${ok ? '<div class="sw"></div>' : ic('lock', 'sm')}</div>
            <b>${esc(f.label)}</b><small>${esc(f.desc)}</small></button>`;
    }).join('');

    content().innerHTML = `
        <div class="pagehead"><div><div class="h1">${esc(L('ui.tab_self'))}</div><div class="sub">${esc(L('ui.self_sub'))}</div></div></div>
        <div class="grid g4">${cards}</div>
        <div class="grid g2" style="margin-top:14px">
            <div class="card"><h3>${ic('nav', 'sm')} Teleport</h3>
                <button class="btn wide" data-act="tpwp" ${can('self.teleport') ? '' : 'disabled'}>${ic('pin', 'sm')} ${esc(L('ui.tp_waypoint'))}</button>
                <div style="display:grid;grid-template-columns:repeat(3,1fr);gap:8px;margin-top:10px">
                    <input class="input" id="tp-x" type="number" step="any" placeholder="X"><input class="input" id="tp-y" type="number" step="any" placeholder="Y"><input class="input" id="tp-z" type="number" step="any" placeholder="Z"></div>
                <button class="btn wide" style="margin-top:8px" data-act="tpxyz" ${can('self.teleport') ? '' : 'disabled'}>${ic('nav', 'sm')} ${esc(L('ui.tp_coords'))}</button></div>
            <div class="card"><h3>${ic('heart', 'sm')} ${esc(L('ui.misc'))}</h3>
                <button class="btn wide" data-act="healself" ${can('player.heal') ? '' : 'disabled'}>${ic('heart', 'sm')} ${esc(L('ui.heal_self'))}</button>
                ${S.cfg.eyeEnabled ? `<div class="row" style="margin-top:10px"><div class="grow"><b>Target Eye</b><small>${esc(L('ui.eye_sub'))}</small></div><button class="sw ${S.eyeOn ? 'on' : ''}" data-act="eyetoggle" style="cursor:pointer"></button></div>` : ''}</div>
        </div>`;
}

function refreshFeatureCards() {
    const f = (S.st && S.st.features) || {};
    document.querySelectorAll('.feat[data-name]').forEach(el => el.classList.toggle('on', !!f[el.dataset.name]));
    document.querySelectorAll('[data-feat]').forEach(el => el.classList.toggle('primary', !!f[el.dataset.name]));
}

const POPULAR = ['adder', 'zentorno', 'sultan', 'kuruma', 'bati', 'sanchez', 'buzzard', 'police', 'ambulance', 'mesa'];
let VSLIST = [], VSPAGE = 50, VSFILTER = 'all';
const VS_FILTERS = ['all', 'driven', 'empty', 'owned', 'unowned', 'near'];

async function tabVehicle() {
    const btn = (a, icon, perm, cls = '') => `<button class="btn ${cls}" data-act="veh" data-a="${a}" ${can(perm) ? '' : 'disabled'}>${ic(icon, 'sm')} ${esc(L('ui.veh_' + a))}</button>`;
    content().innerHTML = `
        <div class="pagehead"><div><div class="h1">${esc(L('ui.tab_vehicle'))}</div><div class="sub">${esc(L('ui.veh_sub'))}</div></div></div>
        <div class="grid g2">
            <div class="card"><h3>${ic('car', 'sm')} ${esc(L('ui.veh_spawn'))}</h3>
                <div style="display:flex;gap:8px"><input class="input" id="veh-model" placeholder="${esc(L('ui.veh_model_ph'))}" autocomplete="off">
                <button class="btn primary" data-act="vspawn" ${can('vehicle.spawn') ? '' : 'disabled'}>${ic('car', 'sm')} Spawn</button></div>
                <div class="chips2">${POPULAR.map(m => `<button class="fchip" data-act="vpick" data-m="${m}">${m}</button>`).join('')}</div></div>
            <div class="card"><h3>${ic('wrench', 'sm')} ${esc(L('ui.veh_actions'))}</h3><div style="display:grid;grid-template-columns:1fr 1fr;gap:8px">
                ${btn('vehrepair', 'wrench', 'vehicle.repair')}${btn('vehclean', 'sparkle', 'vehicle.repair')}
                ${btn('vehflip', 'flip', 'vehicle.repair')}${btn('vehfuel', 'fuel', 'vehicle.fuel')}
                ${btn('vehtuning', 'bolt', 'vehicle.tuning')}${btn('vehdelete', 'trash', 'vehicle.delete', 'danger')}</div></div>
            <div class="card" style="grid-column:1/-1"><h3>${ic('car', 'sm')} ${esc(L('ui.veh_search'))}</h3>
                <div style="display:flex;gap:8px;flex-wrap:wrap"><input class="input" id="vs-q" style="flex:1;min-width:200px" placeholder="${esc(L('ui.vs_ph'))}" autocomplete="off">
                <select class="input" id="vs-sort" style="width:auto"><option value="dist">${esc(L('ui.sort_dist'))}</option><option value="label">${esc(L('ui.sort_model'))}</option><option value="plate">${esc(L('ui.sort_plate'))}</option><option value="owner">${esc(L('ui.sort_owner'))}</option></select>
                <button class="btn" data-act="vsrefresh">${ic('refresh', 'sm')} ${esc(L('ui.refresh'))}</button></div>
                <div class="chips2" id="vs-filters" style="margin-top:8px"></div>
                <div id="vs-list" style="margin-top:10px;max-height:460px;overflow:auto"></div></div>
        </div>`;
    if (can('vehicle.search')) { VSPAGE = 50; loadVehSearch(); $('#vs-q').addEventListener('input', () => { VSPAGE = 50; drawVehSearch(); }); $('#vs-sort').addEventListener('change', () => { VSPAGE = 50; drawVehSearch(); }); }
    else $('#vs-list').innerHTML = `<div class="sub">${esc(L('ui.vs_denied'))}</div>`;
}

async function loadVehSearch() {
    $('#vs-list').innerHTML = `<div class="sub">${esc(L('ui.loading'))}</div>`;
    VSLIST = (await post('vehList')) || [];
    drawVehSearch();
}

function drawVehSearch() {
    const box = $('#vs-list'); if (!box) return;
    const q = ($('#vs-q').value || '').trim().toLowerCase();
    const qp = q.replace(/\s+/g, '');
    const sort = $('#vs-sort').value;
    const pass = {
        all: () => true, driven: v => v.occ > 0, empty: v => !v.occ, owned: v => !!v.owner, unowned: v => !v.owner,
        near: v => v.dist !== undefined && v.dist !== null && v.dist <= 50,
    }[VSFILTER] || (() => true);
    const rows = VSLIST.filter(v => pass(v) && (!q
        || (v.plate || '').toLowerCase().replace(/\s+/g, '').includes(qp)
        || (v.model || '').includes(qp) || (v.label || '').toLowerCase().includes(q)
        || (v.owner || '').toLowerCase().includes(q) || (v.driverName || '').toLowerCase().includes(q)
        || (v.driver !== undefined && String(v.driver) === q)));
    rows.sort({
        dist: (a, b) => (a.dist ?? 1e9) - (b.dist ?? 1e9),
        label: (a, b) => (a.label || '').localeCompare(b.label || ''),
        plate: (a, b) => (a.plate || '').localeCompare(b.plate || ''),
        owner: (a, b) => (a.owner ? 0 : 1) - (b.owner ? 0 : 1) || (a.owner || '').localeCompare(b.owner || ''),
    }[sort] || (() => 0));

    $('#vs-filters').innerHTML = VS_FILTERS.map(id => `<button class="fchip ${VSFILTER === id ? 'act' : ''}" data-act="vsfilter" data-f="${id}">${esc(L('ui.vsf_' + id))}</button>`).join('');

    const shown = rows.slice(0, VSPAGE);
    const dim = t => `<span style="color:var(--dim)">${t}</span>`;
    box.innerHTML = `<div class="sub" style="margin-bottom:6px">${esc(L('ui.vs_count', rows.length, VSLIST.length))}</div>` +
        (shown.length ? shown.map(v => {
            const driver = v.occ > 0
                ? `<span class="pill" style="--c:var(--emerald);--c-rgb:var(--emerald-rgb)">${ic('eye', 'sm')} ${v.driver !== undefined && v.driver !== null ? esc(v.driverName || L('ui.player')) + ' #' + v.driver : esc(L('ui.npc_passenger', v.occ))}</span>`
                : `<span class="pill">${esc(L('ui.empty_veh'))}</span>`;
            const owner = v.owner
                ? `<span class="pill" style="--c:var(--violet);--c-rgb:var(--violet-rgb)">${ic('tag', 'sm')} ${esc(v.owner)}${v.ownerId ? ' #' + v.ownerId : ' ' + dim('(offline)')}</span>` : '';
            return `<div class="row" style="padding:9px 0;border-bottom:1px solid var(--line);gap:10px;align-items:center">
                <div class="grow" style="min-width:0"><b>${esc(v.label)}</b> <small>${esc(v.model)}</small>
                    <div style="display:flex;flex-wrap:wrap;gap:6px;margin-top:5px;align-items:center">
                        <span class="vsplate">${esc(v.plate || '—')}</span>${owner}${driver}
                        ${v.speed > 2 ? `<small>${v.speed} km/h</small>` : ''}
                        ${v.dist !== undefined && v.dist !== null ? `<small>${dim('·')} ${v.dist} m</small>` : ''}
                        ${v.bucket ? `<small>${dim('· bucket')} ${v.bucket}</small>` : ''}</div></div>
                <button class="btn sm" data-act="vsgoto" data-net="${v.net}">${ic('nav', 'sm')} Teleport</button></div>`;
        }).join('') : `<div class="sub">${esc(L('ui.no_results'))}</div>`) +
        (rows.length > shown.length ? `<button class="btn wide" style="margin-top:10px" data-act="vsmore">${esc(L('ui.show_more', Math.min(50, rows.length - shown.length), rows.length - shown.length))}</button>` : '');
}

async function tabWorld() {
    content().innerHTML = `
        <div class="pagehead"><div><div class="h1">${esc(L('ui.tab_world'))}</div><div class="sub">${esc(L('ui.world_sub'))}</div></div></div>
        <div class="grid g2">
            <div class="card"><h3>${ic('mega', 'sm')} ${esc(L('ui.announce'))}</h3>
                <textarea class="textarea" id="ann-text" maxlength="200" placeholder="${esc(L('ui.announce_ph'))}"></textarea>
                <button class="btn primary wide" style="margin-top:10px" data-act="announce" ${can('world.announce') ? '' : 'disabled'}>${ic('send', 'sm')} ${esc(L('ui.send_all'))}</button></div>
            <div class="grid">
                <div class="card"><h3>${ic('trash', 'sm')} ${esc(L('ui.clear_veh'))}</h3>
                    <div class="field"><label>${esc(L('ui.radius'))}: <span id="clr-val" class="mono">50</span> m</label><input id="clr-r" class="range" type="range" min="10" max="${Math.floor(S.cfg.maxClear)}" value="50"></div>
                    <button class="btn danger wide" style="margin-top:10px" data-act="clearveh" ${can('world.clearveh') ? '' : 'disabled'}>${ic('trash', 'sm')} ${esc(L('ui.clear_nearby'))}</button></div>
                <div class="card"><h3>${ic('heart', 'sm')} ${esc(L('ui.revive_all'))}</h3>
                    <button class="btn wide" data-act="reviveall" ${can('world.reviveall') ? '' : 'disabled'}>${ic('heart', 'sm')} ${esc(L('ui.revive_all_btn'))}</button></div>
            </div>
        </div>`;
    const clr = $('#clr-r');
    const paintClr = () => { $('#clr-val').textContent = clr.value; clr.style.setProperty('--p', ((clr.value - clr.min) / (clr.max - clr.min) * 100) + '%'); };
    clr.oninput = paintClr; paintClr();
}

function logRow(r) {
    const [tm, dt] = fmtDate(r.t);
    const col = CAT_COLORS[r.category] || '#999';
    const who = r.admin ? `${esc(r.admin)} <span style="color:var(--dim)">#${r.adminId ?? '-'}</span>` : '';
    const tgt = r.target ? ` <span style="color:var(--dim)">→</span> ${esc(r.target)} <span style="color:var(--dim)">#${r.targetId ?? '-'}</span>` : '';
    return `<div class="logrow"><div class="t">${tm}<small>${dt}</small></div>
        <div><span class="pill" style="--c:${col};--c-rgb:${hexRgb(col)}">${esc(r.category)}</span></div>
        <div><div class="ac"><code>${esc(r.action)}</code></div>${who ? `<div class="who">${who}${tgt}</div>` : ''}${r.details ? `<div class="dt">${esc(r.details)}</div>` : ''}</div></div>`;
}

async function loadLogs(reset) {
    if (reset) { S.logs.offset = 0; S.logs.rows = []; }
    const res = await post('logs', { category: S.logs.cat, search: S.logs.search, range: S.logs.range, offset: S.logs.offset, limit: 40 });
    if (!res || !res.rows) return;
    S.logs.cats = res.cats || S.logs.cats;
    S.logs.cats.forEach(c => { CAT_COLORS[c.id] = c.color; });
    S.logs.rows = S.logs.rows.concat(res.rows);
    S.logs.offset += res.rows.length;
    S.logs.more = res.rows.length >= 40;
}

const LOG_RANGES = [['day', 'ui.r_day'], ['week', 'ui.r_week'], ['month', 'ui.r_month'], ['', 'ui.r_all']];

function drawLogs() {
    const Lg = S.logs;
    const total = Lg.cats.reduce((a, c) => a + c.count, 0);
    $('#log-cats').innerHTML = `<button class="lcat ${Lg.cat === '' ? 'act' : ''}" data-act="logcat" data-c=""><span class="dot" style="background:var(--text-2)"></span><span>${esc(L('ui.all_categories'))}</span><em>${total}</em></button>` +
        Lg.cats.map(c => `<button class="lcat ${Lg.cat === c.id ? 'act' : ''}" data-act="logcat" data-c="${c.id}"><span class="dot" style="background:${c.color}"></span><span>${esc(c.label)}</span><em>${c.count}</em></button>`).join('');
    $('#log-range').innerHTML = LOG_RANGES.map(([v, k]) => `<button class="fchip ${Lg.range === v ? 'act' : ''}" data-act="logrange" data-r="${v}">${esc(L(k))}</button>`).join('');
    $('#log-list').innerHTML = Lg.rows.length ? Lg.rows.map(logRow).join('') + (Lg.more ? `<div style="padding:12px;text-align:center"><button class="btn sm" data-act="logmore">${esc(L('ui.load_more'))}</button></div>` : '')
        : `<div class="empty">${esc(L('ui.log_empty'))}</div>`;
}

async function tabLogs() {
    const c = content(); c.classList.add('noscroll');
    c.innerHTML = `<div class="pagehead"><div><div class="h1">${esc(L('ui.tab_logs'))}</div><div class="sub">${esc(L('ui.logs_sub'))}</div></div>
        <button class="btn" data-act="logrefresh">${ic('refresh', 'sm')} ${esc(L('ui.refresh'))}</button></div>
        <div class="logwrap">
            <div class="card logcats" id="log-cats"></div>
            <div class="card listcard"><div class="tools"><div class="search" style="flex:1">${ic('search', 'sm')}<input class="input" id="log-search" placeholder="${esc(L('ui.log_search'))}" value="${esc(S.logs.search)}" autocomplete="off"></div>
                <div class="filters" id="log-range"></div></div><div class="scroll" id="log-list"><div class="empty">${esc(L('ui.loading'))}</div></div></div>
        </div>`;
    let t;
    $('#log-search').oninput = e => { clearTimeout(t); t = setTimeout(async () => { S.logs.search = e.target.value; await loadLogs(true); drawLogs(); }, 350); };
    await loadLogs(true);
    if (S.tab === 'logs') drawLogs();
}

const DUTY_RANGES = [['day', 'ui.dr_day'], ['week', 'ui.dr_week'], ['month', 'ui.dr_month'], ['all', 'ui.dr_all']];

async function loadDuty() {
    const d = await post('dutyStats', { range: S.duty.range, identifier: S.duty.target });
    if (d && d.rows) { S.duty.data = d; S.duty.target = d.target; }
}

function drawDuty() {
    const d = S.duty.data, c = content();
    if (!d) { c.innerHTML = lockWall(L('ui.unavailable'), L('ui.duty_unavailable')); return; }
    const T = d.totals;
    const maxRow = Math.max(1, ...d.rows.map(r => r.secs));

    const map = Object.fromEntries(d.daily.map(x => [x.d, x.secs]));
    const days = [];
    const base = new Date(d.today + 'T00:00:00');
    for (let i = 29; i >= 0; i--) {
        const dt = new Date(base); dt.setDate(base.getDate() - i);
        const key = `${dt.getFullYear()}-${pad(dt.getMonth() + 1)}-${pad(dt.getDate())}`;
        days.push({ key, label: `${pad(dt.getMonth() + 1)}.${pad(dt.getDate())}.`, secs: map[key] || 0 });
    }
    const maxDay = Math.max(1, ...days.map(x => x.secs));

    const board = d.rows.map((r, i) => `<div class="drow ${r.identifier === d.target ? 'sel' : ''}" ${d.canAll ? `data-act="dsel" data-id="${esc(r.identifier)}"` : ''}>
        <span class="pos">${i + 1}</span>
        <span class="nm"><b>${esc(r.name || '-')}${r.identifier === d.own ? ` <em>(${esc(L('ui.you'))})</em>` : ''}</b><small>${esc(r.rankLabel || '')} · ${esc(L('ui.n_sessions', r.sessions))}</small></span>
        <span class="bar"><i style="width:${Math.round(r.secs / maxRow * 100)}%"></i></span>
        <span class="num">${dur(r.secs)}${r.live ? ' <span class="livedot"></span>' : ''}</span></div>`).join('');

    const sessions = d.sessions.map(s => {
        const [tm, dt] = fmtDate(s.s);
        return `<div class="row"><div class="grow"><b>${dt} ${tm}</b><small>${esc(s.rankLabel || '')} · ${s.live ? esc(L('ui.in_progress')) : esc(L('ui.until', fmtDate(s.e)[0]))}</small></div><span class="num">${dur(s.seconds)}</span></div>`;
    }).join('');

    const rangeLabel = L((DUTY_RANGES.find(x => x[0] === d.range) || [])[1] || '');
    c.innerHTML = `
        <div class="pagehead"><div><div class="h1">${esc(L('ui.tab_dutytime'))}</div><div class="sub">${esc(L('ui.duty_sub'))}${d.canAll ? ' - ' + esc(L('ui.duty_click')) : ''}.</div></div>
            <div class="tabs">${DUTY_RANGES.map(([v, k]) => `<button class="${S.duty.range === v ? 'act' : ''}" data-act="drange" data-r="${v}">${esc(L(k))}</button>`).join('')}</div></div>
        <div class="grid duty-grid">
            <div class="card"><h3>${ic('users', 'sm')} ${esc(d.canAll ? L('ui.leaderboard') : L('ui.own_time'))} · ${esc(rangeLabel)}</h3>
                <div class="board">${board || `<div class="empty">${esc(L('ui.no_sessions'))}</div>`}</div></div>
            <div class="grid">
                <div class="grid g4">
                    <div class="stat"><small>${esc(L('ui.r_day'))}</small><b>${dur(T.day)}</b></div><div class="stat"><small>${esc(L('ui.dr_week'))}</small><b>${dur(T.week)}</b></div>
                    <div class="stat"><small>${esc(L('ui.dr_month'))}</small><b>${dur(T.month)}</b></div><div class="stat"><small>${esc(L('ui.stat_total'))}</small><b>${dur(T.total)}</b><span>${esc(L('ui.n_sessions', T.sessions))}</span></div>
                </div>
                <div class="card"><h3>${ic('clock', 'sm')} ${esc(d.targetName)} · ${esc(L('ui.last_30'))}</h3>
                    <div class="chart">${days.map(x => `<div class="cbar" title="${x.label} · ${dur(x.secs)}"><i style="height:${Math.max(x.secs ? 4 : 1, Math.round(x.secs / maxDay * 100))}%"></i></div>`).join('')}</div>
                    <div class="cax"><span>${days[0].label}</span><span>${days[14].label}</span><span>${days[29].label}</span></div></div>
                <div class="card"><h3>${ic('list', 'sm')} ${esc(L('ui.recent_sessions'))}</h3><div style="max-height:230px;overflow-y:auto">${sessions || `<div class="empty">${esc(L('ui.no_data'))}</div>`}</div></div>
            </div>
        </div>`;
}

async function tabDuty() {
    content().innerHTML = `<div class="empty">${esc(L('ui.loading'))}</div>`;
    await loadDuty();
    if (S.tab === 'dutytime') drawDuty();
}

async function tabPerms() {
    const c = content(); c.classList.add('noscroll');
    c.innerHTML = `<div class="pagehead"><div><div class="h1">${esc(L('ui.perms_title'))}</div><div class="sub">${esc(L('ui.perms_sub'))}</div></div>
        <div class="tabs"><button class="${S.permTab === 'matrix' ? 'act' : ''}" data-act="ptab" data-t="matrix">${esc(L('ui.matrix'))}</button><button class="${S.permTab === 'staff' ? 'act' : ''}" data-t="staff" data-act="ptab">${esc(L('ui.staff'))}</button></div></div>
        <div id="perm-body" style="display:flex;flex-direction:column;flex:1;min-height:0;gap:12px"><div class="empty">${esc(L('ui.loading'))}</div></div>`;
    if (S.permTab === 'staff') {
        S.staff = await post('staff');
        if (S.tab === 'perms') drawStaff();
    } else {
        S.perms = await post('permsGet');
        S.draft = {};
        if (S.tab === 'perms') drawMatrix();
    }
}

function drawMatrix() {
    const P = S.perms, body = $('#perm-body');
    if (!P || !P.ranks) { body.innerHTML = lockWall(L('ui.unavailable'), L('ui.perms_unavailable')); return; }
    const ranksAsc = [...P.ranks].sort((a, b) => a.level - b.level);
    const lvl = Object.fromEntries(P.ranks.map(r => [r.id, r.level]));
    const minLvl = Object.fromEntries(P.perms.map(p => [p.id, p.min ? (lvl[p.min] ?? Infinity) : Infinity]));
    S._groups = Object.fromEntries(P.perms.map(p => [p.id, p.groups || []]));

    const head = `<tr><th class="pc">${esc(L('ui.perm'))}</th>${ranksAsc.map(r => `<th style="color:${r.color}">${esc(r.label)}<small>L${r.level}${r.top ? '' : ` · <a data-act="rreset" data-r="${r.id}" style="cursor:pointer;color:var(--muted)" title="${esc(L('ui.reset'))}">↺</a>`}</small></th>`).join('')}</tr>`;
    let rows = '';
    for (const cat of P.cats) {
        const perms = P.perms.filter(p => p.cat === cat.id);
        if (!perms.length) continue;
        rows += `<tr class="cat"><td colspan="${ranksAsc.length + 1}">${esc(cat.label)}</td></tr>`;
        for (const p of perms) {
            rows += `<tr><td class="pc"><b>${esc(p.label)}</b><small>${esc(p.id)}${p.desc ? ' · ' + esc(p.desc) : ''}</small></td>` + ranksAsc.map(r => {
                const key = r.id + '|' + p.id;
                const hasD = Object.prototype.hasOwnProperty.call(S.draft, key);
                const defOn = (lvl[r.id] ?? 0) >= (minLvl[p.id] ?? Infinity) || (S._groups[p.id] || []).includes(r.id);
                const on = hasD ? (S.draft[key] === null ? defOn : S.draft[key]) : !!(P.matrix[r.id] && P.matrix[r.id][p.id]);
                const ov = hasD ? S.draft[key] !== null : P.overridden[key] !== undefined;
                const fixed = r.top;
                return `<td><button class="cell" data-act="pcell" data-r="${r.id}" data-p="${p.id}" ${fixed ? 'disabled' : ''}><span class="cb ${on ? 'on' : ''} ${ov ? 'ov' : ''} ${fixed ? 'fixed' : ''}" ${hasD ? 'style="outline:2px solid var(--amber);outline-offset:1px"' : ''}>${ic('check')}</span></button></td>`;
            }).join('') + '</tr>';
        }
    }
    const nDraft = Object.keys(S.draft).length;
    body.innerHTML = `<div class="legend" style="align-items:center"><span class="grow" style="flex:1">${nDraft ? `<b style="color:var(--amber)">${esc(L('ui.unsaved', nDraft))}</b>` : esc(L('ui.no_unsaved'))}</span>
        <button class="btn" data-act="pdiscard" ${nDraft ? '' : 'disabled'}>${esc(L('ui.discard'))}</button>
        <button class="btn primary" data-act="psave" ${nDraft ? '' : 'disabled'}>${ic('check', 'sm')} ${esc(L('ui.save'))}</button></div>
        <div class="legend"><span><i style="background:var(--primary)"></i>${esc(L('ui.lg_granted'))}</span><span><i style="background:var(--amber)"></i>${esc(L('ui.lg_changed'))}</span><span>${ic('lock', 'sm')} ${esc(L('ui.lg_locked'))}</span><span>↺ ${esc(L('ui.lg_reset'))}</span></div>
        <div class="matrix"><table><thead>${head}</thead><tbody>${rows}</tbody></table></div>`;
    S._minLvl = minLvl; S._lvl = lvl;
}

function permCell(rank, perm) {
    const P = S.perms, key = rank + '|' + perm;
    const def = (S._lvl[rank] ?? 0) >= (S._minLvl[perm] ?? Infinity) || (S._groups[perm] || []).includes(rank);
    const hasD = Object.prototype.hasOwnProperty.call(S.draft, key);
    const cur = hasD ? (S.draft[key] === null ? def : S.draft[key]) : !!(P.matrix[rank] && P.matrix[rank][perm]);
    const want = !cur;
    const next = want === def ? null : want;
    const saved = P.overridden[key] === undefined ? null : P.overridden[key];
    if (next === saved) delete S.draft[key]; else S.draft[key] = next;
    drawMatrix();
}

async function permSave() {
    const changes = Object.entries(S.draft).map(([k, v]) => { const [rank, perm] = k.split('|'); return { rank, perm, allowed: v }; });
    if (!changes.length) return;
    const res = await post('permsSave', { changes });
    if (res && res.ok) { S.perms = res.snapshot; S.draft = {}; drawMatrix(); toast(L('ui.perms_saved', res.count), 'success'); }
    else toast((res && res.msg) || L('ui.save_error'), 'error');
}

function drawStaff() {
    const list = S.staff || [];
    $('#perm-body').innerHTML = `<div class="card listcard" style="flex:1"><div class="scroll">${list.length ? list.map(s => `<div class="row" style="padding:11px 16px">
        <div class="avatar" style="--c:${s.color};--c-rgb:${hexRgb(s.color)}">${avInner(s.avatar, s.name || s.account)}</div>
        <div class="grow"><b>${esc(s.name || s.account || L('ui.nameless'))}</b><small>${s.online ? `Online · ID ${s.id}${s.account ? ' · ' + esc(s.account) : ''}` : 'Offline'} · ${esc(L('ui.src_' + s.source))}</small></div>
        ${s.duty ? `<span class="pill" style="--c:var(--emerald);--c-rgb:var(--emerald-rgb)">${esc(L('ui.on_duty_short'))}</span>` : ''}
        <span class="pill" style="--c:${s.color};--c-rgb:${hexRgb(s.color)}">${esc(s.label)}</span>
        ${s.removable ? `<button class="btn danger sm" data-act="staffrm" data-i="${esc(s.identifier)}" data-n="${esc(s.name || s.account || '')}">${esc(L('ui.staff_remove'))}</button>` : ''}</div>`).join('') : `<div class="empty">${esc(L('ui.no_staff'))}</div>`}</div></div>`;
}

function renderVehicleEye(d) {
    const el = $('#eye');
    el.style.setProperty('--accent', '#a78bfa'); el.style.setProperty('--accent-rgb', '167, 139, 250');
    const col = v => v > 60 ? 'var(--emerald)' : v > 30 ? 'var(--amber)' : 'var(--rose)';
    const bar = (lbl, v, color) => `<div class="meter"><span>${lbl}</span><div class="tr"><div class="fl" style="width:${v}%;--bar:${color}"></div></div><span class="vl">${v}%</span></div>`;
    const hint = d.hint ? `<div class="hintbar"><kbd>${esc(d.hint)}</kbd> ${esc(L('ui.eye_hint'))}</div>` : '';
    const owner = d.owner === undefined || d.owner === null || d.owner === false ? '' :
        `<div class="chip wide"><small>${esc(L('ui.owner'))}</small><b>${d.owner.owned ? esc(d.owner.name) + (d.owner.id ? ' · #' + d.owner.id : ' · offline') + (d.owner.job ? ' · ' + esc(d.owner.job) : '') : esc(L('ui.no_owner'))}</b></div>`;
    el.innerHTML = `<div class="hd"><div class="av">${ic('car', 'lg')}</div>
        <div class="nm"><b>${esc(d.model)}</b><small>${esc(L('ui.vehicle'))} · ${esc(L('ui.occupants', d.occ, d.seats))}</small></div>${d.plate ? `<span class="plate">${esc(d.plate)}</span>` : ''}</div>
        <div class="bars">${bar('MOT', d.engine, col(d.engine))}${bar(L('ui.body'), d.body, col(d.body))}${bar('FUEL', d.fuel, d.fuel > 25 ? 'var(--sky)' : 'var(--rose)')}</div>
        <div class="chips">${owner}<div class="chip"><small>${esc(L('ui.speed'))}</small><b>${d.speed} km/h</b></div><div class="chip"><small>${esc(L('ui.distance'))}</small><b>${d.dist} m</b></div></div>${hint}`;
    el.hidden = false;
}

function renderNpcEye(d) {
    const el = $('#eye');
    el.style.setProperty('--accent', '#a78bfa'); el.style.setProperty('--accent-rgb', '167, 139, 250');
    const bar = (lbl, v, color) => `<div class="meter"><span>${lbl}</span><div class="tr"><div class="fl" style="width:${v}%;--bar:${color}"></div></div><span class="vl">${v}%</span></div>`;
    el.innerHTML = `<div class="hd"><div class="av">${ic('users', 'lg')}</div>
        <div class="nm"><b>${esc(L('ui.npc'))}</b><small>${esc(L('ui.npc_model'))} · ${esc(d.model)}</small></div></div>
        <div class="bars">${bar('HP', d.hp, hpColor(d.hp))}${bar('AR', d.armor, 'var(--sky)')}</div>
        <div class="chips"><div class="chip"><small>${esc(L('ui.distance'))}</small><b>${d.dist} m</b></div><div class="chip"><small>${esc(L('ui.npc_gender'))}</small><b>${esc(d.male ? L('ui.npc_male') : L('ui.npc_female'))}</b></div></div>
        ${d.status && d.status.length ? `<div class="tags">${d.status.map(x => `<span class="pill">${esc(x)}</span>`).join('')}</div>` : ''}
        ${d.hint ? `<div class="hintbar"><kbd>${esc(d.hint)}</kbd> ${esc(L('ui.eye_hint'))}</div>` : ''}`;
    el.hidden = false;
}

function renderEye(d) {
    if (d.kind === 'vehicle') return renderVehicleEye(d);
    if (d.kind === 'npc') return renderNpcEye(d);
    const el = $('#eye');
    const accent = d.rank ? d.rank.color : (d.admin ? '#7a3dff' : '#c4c4cc');
    el.style.setProperty('--accent', accent); el.style.setProperty('--accent-rgb', hexRgb(accent));
    const title = d.name && d.name !== '-' ? d.name : L('ui.player_n', d.id);
    const sub = d.steam || d.group || '';
    const bar = (lbl, v, color) => `<div class="meter"><span>${lbl}</span><div class="tr"><div class="fl" style="width:${v}%;--bar:${color}"></div></div><span class="vl">${v}%</span></div>`;
    const chip = (l, v, wide) => v === undefined || v === null || v === '' ? '' : `<div class="chip ${wide ? 'wide' : ''}"><small>${l}</small><b>${esc(v)}</b></div>`;
    el.innerHTML = `<div class="hd"><div class="av">${avInner(d.avatar, title)}</div>
        <div class="nm"><b>${esc(title)}</b><small>${esc(sub)}</small></div>
        ${d.talking ? '<div class="talk"><i></i><i></i><i></i></div>' : ''}<span class="pill idp">#${d.id}</span></div>
        ${d.rank ? `<div class="tags"><span class="pill" style="--c:${d.rank.color};--c-rgb:${hexRgb(d.rank.color)}">${ic('crown', 'sm')} ${esc(d.rank.label)} · ${esc(L('ui.on_duty_short'))}</span></div>` : ''}
        ${d.hp !== undefined || d.armor !== undefined ? `<div class="bars">${d.hp !== undefined ? bar(d.dead ? '✕' : 'HP', d.hp, hpColor(d.hp)) : ''}${d.armor !== undefined ? bar('AR', d.armor, 'var(--sky)') : ''}</div>` : ''}
        <div class="chips">${chip(L('ui.job'), d.job, true)}${chip(L('ui.distance'), d.dist !== undefined ? d.dist + ' m' : null)}
            ${chip('Ping', d.ping !== undefined ? d.ping + ' ms' : null)}
            ${chip(L('ui.acc_cash'), d.money !== undefined ? money(d.money) : null)}${chip(L('ui.acc_bank'), d.bank !== undefined ? money(d.bank) : null)}
            ${chip(L('ui.acc_black'), d.black !== undefined ? money(d.black) : null)}${chip('License', d.license)}
            ${chip(L('ui.vehicle'), d.vehicle, true)}</div>
        ${d.status && d.status.length ? `<div class="tags">${d.status.map(s => `<span class="pill">${esc(s)}</span>`).join('')}</div>` : ''}
        ${d.hint ? `<div class="hintbar"><kbd>${esc(d.hint)}</kbd> ${esc(L('ui.eye_hint'))}</div>` : ''}`;
    el.hidden = false;
}

const doAction = async (action, data, target) => {
    const r = await post('action', { action, data, target });
    toast((r && r.msg) || L('ui.error'), r && r.ok ? 'success' : 'error');
    return r;
};

document.addEventListener('click', async e => {
    const el = e.target.closest('[data-act]');
    if (!el || el.disabled) return;
    const d = el.dataset;
    switch (d.act) {
        case 'tab': go(d.tab); break;
        case 'duty': { const res = await post('toggleDuty'); if (res && !res.ok) toast(res.msg || L('ui.error'), 'error'); break; }
        case 'feat': {
            const on = !(S.st.features && S.st.features[d.name]);
            const res = await post('feature', { name: d.name, state: on });
            if (res && !res.ok) toast(res.msg || L('ui.error'), 'error');
            break;
        }
        case 'selp': openPlayerModal(Number(d.id)); break;
        case 'closepm': closePlayerModal(); break;
        case 'vsfilter': VSFILTER = d.f; VSPAGE = 50; drawVehSearch(); break;
        case 'vsmore': VSPAGE += 50; drawVehSearch(); break;
        case 'copy': copyText(d.v); break;
        case 'plrefresh': await loadRoster(); drawPlayers(); break;
        case 'pa': playerAction(Number(d.id), d.a); break;
        case 'unban': {
            if (!(await ask({ title: L('ui.unban'), text: `#${d.id}`, submit: L('ui.unban') }))) return;
            const r = await doAction('unban', { banId: Number(d.id) });
            if (r && r.ok && S.pm) loadHistory(S.pm.id);
            break;
        }
        case 'tpwp': { const r = await doAction('tpwaypoint'); if (r && r.ok) post('close'); break; }
        case 'tpxyz': {
            const r = await doAction('tpcoords', { x: $('#tp-x').value, y: $('#tp-y').value, z: $('#tp-z').value });
            if (r && r.ok) post('close');
            break;
        }
        case 'healself': await doAction('healself'); break;
        case 'eyetoggle': S.eyeOn = !S.eyeOn; el.classList.toggle('on', S.eyeOn); post('setEye', { on: S.eyeOn }); break;
        case 'vsrefresh': await loadVehSearch(); break;
        case 'vsgoto': await doAction('vehgoto', { netId: Number(d.net) }); break;
        case 'vpick': $('#veh-model').value = d.m; break;
        case 'vspawn': {
            const model = $('#veh-model').value.trim();
            if (!model) return toast(L('ui.enter_model'), 'error');
            await doAction('vehspawn', { model });
            break;
        }
        case 'veh': {
            if (d.a === 'vehdelete' && !(await ask({ title: L('ui.veh_vehdelete'), text: L('ui.confirm_delete_veh'), submit: L('ui.delete'), danger: true }))) return;
            await doAction(d.a);
            break;
        }
        case 'announce': {
            const text = $('#ann-text').value.trim();
            if (text.length < 3) return toast(L('ui.enter_text'), 'error');
            const r = await doAction('announce', { text });
            if (r && r.ok) $('#ann-text').value = '';
            break;
        }
        case 'clearveh': {
            const radius = $('#clr-r').value;
            if (!(await ask({ title: L('ui.clear_veh'), text: L('ui.confirm_clear', radius), submit: L('ui.delete'), danger: true }))) return;
            await doAction('clearveh', { radius });
            break;
        }
        case 'reviveall': {
            if (!(await ask({ title: L('ui.revive_all'), text: L('ui.confirm_revive_all'), submit: L('ui.act_heal') }))) return;
            await doAction('reviveall');
            break;
        }
        case 'logcat': S.logs.cat = d.c; await loadLogs(true); drawLogs(); break;
        case 'logrange': S.logs.range = d.r; await loadLogs(true); drawLogs(); break;
        case 'drange': S.duty.range = d.r; await loadDuty(); drawDuty(); break;
        case 'dsel': S.duty.target = d.id; await loadDuty(); drawDuty(); break;
        case 'logmore': await loadLogs(false); drawLogs(); break;
        case 'logrefresh': await loadLogs(true); drawLogs(); toast(L('ui.log_refreshed'), 'info'); break;
        case 'ptab': S.permTab = d.t; tabPerms(); break;
        case 'pcell': permCell(d.r, d.p); break;
        case 'rreset': {
            if (!(await ask({ title: L('ui.rank_reset'), text: L('ui.rank_reset_text', d.r), submit: L('ui.reset'), danger: true }))) return;
            for (const p of S.perms.perms) {
                const key = d.r + '|' + p.id;
                if (S.perms.overridden[key] !== undefined) S.draft[key] = null; else delete S.draft[key];
            }
            drawMatrix(); toast(L('ui.rank_reset_done'), 'info');
            break;
        }
        case 'staffrm': {
            if (!(await ask({ title: L('ui.staff_remove'), text: L('ui.staff_remove_text', d.n), submit: L('ui.remove'), danger: true }))) return;
            const r = await post('staffRemove', { identifier: d.i });
            if (r && r.ok) { toast(r.msg, 'success'); S.staff = await post('staff'); if (S.tab === 'perms' && S.permTab === 'staff') drawStaff(); }
            else toast((r && r.msg) || L('ui.error'), 'error');
            break;
        }
        case 'psave': permSave(); break;
        case 'pdiscard': S.draft = {}; drawMatrix(); break;
    }
});

/* ---------- Tuning menu ---------- */
const T = { st: null, tab: 'perf', open: false };
const TUNE_TABS = ['perf', 'cosmetic', 'wheels', 'paint', 'extras'];
const NEON_COLORS = [[255, 255, 255], [2, 21, 255], [3, 83, 255], [0, 255, 140], [94, 255, 1], [255, 255, 0], [255, 150, 5], [255, 62, 0], [255, 0, 0], [255, 50, 100], [255, 5, 190], [35, 1, 255]];
const SMOKE_COLORS = [[255, 255, 255], [0, 0, 0], [2, 21, 255], [0, 255, 140], [255, 255, 0], [255, 150, 5], [255, 0, 0], [255, 5, 190], [35, 1, 255]];
const TOGGLE_KEYS = { 18: 'turbo', 20: 'smoke', 22: 'xenon' };
const PAINT_KEYS = { color1: 'c1', color2: 'c2', pearl: 'pearl', wheelColor: 'wheel' };
const PAINT_RANGE = { color1: [0, 160], color2: [0, 160], pearl: [0, 160], wheelColor: [0, 160], tint: [0, 6], plate: [0, 5] };

const wrapN = (v, d, lo, hi) => { const n = v + d; return n > hi ? lo : n < lo ? hi : n; };
const sameRgb = (a, b) => a && b && a[0] === b[0] && a[1] === b[1] && a[2] === b[2];

function tuneModText(e, perf) {
    if (e.cur < 0) return L('tune.stock');
    if (perf) return L('tune.level', e.cur + 1);
    return (e.names && e.names[e.cur]) || L('tune.style', e.cur + 1);
}

const tStep = (label, val, attrs) => `<div class="tr"><span>${esc(label)}</span><div class="tstep"><button type="button" data-td="-1" ${attrs}>&#8249;</button><b>${esc(val)}</b><button type="button" data-td="1" ${attrs}>&#8250;</button></div></div>`;
const tSwitch = (label, on, attrs) => `<div class="tr"><span>${esc(label)}</span><button type="button" class="sw ${on ? 'on' : ''}" ${attrs}></button></div>`;
const tColors = (label, list, cur, k) => `<div class="tr col"><span>${esc(label)}</span><div class="tcols">${list.map((c, i) => `<button type="button" class="tcol ${sameRgb(c, cur) ? 'on' : ''}" style="background:rgb(${c[0]},${c[1]},${c[2]})" data-k="${k}" data-i="${i}"></button>`).join('')}</div></div>`;

function tuneBody() {
    const st = T.st;
    const slotName = s => L('tune.slot.' + s);
    const modRows = (list, perf) => list.map(e => tStep(slotName(e.slot), tuneModText(e, perf), `data-k="mod" data-slot="${e.slot}"`)).join('');
    switch (T.tab) {
        case 'perf':
            return modRows(st.perf, true) + tSwitch(L('tune.turbo'), st.extras.turbo, 'data-k="toggle" data-id="18"');
        case 'cosmetic':
            return modRows(st.cosmetic, false) + (st.livery ? tStep(L('tune.livery'), st.livery.cur < 0 ? L('tune.stock') : L('tune.style', st.livery.cur + 1), 'data-k="livery"') : '');
        case 'wheels':
            return tStep(L('tune.wheel_type'), L('tune.wt.' + st.wheels.type), 'data-k="wheelType"')
                + st.wheels.mods.map(e => tStep(slotName(e.slot), tuneModText(e, false), `data-k="mod" data-slot="${e.slot}"`)).join('')
                + tSwitch(L('tune.custom_tires'), st.wheels.custom, 'data-k="customTires"');
        case 'paint':
            return tStep(L('tune.color1'), L('tune.color_n', st.paint.c1), 'data-k="color1"')
                + tStep(L('tune.color2'), L('tune.color_n', st.paint.c2), 'data-k="color2"')
                + tStep(L('tune.pearl'), L('tune.color_n', st.paint.pearl), 'data-k="pearl"')
                + tStep(L('tune.wheelcolor'), L('tune.color_n', st.paint.wheel), 'data-k="wheelColor"')
                + tStep(L('tune.tint'), L('tune.tint.' + st.paint.tint), 'data-k="tint"')
                + tStep(L('tune.plate'), L('tune.plate.' + st.paint.plate), 'data-k="plate"');
        case 'extras': {
            const ex = st.extras;
            return tSwitch(L('tune.xenon'), ex.xenon, 'data-k="toggle" data-id="22"')
                + tStep(L('tune.xenon_color'), L('tune.xc.' + ex.xenonColor), 'data-k="xenonColor"')
                + [0, 1, 2, 3].map(i => tSwitch(`${L('tune.neon')}: ${L('tune.neon.' + i)}`, ex.neon[i], `data-k="neon" data-idx="${i}"`)).join('')
                + tColors(L('tune.neon_color'), NEON_COLORS, ex.neonColor, 'neonColor')
                + tSwitch(L('tune.smoke'), ex.smoke, 'data-k="toggle" data-id="20"')
                + tColors(L('tune.smoke_color'), SMOKE_COLORS, ex.smokeColor, 'smokeColor');
        }
    }
    return '';
}

function tuneDraw() {
    const st = T.st, el = $('#tune');
    if (!st) return;
    const old = el.querySelector('.tbody');
    const scroll = old ? old.scrollTop : 0;
    const body = tuneBody();
    el.innerHTML = `<div class="tbox">
        <div class="thead"><h2>${esc(L('tune.title'))}</h2><small>${esc(st.name)} &middot; <span class="mono">${esc(st.plate)}</span></small></div>
        <div class="pp-cats ttabs">${TUNE_TABS.map(t => `<button type="button" class="pp-cat ${T.tab === t ? 'on' : ''}" data-tt="${t}">${esc(L('tune.tab.' + t))}</button>`).join('')}</div>
        <div class="tbody">${body || `<div class="pp-empty">${esc(L('tune.empty'))}</div>`}</div>
        <div class="thint">${esc(L('tune.hint'))}</div>
        <div class="tacts">
            <button type="button" class="btn sm" data-ta="max">${esc(L('tune.max'))}</button>
            <button type="button" class="btn sm" data-ta="reset">${esc(L('tune.reset'))}</button>
            <button type="button" class="btn" data-ta="cancel">${esc(L('tune.cancel'))}</button>
            <button type="button" class="btn primary" data-ta="apply">${esc(L('tune.apply'))}</button>
        </div></div>`;
    const nb = el.querySelector('.tbody');
    if (nb) nb.scrollTop = scroll;
}

async function tuneClick(e) {
    const b = e.target.closest('button');
    if (!b || !T.st) return;
    if (b.dataset.tt) { T.tab = b.dataset.tt; return tuneDraw(); }
    const a = b.dataset.ta;
    if (a === 'apply') return post('tuneSave');
    if (a === 'cancel') return post('tuneCancel');
    if (a === 'max' || a === 'reset') {
        const r = await post('tuneSet', { k: a });
        if (r && r.state) { T.st = r.state; tuneDraw(); }
        return;
    }
    const k = b.dataset.k;
    if (!k) return;
    const st = T.st, d = Number(b.dataset.td || 0);
    let msg = { k };

    if (k === 'mod') {
        const slot = Number(b.dataset.slot);
        const e2 = [...st.perf, ...st.cosmetic, ...st.wheels.mods].find(x => x.slot === slot);
        if (!e2) return;
        e2.cur = wrapN(e2.cur, d, -1, e2.count - 1);
        msg = { k, slot, v: e2.cur };
    } else if (k === 'livery') {
        st.livery.cur = wrapN(st.livery.cur, d, 0, st.livery.count - 1);
        msg.v = st.livery.cur;
    } else if (k === 'wheelType') {
        st.wheels.type = wrapN(st.wheels.type, d, 0, 12);
        msg.v = st.wheels.type;
        const r = await post('tuneSet', msg);
        if (r && r.state) { T.st = r.state; tuneDraw(); }
        return;
    } else if (k === 'customTires') {
        st.wheels.custom = !st.wheels.custom;
        msg.v = st.wheels.custom;
    } else if (k === 'toggle') {
        const id = Number(b.dataset.id), key = TOGGLE_KEYS[id];
        st.extras[key] = !st.extras[key];
        msg = { k, id, v: st.extras[key] };
    } else if (PAINT_RANGE[k]) {
        const [lo, hi] = PAINT_RANGE[k], key = PAINT_KEYS[k] || k;
        st.paint[key] = wrapN(st.paint[key], d, lo, hi);
        msg.v = st.paint[key];
    } else if (k === 'xenonColor') {
        st.extras.xenonColor = wrapN(st.extras.xenonColor, d, -1, 12);
        msg.v = st.extras.xenonColor;
    } else if (k === 'neon') {
        const idx = Number(b.dataset.idx);
        st.extras.neon[idx] = !st.extras.neon[idx];
        msg = { k, idx, v: st.extras.neon[idx] };
    } else if (k === 'neonColor' || k === 'smokeColor') {
        const c = (k === 'neonColor' ? NEON_COLORS : SMOKE_COLORS)[Number(b.dataset.i)];
        if (!c) return;
        st.extras[k] = [...c];
        msg.v = [...c];
    } else return;

    tuneDraw();
    post('tuneSet', msg);
}
$('#tune').addEventListener('click', tuneClick);

$('#btn-close').onclick = () => post('close');
$('#modal').addEventListener('mousedown', e => { if (e.target.id === 'modal' && S.modalCancel) S.modalCancel(); });

document.addEventListener('keydown', e => {
    if (e.key === 'Escape') {
        if (T.open && $('#modal').hidden) return post('tuneCancel');
        if (!$('#modal').hidden && S.modalCancel) return S.modalCancel();
        if (S.pm) return closePlayerModal();
        if (S.open) post('close');
    }
});

window.addEventListener('message', ev => {
    const m = ev.data || {};
    switch (m.action) {
        case 'locale': LOC = m.strings || {}; break;
        case 'open':
            S.cfg = m.config; S.eyeOn = m.config.eyeOn;
            S.st = m.state; S.sinceLocal = Date.now() - (m.state.elapsed || 0) * 1000;
            S.open = true; $('#root').hidden = false;
            if (m.focusPlayer) S.tab = 'players';
            renderAll();
            if (m.focusPlayer) openPlayerModal(m.focusPlayer);
            break;
        case 'close':
            S.open = false; closePlayerModal(); $('#root').hidden = true; stopRosterTimer(); S.modalOpen = false; break;
        case 'state': {
            const was = S.st && S.st.duty;
            S.st = m.state; S.sinceLocal = Date.now() - (m.state.elapsed || 0) * 1000;
            if (!S.cfg) S.cfg = { features: {}, ranks: {}, banDurations: [], maxClear: 150 };
            if (m.features) S.cfg.features = m.features;
            setRank();
            if (S.open) { renderTop(); renderRail(); if (was !== m.state.duty || S.tab === 'perms') renderTab(); refreshFeatureCards(); }
            break;
        }
        case 'features':
            if (S.st) S.st.features = m.features || {};
            refreshFeatureCards(); break;
        case 'toast': localToast(m.text, m.kind, m.duration); break;
        case 'tuneOpen':
            T.st = m.state; T.tab = 'perf'; T.open = true;
            $('#tune').hidden = false; tuneDraw(); break;
        case 'tuneClose':
            T.open = false; T.st = null; $('#tune').hidden = true; $('#tune').innerHTML = ''; break;
        case 'announce': showAnnounce(m.data); break;
        case 'ask': ask(m.spec || {}).then(values => post('askResult', { id: m.id, values })); break;
        case 'eye': renderEye(m.data); break;
        case 'eyeHide': $('#eye').hidden = true; break;
        case 'quick': renderQuick(m); break;
        case 'xhair': {
            const x = $('#xhair');
            x.hidden = !m.on;
            x.classList.toggle('lock', !!m.lock);
            x.classList.toggle('held', !!m.held);
            break;
        }
        case 'noclip': {
            const n = $('#noclip');
            if (!m.on) { n.hidden = true; break; }
            n.innerHTML = `<b>NOCLIP</b><span class="num">${Number(m.speed).toFixed(2)}x</span><small>${esc(L('ui.noclip_help'))}</small>`;
            n.hidden = false; break;
        }
        case 'spectate': {
            const n = $('#spec');
            if (!m.on) { n.hidden = true; break; }
            n.innerHTML = `<b>SPECTATE</b><span>${esc(m.name || '')} <span class="num" style="color:var(--muted)">#${m.id}</span></span><small>${esc(L('ui.spec_help'))}</small>`;
            n.hidden = false; break;
        }
    }
});
