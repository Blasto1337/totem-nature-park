/*
  Totem Admin · Licence a povolení (živá data ze Supabase)
  Karty okruhů (MITUR, agentury, dovoz, nákup zvířat) a v každé kanban dokladů.
  Na rozdíl od zbytku prototypu čte a zapisuje rovnou do databáze, proto chce přihlášení.
  Tabulky: totem_permit_groups, totem_permits, totem_permit_group_items,
  totem_permit_dependencies, totem_permit_comments, totem_permit_sources(_links), totem_staff.
  Napojuje se do index.html přes VIEWS.licence, ROLES.simon a RENDER.licence = vLicence.
*/
(function () {
  var SB_URL = 'https://alfshitbiewvpkavhbvx.supabase.co';
  var SB_KEY = 'sb_publishable_7IKtOAse4pJiMGGC0kGX4w_3v9-6-aU';

  /* sloupce kanbanu v pořadí; not_needed je skrytý, dokud se nezapne */
  var ST = [
    ['unknown', 'Nevíme, ověřit', 'var(--muted)'],
    ['missing', 'Chybí', 'var(--bad)'],
    ['in_progress', 'Vyřizujeme', 'var(--gold)'],
    ['submitted', 'Podáno, čeká na úřad', '#3F6E8C'],
    ['have', 'Máme', 'var(--palm)'],
    ['renewal', 'K obnově', 'var(--accent)'],
    ['not_needed', 'Není potřeba', 'var(--line)']
  ];
  var STN = {}; ST.forEach(function (s) { STN[s[0]] = s; });
  var PRIO = { 1: ['Hned', 'bad'], 2: ['Brzy', 'warn'], 3: ['Před otevřením', ''], 4: ['Po otevření', ''] };
  var PREF = { mitur: 'MI', agentury: 'AG', dovoz: 'DO', nakup: 'NA' };
  var KIND = [['staff', 'Tým parku'], ['external', 'Vedení a externisté'], ['extended', 'Rozšířený tým']];
  var DONE = { have: 1, not_needed: 1 };

  var sb = null;
  var L = {
    ready: false, sess: null, me: null, loading: false, loaded: false, err: '', loginErr: '', busy: false,
    groups: [], permits: [], items: [], deps: [], staff: [], sources: [], links: [], ccount: {},
    view: 'cards', g: null, q: '', owner: '', showNN: false, open: null, comments: [], drag: null
  };

  /* ---------- pomocníci ---------- */
  function E(s) { return typeof esc === 'function' ? esc(s) : String(s == null ? '' : s); }
  function T(s) { return typeof tr === 'function' ? tr(s) : s; }
  function loc() { return typeof LOC === 'function' ? LOC() : 'cs-CZ'; }
  function say(m) { if (typeof toast === 'function') toast(m); }
  function rerender() { if (typeof S !== 'undefined' && S.view === 'licence' && typeof render === 'function') render(); }
  function pById(id) { return L.permits.find(function (p) { return p.id === id; }); }
  function gByCode(c) { return L.groups.find(function (g) { return g.code === c; }); }
  function person(id) { return L.staff.find(function (s) { return s.id === id; }); }
  function fmtDate(d) { if (!d) return ''; var x = new Date(d + 'T12:00:00'); return x.toLocaleDateString(loc(), { day: 'numeric', month: 'numeric', year: 'numeric' }); }
  function daysTo(d) { return Math.round((new Date(d + 'T12:00:00') - new Date()) / 864e5); }
  function initials(n) { return String(n || '?').replace(/^Dr\.\s*/, '').trim().split(/\s+/).map(function (w) { return w[0]; }).slice(0, 2).join('').toUpperCase(); }
  function colorOf(id) { var h = 0; String(id).split('').forEach(function (c) { h = (h * 31 + c.charCodeAt(0)) % 360; }); return 'hsl(' + h + ' 38% 38%)'; }
  function groupsOf(pid) {
    return L.items.filter(function (i) { return i.permit_id === pid; })
      .map(function (i) { return L.groups.find(function (g) { return g.id === i.group_id; }); })
      .filter(Boolean).sort(function (a, b) { return a.sort - b.sort; });
  }
  function permitsOf(gid) {
    return L.items.filter(function (i) { return i.group_id === gid; })
      .sort(function (a, b) { return a.sort - b.sort; })
      .map(function (i) { return pById(i.permit_id); }).filter(Boolean);
  }
  function waitsOn(pid) {
    return L.deps.filter(function (d) { return d.permit_id === pid; }).map(function (d) { return pById(d.depends_on_id); }).filter(Boolean);
  }
  function blocks(pid) {
    return L.deps.filter(function (d) { return d.depends_on_id === pid; }).map(function (d) { return pById(d.permit_id); }).filter(Boolean);
  }
  function blockedBy(pid) { return waitsOn(pid).filter(function (p) { return !DONE[p.status]; }); }
  function csOn() { var l = window.TotemI18n ? window.TotemI18n.lang() : 'cs'; return l === 'cs' || l === 'sk'; }
  function esOn() { return !csOn(); }
  function descOf(p) { return esOn() && p.description_es ? p.description_es : (p.description || p.description_es || ''); }
  function issuerOf(p) { return pick(p, 'issuer'); }
  function pick(p, f) { var es = p[f + '_es']; return esOn() && es ? es : (p[f] || es || ''); }
  function subCs(p, cls) { return p.title_cs && p.title_cs !== p.title && csOn() ? '<span class="' + (cls || 'lx-cs') + '" data-noi18n>' + E(p.title_cs) + '</span>' : ''; }
  function expiring(p) { return p.valid_until && (p.status === 'have' || p.status === 'renewal') && daysTo(p.valid_until) <= (p.remind_days_before || 60); }
  function stats(list) {
    var c = { total: 0, have: 0, prog: 0, missing: 0, unknown: 0, renewal: 0, blocked: 0, urgent: 0, next: null, by: {} };
    list.forEach(function (p) {
      c.by[p.status] = (c.by[p.status] || 0) + 1;
      if (p.status === 'not_needed') return;
      c.total++;
      if (p.status === 'have') c.have++;
      if (p.status === 'in_progress' || p.status === 'submitted') c.prog++;
      if (p.status === 'missing') c.missing++;
      if (p.status === 'unknown') c.unknown++;
      if (p.status === 'renewal') c.renewal++;
      if (!DONE[p.status] && blockedBy(p.id).length) c.blocked++;
      if (p.priority === 1 && !DONE[p.status]) c.urgent++;
      if (p.valid_until && (p.status === 'have' || p.status === 'renewal') && (!c.next || p.valid_until < c.next)) c.next = p.valid_until;
    });
    return c;
  }
  function ownerHtml(p, big) {
    var o = person(p.owner_id);
    if (o) return '<span class="lx-own"><span class="av" style="background:' + colorOf(o.id) + (big ? '' : ';width:22px;height:22px;font-size:10px') + '" aria-hidden="true">' + E(initials(o.full_name)) + '</span><span data-noi18n>' + E(o.full_name) + '</span>' + (p.owner_note && p.owner_note !== o.full_name ? '<span class="lx-mut" data-noi18n>(' + E(p.owner_note) + ')</span>' : '') + '</span>';
    if (p.owner_note) return '<span class="lx-own lx-mut"><span class="lx-av0" aria-hidden="true"></span><span data-noi18n>' + E(p.owner_note) + '</span></span>';
    return '<span class="lx-own lx-mut"><span class="lx-av0" aria-hidden="true"></span>Bez ownera</span>';
  }

  /* ---------- Supabase ---------- */
  function init() {
    if (L.ready) return;
    L.ready = true;
    if (!window.supabase || !window.supabase.createClient) { L.err = 'Nepodařilo se načíst knihovnu Supabase. Zkontroluj připojení a obnov stránku.'; return; }
    sb = window.supabase.createClient(SB_URL, SB_KEY, { auth: { persistSession: true, autoRefreshToken: true, storageKey: 'totem-admin-auth' } });
    sb.auth.getSession().then(function (r) {
      L.sess = r.data && r.data.session;
      if (L.sess) setTimeout(load, 0); else rerender();
    });
    sb.auth.onAuthStateChange(function (ev, session) {
      var had = !!L.sess;
      L.sess = session;
      /* dotazy až mimo callback, jinak se supabase-js zasekne na vlastním zámku */
      if (ev === 'SIGNED_OUT') { L.loaded = false; L.me = null; setTimeout(rerender, 0); }
      else if (session && !had) setTimeout(load, 0);
    });
  }

  function load() {
    if (!sb || !L.sess || L.loading) return;
    L.loading = true; L.err = ''; rerender();
    sb.rpc('totem_current_staff_id').then(function (r) {
      L.me = r.data || null;
      if (!L.me) { L.loading = false; L.loaded = true; rerender(); return null; }
      return sb.rpc('totem_permit_check_expiry').then(function () {
        return Promise.all([
          sb.from('totem_permit_groups').select('*').eq('active', true).order('sort'),
          sb.from('totem_permits').select('*').order('code'),
          sb.from('totem_permit_group_items').select('*'),
          sb.from('totem_permit_dependencies').select('*'),
          sb.from('totem_staff').select('id,full_name,organization,kind,role,active').eq('active', true).order('full_name'),
          sb.from('totem_permit_sources').select('*').order('code'),
          sb.from('totem_permit_source_links').select('*'),
          sb.from('totem_permit_comments').select('permit_id')
        ]);
      }).then(function (res) {
        var bad = res.find(function (x) { return x.error; });
        if (bad) throw bad.error;
        L.groups = res[0].data; L.permits = res[1].data; L.items = res[2].data; L.deps = res[3].data;
        L.staff = res[4].data; L.sources = res[5].data; L.links = res[6].data;
        L.ccount = {}; res[7].data.forEach(function (c) { L.ccount[c.permit_id] = (L.ccount[c.permit_id] || 0) + 1; });
        L.loading = false; L.loaded = true; rerender();
      });
    }).catch(function (e) {
      L.loading = false; L.err = 'Načtení se nepovedlo: ' + (e && e.message || e); rerender();
    });
  }

  function savePermit(id, patch, okMsg) {
    var p = pById(id); if (!p) return Promise.resolve(false);
    var old = {}; Object.keys(patch).forEach(function (k) { old[k] = p[k]; });
    Object.assign(p, patch); rerender();
    return sb.from('totem_permits').update(patch).eq('id', id).select().then(function (r) {
      if (r.error || !r.data || !r.data.length) {
        Object.assign(p, old); rerender();
        say(r.error ? 'Uložení se nepovedlo: ' + r.error.message : 'Na tenhle doklad nemáš práva');
        return false;
      }
      Object.assign(p, r.data[0]); rerender();
      if (okMsg) say(okMsg);
      return true;
    });
  }

  function setStatus(id, st) {
    var p = pById(id); if (!p || p.status === st) return;
    var wait = blockedBy(id);
    savePermit(id, { status: st }).then(function (ok) {
      if (!ok) return;
      if (st === 'have' && wait.length) say(T('Přesunuto do Máme, ale pořád čeká na') + ' ' + wait.map(function (w) { return w.code; }).join(', '));
      else say(p.code + ' → ' + T(STN[st][1]));
      if (L.open === id) openDetail(id, true);
    });
  }

  /* ---------- obrazovky ---------- */
  function head(title, sub, right, eyebrow) {
    return '<span class="demo"><i style="background:var(--palm)"></i>Živá data · Supabase</span>' +
      '<div class="head"><div><div class="eyebrow">' + (eyebrow || 'Provoz') + '</div><h1>' + title + '</h1>' + (sub ? '<p class="sub">' + sub + '</p>' : '') + '</div><div class="row">' + (right || '') + '</div></div>';
  }

  function vLogin() {
    return head('Licence a povolení', 'Doklady, licence a povolení pro MITUR, agentury a zvířata. Data jsou sdílená s týmem, proto se přihlas.') +
      '<section class="card lx-login"><h2>Přihlášení</h2>' +
      '<form id="lxLogin" class="lx-form">' +
      '<label class="fl">E-mail<input type="email" id="lxEmail" autocomplete="username" required></label>' +
      '<label class="fl">Heslo<input type="password" id="lxPass" autocomplete="current-password" required></label>' +
      (L.loginErr ? '<p class="lx-err" role="alert">' + E(L.loginErr) + '</p>' : '') +
      '<button class="btn pri" type="submit"' + (L.busy ? ' disabled' : '') + '>' + (L.busy ? 'Přihlašuji…' : 'Přihlásit') + '</button>' +
      '</form><p class="note">Účet zakládá ředitel v Supabase (Authentication, Users) a spáruje ho se záznamem v Týmu.</p></section>';
  }

  function userBar() {
    var u = L.sess && L.sess.user;
    var me = person(L.me);
    return '<span class="note" data-noi18n>' + E(me ? me.full_name : (u && u.email) || '') + '</span>' +
      '<button class="btn sm" data-lx="reload">Obnovit</button><button class="btn sm" data-lx="logout">Odhlásit</button>';
  }

  function vCards() {
    var all = L.permits, c = stats(all);
    var cards = L.groups.map(function (g) {
      var list = permitsOf(g.id), s = stats(list), seg = '';
      ['have', 'renewal', 'submitted', 'in_progress', 'missing', 'unknown'].forEach(function (k) {
        var n = s.by[k] || 0; if (!n || !s.total) return;
        seg += '<i style="width:' + (100 * n / s.total) + '%;background:' + (k === 'unknown' ? 'color-mix(in srgb,var(--muted) 40%,var(--fill))' : STN[k][2]) + '" title="' + E(T(STN[k][1])) + ': ' + n + '"></i>';
      });
      var chips = [];
      if (s.unknown) chips.push('<span class="pill">' + T('Nevíme') + ' ' + s.unknown + '</span>');
      if (s.missing) chips.push('<span class="pill bad">' + T('Chybí') + ' ' + s.missing + '</span>');
      if (s.prog) chips.push('<span class="pill warn">' + T('Vyřizujeme') + ' ' + s.prog + '</span>');
      if (s.renewal) chips.push('<span class="pill warn">' + T('K obnově') + ' ' + s.renewal + '</span>');
      if (s.blocked) chips.push('<span class="pill">' + T('Blokováno') + ' ' + s.blocked + '</span>');
      return '<button class="card lx-gcard" data-lx="group" data-lid="' + g.id + '">' +
        '<div class="card-h"><h3 data-noi18n>' + E(T(g.name)) + '</h3>' + (s.urgent ? '<span class="pill bad">' + T('Urgentní') + ' ' + s.urgent + '</span>' : '') + '</div>' +
        '<p class="lx-desc" data-noi18n>' + E(T(g.description || '')) + '</p>' +
        '<div class="lx-big"><b class="num">' + s.have + '</b><span>/ ' + s.total + ' ' + T('máme') + '</span></div>' +
        '<div class="lx-seg" aria-hidden="true">' + seg + '</div>' +
        '<div class="row">' + chips.join('') + '</div>' +
        (s.next ? '<p class="note">' + T('Nejbližší konec platnosti') + ': ' + fmtDate(s.next) + '</p>' : '') +
        '</button>';
    }).join('');
    var mine = L.permits.filter(function (p) { return p.owner_id === L.me && !DONE[p.status]; });
    return head('Licence a povolení', 'Doklady pro MITUR, agentury, dovoz a nákup zvířat. Jeden doklad může být ve víc kartách, mění se všude najednou.', userBar()) +
      '<div class="stats">' +
      '<div class="stat"><span>Dokladů</span><b>' + c.total + '</b><small>bez „Není potřeba“</small></div>' +
      '<div class="stat"><span>Máme</span><b>' + c.have + '</b><small>' + (c.total ? Math.round(100 * c.have / c.total) : 0) + ' %</small></div>' +
      '<div class="stat"><span>Blokováno</span><b>' + c.blocked + '</b><small>čeká na jiný doklad</small></div>' +
      '<div class="stat"><span>K obnově</span><b>' + (c.renewal + L.permits.filter(function (p) { return p.status === 'have' && expiring(p); }).length) + '</b><small>' + (c.next ? T('nejbližší') + ' ' + fmtDate(c.next) : 'zatím nic') + '</small></div>' +
      '</div>' +
      '<div class="grid g2">' + cards + '</div>' +
      (mine.length ? '<section class="card" style="margin-top:16px"><h2>Moje doklady</h2><div class="list">' + mine.map(function (p) {
        return '<div class="li"><div class="grow"><b data-noi18n>' + E(p.title) + '</b>' + subCs(p, 'meta') + '<div class="meta">' + p.code + ' · ' + T(STN[p.status][1]) + '</div></div><button class="btn sm" data-lx="open" data-lid="' + p.id + '">Otevřít</button></div>';
      }).join('') + '</div></section>' : '');
  }

  function cardHtml(p, g) {
    var w = blockedBy(p.id), other = groupsOf(p.id).filter(function (x) { return x.id !== g.id; });
    var pr = PRIO[p.priority] || PRIO[2];
    var exp = expiring(p);
    return '<article class="lx-card' + (w.length ? ' lx-blk' : '') + '" draggable="true" tabindex="0" role="button" data-lx="open" data-lid="' + p.id + '" aria-label="' + E(p.code + ' ' + p.title) + '">' +
      '<div class="lx-ct"><span class="code" data-noi18n>' + p.code + '</span><span class="pill ' + pr[1] + '">' + T(pr[0]) + '</span></div>' +
      '<b class="lx-t" data-noi18n>' + E(p.title) + '</b>' + subCs(p) +
      (w.length ? '<span class="lx-wait">' + T('Čeká na') + ' <span data-noi18n>' + w.map(function (x) { return x.code; }).join(', ') + '</span></span>' : '') +
      '<div class="lx-cf">' + ownerHtml(p) +
      '<span class="row" style="gap:6px">' +
      (p.valid_until ? '<span class="pill ' + (exp ? 'warn' : '') + '">' + T('do') + ' ' + fmtDate(p.valid_until) + '</span>' : '') +
      (L.ccount[p.id] ? '<span class="lx-mut" title="' + E(T('Komentáře')) + '">💬 ' + L.ccount[p.id] + '</span>' : '') +
      '</span></div>' +
      (other.length ? '<div class="lx-also">' + T('Také v') + ': <span data-noi18n>' + other.map(function (x) { return E(T(x.name)); }).join(', ') + '</span></div>' : '') +
      '</article>';
  }

  function vBoard() {
    var g = L.groups.find(function (x) { return x.id === L.g; });
    if (!g) { L.view = 'cards'; return vCards(); }
    var list = permitsOf(g.id), s = stats(list);
    var q = L.q.trim().toLowerCase();
    var shown = list.filter(function (p) {
      if (L.owner === '-' && (p.owner_id || p.owner_note)) return false;
      if (L.owner && L.owner !== '-' && p.owner_id !== L.owner) return false;
      if (q && (p.code + ' ' + p.title + ' ' + (p.title_cs || '') + ' ' + (p.description_es || '') + ' ' + (p.note || '') + ' ' + (p.issuer || '')).toLowerCase().indexOf(q) < 0) return false;
      return true;
    });
    var owners = L.staff.filter(function (st) { return list.some(function (p) { return p.owner_id === st.id; }); });
    var cols = ST.filter(function (c) { return (c[0] !== 'not_needed' || L.showNN) && (c[0] !== 'renewal' || list.some(function (p) { return p.status === 'renewal'; })); }).map(function (c) {
      var inCol = shown.filter(function (p) { return p.status === c[0]; });
      return '<section class="lx-col" data-lst="' + c[0] + '" style="--lc:' + c[2] + '" aria-label="' + E(T(c[1])) + '">' +
        '<h2>' + c[1] + ' <span class="num">' + inCol.length + '</span></h2>' +
        (inCol.length ? inCol.map(function (p) { return cardHtml(p, g); }).join('') : '<div class="lx-drop">Přetáhni sem</div>') +
        '</section>';
    }).join('');
    return '<button class="btn sm" data-lx="back" style="margin-bottom:6px">← Všechny okruhy</button>' +
      head(E(T(g.name)), '<span data-noi18n>' + E(T(g.description || '')) + '</span>', userBar(), s.have + ' / ' + s.total + ' ' + T('máme')) +
      (g.helpers ? '<p class="note" style="margin:-10px 0 16px"><b>' + T('Kdo pomáhá') + ':</b> <span data-noi18n>' + E(T(g.helpers)) + '</span></p>' : '') +
      '<div class="row lx-tools">' +
      '<input type="search" id="lxQ" class="search" placeholder="Hledat doklad" value="' + E(L.q) + '">' +
      '<select id="lxOwner" aria-label="Owner"><option value="">Všichni owneři</option><option value="-"' + (L.owner === '-' ? ' selected' : '') + '>Bez ownera</option>' +
      owners.map(function (o) { return '<option value="' + o.id + '"' + (L.owner === o.id ? ' selected' : '') + ' data-noi18n>' + E(o.full_name) + '</option>'; }).join('') + '</select>' +
      '<label class="lx-chk"><input type="checkbox" id="lxNN"' + (L.showNN ? ' checked' : '') + '> Ukázat „Není potřeba“' + (s.by.not_needed ? ' (' + s.by.not_needed + ')' : '') + '</label>' +
      '<button class="btn pri sm" data-lx="new" style="margin-left:auto">+ Nový doklad</button>' +
      '</div>' +
      '<div class="lx-kan">' + cols + '</div>' +
      '<p class="note" style="margin-top:10px">Kartičku přetáhni do jiného sloupce, nebo ji otevři a změň stav. Na mobilu stav měň v detailu.</p>' + (list.some(function (p) { return p.status === 'renewal'; }) ? '' : '<p class="note">Sloupec K obnově se objeví, až se doklad blíží konci platnosti.</p>');
  }

  window.vLicence = function () {
    init();
    if (L.err && !L.loaded) return head('Licence a povolení') + '<div class="empty">' + E(L.err) + '</div>';
    if (!L.sess) return vLogin();
    if (L.loading && !L.loaded) return head('Licence a povolení', '', userBar()) + '<div class="empty">Načítám doklady…</div>';
    if (!L.me) return head('Licence a povolení', '', userBar()) +
      '<div class="empty">' + T('Účet') + ' <b data-noi18n>' + E(L.sess.user && L.sess.user.email) + '</b> ' + T('zatím není spárovaný se záznamem v Týmu. Ať ho ředitel spáruje (totem_staff.auth_user_id).') + '</div>';
    return (L.err ? '<div class="empty" style="margin-bottom:12px">' + E(L.err) + '</div>' : '') + (L.view === 'board' ? vBoard() : vCards());
  };

  /* ---------- detail dokladu ---------- */
  function opt(v, label, sel) { return '<option value="' + E(v) + '"' + (sel ? ' selected' : '') + '>' + label + '</option>'; }
  function ownerSelect(p) {
    return '<select name="owner_id"><option value="">' + T('Bez ownera') + '</option>' + KIND.map(function (k) {
      var ppl = L.staff.filter(function (s) { return s.kind === k[0]; });
      if (!ppl.length) return '';
      return '<optgroup label="' + E(T(k[1])) + '">' + ppl.map(function (s) {
        return '<option value="' + s.id + '"' + (p.owner_id === s.id ? ' selected' : '') + ' data-noi18n>' + E(s.full_name) + (s.organization ? ' · ' + E(s.organization) : '') + '</option>';
      }).join('') + '</optgroup>';
    }).join('') + '</select>';
  }
  function depRow(x, kind, pid) {
    return '<div class="li"><span class="pill" style="box-shadow:inset 3px 0 0 ' + STN[x.status][2] + '">' + T(STN[x.status][1]) + '</span>' +
      '<div class="grow"><button class="lx-link" data-lx="open" data-lid="' + x.id + '"><span class="code" data-noi18n>' + x.code + '</span> <span data-noi18n>' + E(x.title) + '</span></button>' + subCs(x, 'meta') + '</div>' +
      (kind === 'wait' ? '<button class="btn sm" data-lx="undep" data-lid="' + pid + '" data-ldep="' + x.id + '" aria-label="' + E(T('Odebrat závislost')) + '">×</button>' : '') + '</div>';
  }

  function detailHtml(p) {
    var gs = groupsOf(p.id), w = waitsOn(p.id), b = blocks(p.id);
    var src = L.links.filter(function (l) { return l.permit_id === p.id; }).map(function (l) {
      var s = L.sources.find(function (x) { return x.id === l.source_id; }); return s ? { s: s, l: l } : null;
    }).filter(Boolean);
    var cand = L.permits.filter(function (x) { return x.id !== p.id && !w.some(function (y) { return y.id === x.id; }); });
    return '<div class="modal" data-bg="1"><section class="card lx-det" role="dialog" aria-modal="true" aria-label="' + E(T('Doklad')) + '">' +
      '<div class="card-h"><div><div class="eyebrow"><span data-noi18n>' + p.code + '</span> · ' + gs.map(function (g) { return E(T(g.name)); }).join(' · ') + '</div>' +
      '<h2 style="font-size:17px;margin-top:4px;text-transform:none;letter-spacing:0;font-family:var(--f-sans)" data-noi18n>' + E(p.title) + '</h2>' + subCs(p, 'note') + '</div>' +
      '<button class="btn sm" data-act="closeModal">Zavřít</button></div>' +
      (descOf(p) ? '<p class="lx-cbody" style="margin:0" data-noi18n>' + E(descOf(p)) + '</p>' : '') +
      '<table class="kv"><tbody>' +
      (issuerOf(p) ? '<tr><td>Kdo vydává, kde</td><td data-noi18n>' + E(issuerOf(p)) + '</td></tr>' : '') +
      (pick(p, 'online') ? '<tr><td>Online?</td><td data-noi18n>' + E(pick(p, 'online')) + '</td></tr>' : '') +
      (pick(p, 'fee') ? '<tr><td>Poplatek</td><td data-noi18n>' + E(pick(p, 'fee')) + '</td></tr>' : '') +
      (pick(p, 'processing_time') ? '<tr><td>Doba vyřízení</td><td data-noi18n>' + E(pick(p, 'processing_time')) + '</td></tr>' : '') +
      '</tbody></table>' +
      '<form id="lxPermit" data-lid="' + p.id + '" class="lx-form">' +
      '<div class="fgrid">' +
      '<label class="fl">Stav<select name="status">' + ST.map(function (s) { return opt(s[0], s[1], p.status === s[0]); }).join('') + '</select></label>' +
      '<label class="fl">Priorita<select name="priority">' + [1, 2, 3, 4].map(function (n) { return opt(n, n + ' · ' + PRIO[n][0], p.priority === n); }).join('') + '</select></label>' +
      '<label class="fl">Owner' + ownerSelect(p) + '</label>' +
      '<label class="fl">Poznámka k ownerovi<input name="owner_note" value="' + E(p.owner_note || '') + '" placeholder="třeba Chovatel"></label>' +
      '<label class="fl">Platnost do<input type="date" name="valid_until" value="' + E(p.valid_until || '') + '"></label>' +
      '<label class="fl">Obnova po (měsících)<input type="number" min="1" name="renewal_months" value="' + E(p.renewal_months || '') + '"></label>' +
      '</div>' +
      (w.length && blockedBy(p.id).length ? '<p class="lx-wait" style="margin:0">' + T('Čeká na') + ' <span data-noi18n>' + blockedBy(p.id).map(function (x) { return x.code; }).join(', ') + '</span></p>' : '') +
      '<label class="fl">Poznámka<textarea name="note" rows="3" data-noi18n>' + E(p.note || '') + '</textarea></label>' +
      '<label class="fl">Doplní vedení<textarea name="management_note" rows="2" data-noi18n>' + E(p.management_note || '') + '</textarea></label>' +
      '<details class="lx-more"><summary>Údaje o dokladu</summary>' +
      '<div class="fgrid">' +
      '<label class="fl">Oficiální název (španělsky)<input name="title" required value="' + E(p.title) + '" data-noi18n></label>' +
      '<label class="fl">Český název<input name="title_cs" value="' + E(p.title_cs || '') + '" data-noi18n></label>' +
      '</div>' +
      '<label class="fl">Co to je a k čemu (česky)<textarea name="description" rows="4" data-noi18n>' + E(p.description || '') + '</textarea></label>' +
      '<label class="fl">Co to je a k čemu (španělsky)<textarea name="description_es" rows="4" data-noi18n>' + E(p.description_es || '') + '</textarea></label>' +
      '<div class="fgrid">' +
      '<label class="fl">Kdo vydává, kde (česky)<input name="issuer" value="' + E(p.issuer || '') + '"></label>' +
      '<label class="fl">Kdo vydává, kde (španělsky)<input name="issuer_es" value="' + E(p.issuer_es || '') + '"></label>' +
      '<label class="fl">Online? (česky)<input name="online" value="' + E(p.online || '') + '"></label>' +
      '<label class="fl">Online? (španělsky)<input name="online_es" value="' + E(p.online_es || '') + '"></label>' +
      '<label class="fl">Poplatek (česky)<input name="fee" value="' + E(p.fee || '') + '"></label>' +
      '<label class="fl">Poplatek (španělsky)<input name="fee_es" value="' + E(p.fee_es || '') + '"></label>' +
      '<label class="fl">Doba vyřízení (česky)<input name="processing_time" value="' + E(p.processing_time || '') + '"></label>' +
      '<label class="fl">Doba vyřízení (španělsky)<input name="processing_time_es" value="' + E(p.processing_time_es || '') + '"></label>' +
      '</div>' +
      '<label class="fl">Souvisí s<input name="related" value="' + E(p.related || '') + '" data-noi18n></label>' +
      '</details>' +
      '<div class="row" style="justify-content:flex-end"><button class="btn pri" type="submit">Uložit</button></div>' +
      '</form>' +
      '<div class="lx-sec"><h2>Čeká na</h2>' + (w.length ? '<div class="list">' + w.map(function (x) { return depRow(x, 'wait', p.id); }).join('') + '</div>' : '<p class="note">Na nic nečeká.</p>') +
      '<form id="lxDep" data-lid="' + p.id + '" class="row"><select id="lxDepSel" aria-label="' + E(T('Přidat závislost')) + '"><option value="">' + T('Přidat doklad, na který čeká…') + '</option>' +
      cand.map(function (x) { return '<option value="' + x.id + '" data-noi18n>' + x.code + ' · ' + E(x.title.slice(0, 70)) + '</option>'; }).join('') + '</select><button class="btn sm" type="submit">Přidat</button></form></div>' +
      (b.length ? '<div class="lx-sec"><h2>Blokuje</h2><div class="list">' + b.map(function (x) { return depRow(x, 'blocks', p.id); }).join('') + '</div></div>' : '') +
      (src.length ? '<div class="lx-sec"><h2>Zdroje</h2><div class="list">' + src.map(function (x) {
        var s = x.s;
        return '<div class="li"><div class="grow">' + (s.url ? '<a class="lx-a" href="' + E(s.url) + '" target="_blank" rel="noopener" data-noi18n>' + E(s.title) + '</a>' : '<b data-noi18n>' + E(s.title) + '</b>') +
          '<div class="meta" data-noi18n>' + E(s.summary || '') + (s.location ? ' · ' + E(s.location) : '') + (x.l.note ? ' (' + E(x.l.note) + ')' : '') + '</div></div>' +
          '<span class="pill">' + T(s.kind === 'official' ? 'Úřední' : s.kind === 'media' ? 'Média' : 'Interní') + '</span></div>';
      }).join('') + '</div></div>' : '') +
      '<div class="lx-sec"><h2>Komentáře</h2><div class="list" id="lxComments">' + commentsHtml() + '</div>' +
      '<form id="lxComment" data-lid="' + p.id + '" class="lx-form"><textarea id="lxCText" rows="2" placeholder="Napiš, co se děje (volal jsem na úřad, chybí razítko…)" required></textarea>' +
      '<div class="row" style="justify-content:flex-end"><button class="btn sm" type="submit">Přidat komentář</button></div></form></div>' +
      '<p class="note">' + T('Stav změněn') + ' ' + new Date(p.status_changed_at).toLocaleString(loc(), { day: 'numeric', month: 'numeric', year: 'numeric', hour: '2-digit', minute: '2-digit' }) + '</p>' +
      '</section></div>';
  }
  function commentsHtml() {
    if (L.comments === null) return '<p class="note">Načítám…</p>';
    if (!L.comments.length) return '<p class="note">Zatím bez komentářů.</p>';
    return L.comments.map(function (c) {
      var a = person(c.author_id);
      return '<div class="li" style="align-items:flex-start"><span class="av" style="background:' + colorOf(c.author_id || '?') + ';width:26px;height:26px;font-size:11px" aria-hidden="true">' + E(initials(a ? a.full_name : '?')) + '</span>' +
        '<div class="grow"><div class="meta"><b data-noi18n>' + E(a ? a.full_name : '?') + '</b> · ' + new Date(c.created_at).toLocaleString(loc(), { day: 'numeric', month: 'numeric', hour: '2-digit', minute: '2-digit' }) + '</div>' +
        '<div class="lx-cbody" data-noi18n>' + E(c.body) + '</div></div></div>';
    }).join('');
  }

  function openDetail(id, keep) {
    var p = pById(id); if (!p) return;
    var same = L.open === id;
    L.open = id;
    if (!keep || !same) L.comments = null;
    var layer = document.getElementById('layer');
    var scroll = layer.querySelector('.lx-det'); var top = scroll ? scroll.scrollTop : 0;
    layer.innerHTML = detailHtml(p);
    if (same && keep) { var d = layer.querySelector('.lx-det'); if (d) d.scrollTop = top; }
    if (L.comments === null) {
      sb.from('totem_permit_comments').select('id,body,created_at,author_id').eq('permit_id', id).order('created_at').then(function (r) {
        if (L.open !== id) return;
        L.comments = r.data || [];
        var el = document.getElementById('lxComments'); if (el) el.innerHTML = commentsHtml();
      });
    }
  }

  function newDialog() {
    var g = L.groups.find(function (x) { return x.id === L.g; }); if (!g) return;
    document.getElementById('layer').innerHTML = '<div class="modal" data-bg="1"><section class="card" role="dialog" aria-modal="true" aria-label="' + E(T('Nový doklad')) + '" style="max-width:520px">' +
      '<div class="card-h"><h2>Nový doklad <span data-noi18n>· ' + E(T(g.name)) + '</span></h2><button class="btn sm" data-act="closeModal">Zavřít</button></div>' +
      '<form id="lxNew" class="lx-form"><label class="fl">Oficiální název (španělsky)<input id="lxNT" required placeholder="Certificado de…"></label>' +
      '<label class="fl">Český název<input id="lxNTC"></label>' +
      '<div class="fgrid"><label class="fl">Priorita<select id="lxNP">' + [1, 2, 3, 4].map(function (n) { return opt(n, n + ' · ' + PRIO[n][0], n === 2); }).join('') + '</select></label>' +
      '<label class="fl">Stav<select id="lxNS">' + ST.slice(0, 6).map(function (s) { return opt(s[0], s[1], s[0] === 'missing'); }).join('') + '</select></label></div>' +
      '<label class="fl">Co to je a k čemu<textarea id="lxND" rows="3"></textarea></label>' +
      '<div class="row" style="justify-content:flex-end"><button class="btn pri" type="submit">Přidat</button></div></form></section></div>';
    var t = document.getElementById('lxNT'); if (t) t.focus();
  }

  function createPermit() {
    var g = L.groups.find(function (x) { return x.id === L.g; }); if (!g) return;
    var title = document.getElementById('lxNT').value.trim(); if (!title) return;
    var pref = PREF[g.code] || g.code.slice(0, 2).toUpperCase();
    var max = 0; L.permits.forEach(function (p) { var m = p.code.match(new RegExp('^' + pref + '-(\\d+)$')); if (m) max = Math.max(max, +m[1]); });
    var code = pref + '-' + String(max + 1).padStart(2, '0');
    var tcs = (document.getElementById('lxNTC').value || '').trim() || null;
    var row = { code: code, title: title, title_cs: tcs, priority: +document.getElementById('lxNP').value, status: document.getElementById('lxNS').value, description: csOn() ? (document.getElementById('lxND').value.trim() || null) : null, description_es: csOn() ? null : (document.getElementById('lxND').value.trim() || null), created_by: L.me };
    sb.from('totem_permits').insert(row).select().then(function (r) {
      if (r.error) { say('Uložení se nepovedlo: ' + r.error.message); return; }
      var p = r.data[0]; L.permits.push(p);
      var sort = 1 + Math.max.apply(null, [0].concat(L.items.filter(function (i) { return i.group_id === g.id; }).map(function (i) { return i.sort; })));
      return sb.from('totem_permit_group_items').insert({ group_id: g.id, permit_id: p.id, sort: sort }).select().then(function (r2) {
        if (r2.error) { say('Doklad je uložený, ale nepřidal se do karty: ' + r2.error.message); return; }
        L.items.push(r2.data[0]); rerender(); openDetail(p.id); say(T('Přidáno') + ' ' + code);
      });
    });
  }

  /* ---------- události ---------- */
  document.addEventListener('click', function (e) {
    var t = e.target.closest('[data-lx]'); if (!t) return;
    var a = t.dataset.lx, id = t.dataset.lid;
    if (a === 'group') { L.g = id; L.view = 'board'; L.q = ''; L.owner = ''; rerender(); window.scrollTo(0, 0); }
    else if (a === 'back') { L.view = 'cards'; rerender(); window.scrollTo(0, 0); }
    else if (a === 'open') { if (L.drag) return; openDetail(id); }
    else if (a === 'reload') { load(); }
    else if (a === 'logout') { sb.auth.signOut().then(function () { document.getElementById('layer').innerHTML = ''; L.sess = null; L.loaded = false; L.me = null; rerender(); }); }
    else if (a === 'new') { newDialog(); }
    else if (a === 'undep') {
      var dep = t.dataset.ldep;
      sb.from('totem_permit_dependencies').delete().eq('permit_id', id).eq('depends_on_id', dep).select().then(function (r) {
        if (r.error || !r.data.length) { say('Odebrání se nepovedlo'); return; }
        L.deps = L.deps.filter(function (d) { return !(d.permit_id === id && d.depends_on_id === dep); });
        rerender(); openDetail(id, true);
      });
    }
  });
  document.addEventListener('keydown', function (e) {
    if (e.key === 'Escape' && L.open && document.querySelector('.lx-det')) { document.getElementById('layer').innerHTML = ''; L.open = null; return; }
    var t = e.target.closest && e.target.closest('article[data-lx="open"]');
    if (t && (e.key === 'Enter' || e.key === ' ')) { e.preventDefault(); openDetail(t.dataset.lid); }
  });
  document.addEventListener('submit', function (e) {
    var f = e.target;
    if (f.id === 'lxLogin') {
      e.preventDefault();
      var email = document.getElementById('lxEmail').value.trim(), pass = document.getElementById('lxPass').value;
      if (!sb) { L.loginErr = L.err; rerender(); return; }
      L.busy = true; L.loginErr = ''; rerender();
      var ei = document.getElementById('lxEmail'); if (ei) ei.value = email;
      sb.auth.signInWithPassword({ email: email, password: pass }).then(function (r) {
        L.busy = false;
        if (r.error) { L.loginErr = /invalid/i.test(r.error.message) ? T('Špatný e-mail nebo heslo') : r.error.message; rerender(); var x = document.getElementById('lxEmail'); if (x) x.value = email; return; }
        if (!L.sess) { L.sess = r.data.session; setTimeout(load, 0); }
      });
    }
    else if (f.id === 'lxPermit') {
      e.preventDefault();
      var id = f.dataset.lid, fd = new FormData(f), patch = {};
      ['status', 'owner_note', 'note', 'management_note', 'title', 'title_cs', 'description', 'description_es', 'issuer', 'issuer_es', 'online', 'online_es', 'fee', 'fee_es', 'processing_time', 'processing_time_es', 'related'].forEach(function (k) { var v = fd.get(k); if (v !== null) patch[k] = String(v).trim() || null; });
      if (!patch.title) { say('Vyplň název'); return; }
      patch.priority = +fd.get('priority');
      patch.owner_id = fd.get('owner_id') || null;
      patch.valid_until = fd.get('valid_until') || null;
      patch.renewal_months = fd.get('renewal_months') ? +fd.get('renewal_months') : null;
      if (patch.valid_until && patch.status === 'renewal' && daysTo(patch.valid_until) > (pById(id).remind_days_before || 60)) patch.status = 'have';
      savePermit(id, patch, 'Uloženo').then(function (ok) { if (ok) { document.getElementById('layer').innerHTML = ''; L.open = null; } });
    }
    else if (f.id === 'lxComment') {
      e.preventDefault();
      var pid = f.dataset.lid, ta = document.getElementById('lxCText'), body = ta.value.trim(); if (!body) return;
      sb.from('totem_permit_comments').insert({ permit_id: pid, author_id: L.me, body: body }).select().then(function (r) {
        if (r.error) { say('Komentář se neuložil: ' + r.error.message); return; }
        (L.comments || (L.comments = [])).push(r.data[0]); L.ccount[pid] = (L.ccount[pid] || 0) + 1;
        ta.value = ''; document.getElementById('lxComments').innerHTML = commentsHtml(); rerender();
      });
    }
    else if (f.id === 'lxDep') {
      e.preventDefault();
      var p2 = f.dataset.lid, sel = document.getElementById('lxDepSel').value; if (!sel) return;
      if (waitsOn(sel).some(function (x) { return x.id === p2; })) { say('Tohle by byla závislost do kruhu'); return; }
      sb.from('totem_permit_dependencies').insert({ permit_id: p2, depends_on_id: sel }).select().then(function (r) {
        if (r.error) { say('Závislost se neuložila: ' + r.error.message); return; }
        L.deps.push(r.data[0]); rerender(); openDetail(p2, true);
      });
    }
    else if (f.id === 'lxNew') { e.preventDefault(); createPermit(); }
  });
  /* hledání a filtry bez ztráty fokusu */
  document.addEventListener('input', function (e) {
    if (e.target.id === 'lxQ') { L.q = e.target.value; var pos = e.target.selectionStart; rerender(); var q = document.getElementById('lxQ'); if (q) { q.focus(); q.setSelectionRange(pos, pos); } }
  });
  document.addEventListener('change', function (e) {
    if (e.target.id === 'lxOwner') { L.owner = e.target.value; rerender(); }
    if (e.target.id === 'lxNN') { L.showNN = e.target.checked; rerender(); }
  });
  /* drag and drop mezi sloupci */
  document.addEventListener('dragstart', function (e) {
    var c = e.target.closest && e.target.closest('.lx-card'); if (!c) return;
    L.drag = c.dataset.lid; e.dataTransfer.effectAllowed = 'move'; e.dataTransfer.setData('text/plain', L.drag); c.classList.add('lx-dragging');
  });
  document.addEventListener('dragend', function () { setTimeout(function () { L.drag = null; }, 0); document.querySelectorAll('.lx-over,.lx-dragging').forEach(function (x) { x.classList.remove('lx-over', 'lx-dragging'); }); });
  document.addEventListener('dragover', function (e) {
    var col = e.target.closest && e.target.closest('.lx-col'); if (!col || !L.drag) return;
    e.preventDefault(); document.querySelectorAll('.lx-over').forEach(function (x) { if (x !== col) x.classList.remove('lx-over'); }); col.classList.add('lx-over');
  });
  document.addEventListener('drop', function (e) {
    var col = e.target.closest && e.target.closest('.lx-col'); if (!col || !L.drag) return;
    e.preventDefault(); var id = L.drag; L.drag = null; setStatus(id, col.dataset.lst);
  });
  /* zavření detailu kliknutím vedle */
  document.addEventListener('click', function (e) { if (e.target.dataset && e.target.dataset.bg) L.open = null; if (e.target.closest && e.target.closest('[data-act="closeModal"]')) L.open = null; });

  /* ---------- vzhled ---------- */
  var css = document.createElement('style');
  css.textContent = [
    '.lx-gcard{all:unset;box-sizing:border-box;cursor:pointer;background:var(--surface);border:1px solid var(--line);border-radius:12px;padding:18px;display:flex;flex-direction:column;gap:12px;min-width:0}',
    '.lx-gcard:hover{border-color:var(--accent)}.lx-gcard:focus-visible{outline:2px solid var(--gold)}',
    '.lx-desc{margin:0;color:var(--muted);font-size:13.5px;display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical;overflow:hidden}',
    '.lx-big{display:flex;align-items:baseline;gap:8px}.lx-big b{font-size:30px;color:var(--ink);font-weight:600;line-height:1}.lx-big span{color:var(--muted)}',
    '.lx-seg{display:flex;height:10px;border-radius:99px;overflow:hidden;background:var(--fill)}.lx-seg i{display:block;height:100%}',
    '.lx-tools{margin-bottom:14px}.lx-chk{display:inline-flex;gap:6px;align-items:center;font-size:13px;color:var(--muted);font-weight:600}',
    '.lx-kan{display:grid;grid-auto-flow:column;grid-auto-columns:minmax(196px,1fr);gap:12px;overflow-x:auto;padding-bottom:8px;align-items:start}',
    '.lx-col{background:var(--fill);border-radius:12px;padding:10px;display:flex;flex-direction:column;gap:9px;min-width:0;min-height:120px;box-shadow:inset 0 3px 0 var(--lc)}',
    '.lx-col h2{font-size:12px;padding:4px 2px 2px}.lx-col h2 span{color:var(--muted);font-weight:500;margin-left:4px}',
    '.lx-col.lx-over{outline:2px dashed var(--gold);outline-offset:-2px}',
    '.lx-drop{border:1px dashed var(--line);border-radius:9px;padding:14px 6px;text-align:center;color:var(--muted);font-size:12.5px}',
    '.lx-card{background:var(--surface);border:1px solid var(--line);border-radius:10px;padding:10px 11px;display:flex;flex-direction:column;gap:7px;cursor:grab;min-width:0}',
    '.lx-card:hover{border-color:var(--accent)}.lx-card:focus-visible{outline:2px solid var(--gold)}.lx-card.lx-dragging{opacity:.45}',
    '.lx-card.lx-blk{box-shadow:inset 3px 0 0 var(--bad)}',
    '.lx-ct{display:flex;justify-content:space-between;align-items:center;gap:6px}.lx-ct .code{color:var(--muted);font-size:12px}',
    '.lx-t{color:var(--ink);font-weight:600;font-size:14px;line-height:1.3}',
    '.lx-wait{font-size:12px;font-weight:600;color:var(--bad)}',
    '.lx-cs{font-size:12px;color:var(--muted);line-height:1.3;margin-top:-3px}',
    '.lx-cf{display:flex;justify-content:space-between;align-items:center;gap:6px;flex-wrap:wrap;font-size:12.5px}',
    '.lx-own{display:inline-flex;align-items:center;gap:6px;min-width:0;font-weight:600;color:var(--body)}.lx-mut{color:var(--muted);font-weight:500}',
    '.lx-av0{width:22px;height:22px;border-radius:50%;border:1.5px dashed var(--line);flex:none;display:inline-block}',
    '.lx-also{font-size:11.5px;color:var(--muted)}',
    '.lx-login{max-width:420px}.lx-form{display:flex;flex-direction:column;gap:10px}.lx-form textarea{width:100%;resize:vertical}.lx-err{color:var(--bad);margin:0;font-weight:600;font-size:13px}',
    '.lx-det{max-width:760px!important}.lx-sec{border-top:1px solid var(--line);padding-top:12px;display:flex;flex-direction:column;gap:8px}',
    '.lx-more{border:1px solid var(--line);border-radius:10px;padding:8px 12px}.lx-more summary{cursor:pointer;font-weight:600;color:var(--ink)}.lx-more[open]{display:flex;flex-direction:column;gap:10px}',
    '.lx-link{all:unset;cursor:pointer;color:var(--ink);font-weight:600}.lx-link:hover{color:var(--accent)}.lx-link:focus-visible{outline:2px solid var(--gold)}',
    '.lx-a{color:var(--accent);font-weight:600;text-decoration:none}.lx-a:hover{text-decoration:underline}',
    '.lx-cbody{white-space:pre-wrap;color:var(--ink)}',
    '@media (max-width:820px){.lx-kan{grid-auto-columns:minmax(78vw,1fr)}}'
  ].join('\n');
  document.head.appendChild(css);

  window.TotemLicence = { state: L, reload: load };
})();
