/* TemanAngka — UI layer. Semua logika soal, skor, dan penyimpanan ada di Rust (src-tauri/src/lib.rs). */
(() => {
  const isTauri = !!(window.__TAURI__ && window.__TAURI__.core);
  const invoke = isTauri ? window.__TAURI__.core.invoke : (cmd, args) => window.__MOCK__(cmd, args);
  const app = document.getElementById('app');
  const toastEl = document.getElementById('toast');
  const backupFile = document.getElementById('backup-file');
  const AUTH_KEY = 'teman-angka.offline.session.v1';
  const COUNTS = [5, 10, 15, 20];

  let MODES = {};
  let auth = { token: null, profile: null, ready: false };
  let history = [];
  let state = { view: 'gate', setup: null, session: null, record: null, historyFilter: 'all' };

  const esc = v => String(v ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const fmt = n => new Intl.NumberFormat('id-ID').format(n);
  const formatDate = new Intl.DateTimeFormat('id-ID', { dateStyle: 'medium', timeStyle: 'short' });
  const formatShortDate = new Intl.DateTimeFormat('id-ID', { day: 'numeric', month: 'short' });
  const dateOf = str => { try { return formatDate.format(new Date(str)); } catch { return 'Tanggal tidak diketahui'; } };
  const owns = (obj, key) => Object.prototype.hasOwnProperty.call(obj, key);
  const OPERATORS = { add: '+', sub: '−', mul: '×', div: '÷' };
  const equation = q => q.nums.join(' ' + OPERATORS[q.type] + ' ');
  const questionKey = q => {
    const numbers = (q.type === 'mul' || q.type === 'add') ? [...q.nums].sort((a, b) => a - b) : q.nums;
    return q.type + ':' + numbers.join(',');
  };

  const readRaw = (key, fallback) => { try { const v = localStorage.getItem(key); return v ? JSON.parse(v) : fallback; } catch { return fallback; } };
  const writeRaw = (key, v) => { try { if (v === null) localStorage.removeItem(key); else localStorage.setItem(key, JSON.stringify(v)); } catch { /* storage penuh */ } };
  const draftKey = () => auth.profile ? `teman-angka.${auth.profile.id}.draft.v2` : '';
  const persistDraft = () => writeRaw(draftKey(), state.session || null);

  let toastTimer;
  function toast(message) {
    toastEl.textContent = message;
    toastEl.hidden = false;
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => { toastEl.hidden = true; }, 3000);
  }

  function calculateScore(items) {
    const total = items.length;
    const independent = items.filter(i => i.independent).length;
    const solved = items.filter(i => i.solved).length;
    return { total, independent, solved, practice: total - independent, score: total ? Math.round(independent * 100 / total) : 0 };
  }
  function historyStats(records) {
    const questions = records.reduce((t, r) => t + r.items.length, 0);
    const independent = records.reduce((t, r) => t + r.items.filter(i => i.independent).length, 0);
    return { sessions: records.length, questions, average: questions ? Math.round(independent * 100 / questions) : null };
  }
  function reviewQuestions(records) {
    const pending = new Map();
    for (const session of [...records].sort((a, b) => new Date(a.date) - new Date(b.date))) {
      for (const item of session.items) {
        const key = questionKey(item.q);
        if (item.independent) pending.delete(key); else pending.set(key, item.q);
      }
    }
    return [...pending.values()];
  }
  const getLevelLabel = (mode, level, table) => {
    if (mode === 'review') return 'Soal yang perlu dilatih';
    if (mode === 'multiply' && level === 'm-custom') return `Tabel ${table}`;
    if (mode === 'division' && level === 'd-custom') return `Pembagi ${table}`;
    return MODES[mode]?.levels.find(l => l.id === level)?.title || MODES[mode]?.title || 'Latihan';
  };
  const createId = () => (crypto.randomUUID ? crypto.randomUUID() : `session-${Date.now()}-${Math.random().toString(36).slice(2, 10)}`);

  function render() {
    if (!auth.ready) {
      document.body.dataset.view = 'gate';
      app.innerHTML = `<section class="loading-card"><span class="brand-mark"><span>+</span><span>×</span></span><h1>Menyiapkan profilmu</h1><p>Mengambil data latihan di perangkat…</p></section>`;
      return;
    }
    if (!auth.profile) { document.body.dataset.view = 'gate'; app.innerHTML = renderGate(); return; }
    document.body.dataset.view = state.view;
    const active = ['history', 'detail'].includes(state.view) ? 'history' : state.view === 'guide' ? 'guide' : 'home';
    document.querySelectorAll('[data-nav]').forEach(el => {
      if (el.dataset.nav === active) el.setAttribute('aria-current', 'page'); else el.removeAttribute('aria-current');
    });
    app.innerHTML = ({ home: renderHome, setup: renderSetup, quiz: renderQuiz, result: renderResult, history: renderHistory, detail: renderDetail, guide: renderGuide }[state.view] || renderHome)();
  }
  function changeView(view, scroll = true) { state.view = view; render(); if (scroll) window.scrollTo({ top: 0, left: 0, behavior: 'auto' }); }

  const btn = (label, action, cls = 'primary', extra = '') => `<button type="button" class="button ${cls}" data-action="${action}" ${extra}>${esc(label)}</button>`;
  const badge = (text, cls = '') => `<span class="pill ${cls}">${esc(text)}</span>`;
  const backButton = (label = 'Kembali', action = 'home') => `<button type="button" class="back-button" data-action="${action}">${esc(label)}</button>`;
  const modeIcon = mode => `<span class="mode-icon ${modeTone(mode)}" aria-hidden="true">${esc(MODES[mode]?.icon || '+')}</span>`;
  const modeTone = mode => ({ multiply: '', addition: 'add', subtraction: 'sub', division: 'div', mixed: 'mix', review: 'review' }[mode] || '');
  const statCard = (label, value, note) => `<div class="panel stat-card"><p class="stat-label">${esc(label)}</p><div class="stat-number">${esc(value)}</div><p class="stat-note">${esc(note)}</p></div>`;
  const statsHtml = records => {
    const s = historyStats(records);
    return `<div class="stat-grid">${statCard('Sesi selesai', fmt(s.sessions), 'Latihan tercatat')}${statCard('Akurasi mandiri', s.average === null ? '—' : `${s.average}%`, 'Semua soal')}${statCard('Soal selesai', fmt(s.questions), 'Sudah dipelajari')}</div>`;
  };

  function profileStrip() {
    return `<section class="profile-strip" aria-label="Profil aktif"><div class="profile-copy"><span class="profile-avatar" aria-hidden="true">${esc(auth.profile.name[0].toUpperCase())}</span><div><span class="profile-caption">Teman belajar</span><strong>${esc(auth.profile.name)}</strong></div></div>${btn('Ganti pengguna', 'switch-profile', 'secondary small-btn')}</section>`;
  }

  function renderGate() {
    return `<section class="panel cloud-gate profile-gate"><div class="brand-mark" aria-hidden="true"><span>+</span><span>×</span></div><div class="eyebrow">TemanAngka<span class="gate-byline">by EshanRayyan</span></div><h1>Siapa yang belajar hari ini?</h1><p>Masukkan nama panggilan dan PIN. Profil baru dibuat otomatis di perangkat ini; gunakan nama dan PIN yang sama untuk melihat riwayat lama.</p><form id="profile-form" class="profile-form"><div class="profile-field"><label for="profile-name">Nama panggilan</label><input type="text" id="profile-name" name="nama" placeholder="Contoh: Bintang7" autocomplete="username" maxlength="40" minlength="2" required><span class="field-hint">Pakai nama panggilan yang unik, bukan nama lengkap.</span></div><div class="profile-field"><label for="profile-pin">PIN pribadi (6 angka)</label><input type="password" id="profile-pin" name="pin" inputmode="numeric" pattern="[0-9]{6}" minlength="6" maxlength="6" placeholder="••••••" autocomplete="off" required><span class="field-hint">Buat PIN baru pada pemakaian pertama, lalu ingat PIN-mu.</span></div><button class="button primary full" type="submit">Mulai / Masuk belajar</button></form><div class="cloud-gate-note">Semua data tersimpan di perangkat ini. Tidak ada akun Google dan tidak ada data yang dikirim ke internet.</div></section>`;
  }

  function renderHome() {
    const bank = reviewQuestions(history);
    const resume = state.session ? `<section class="resume-card"><div><strong>Latihan belum selesai</strong><p>${esc(MODES[state.session.mode].label)} · Soal ${state.session.index + 1} dari ${state.session.questions.length}</p></div>${btn('Lanjutkan latihan', 'resume', 'primary small-btn')}</section>` : '';
    const cards = Object.entries(MODES).filter(([k]) => ['multiply', 'addition', 'subtraction', 'division'].includes(k)).map(([key, m]) => `<article class="mode-card"><div class="mode-top">${modeIcon(key)}${badge(key === 'multiply' || key === 'division' ? '1–10' : key === 'addition' ? 'Hasil 1–170' : 'Angka 0–170', key === 'addition' ? 'teal' : key === 'subtraction' ? 'sub' : '')}</div><div class="mode-copy"><h3>${esc(m.title)}</h3><p>${esc(modeBlurb(key))}</p></div>${btn('Mulai ' + m.title.toLowerCase(), 'choose-mode', ['addition', 'subtraction', 'division'].includes(key) ? modeTone(key) : 'primary', `data-mode="${key}"`)}</article>`).join('');
    return `${profileStrip()}<section class="hero"><div><div class="eyebrow">Misi angka hari ini</div><h1>Ayo bermain dengan <em>angka!</em></h1><p>Belajar tambah, kurang, kali, dan bagi selangkah demi selangkah. Tidak perlu cepat, yang penting paham.</p></div><div class="hero-art"><img class="hero-char" src="assets/character.png" alt="Maskot TemanAngka"></div></section>
    ${resume}
    <div class="section-head"><div><h2>Pilih latihanmu</h2><p>Mulai dari yang nyaman, lalu naik level.</p></div></div>
    <section class="mode-grid" aria-label="Jenis latihan">${cards}</section>
    <div class="quick-grid">
      <button type="button" class="quick-card" data-action="choose-mode" data-mode="mixed">${modeIcon('mixed')}<span class="quick-copy"><strong>Latihan campuran</strong><p>Empat operasi berhitung dalam satu sesi.</p></span>${badge('Acak', 'gold')}</button>
      <button type="button" class="quick-card" data-action="choose-mode" data-mode="review">${modeIcon('review')}<span class="quick-copy"><strong>Ulang soal sulit</strong><p>${bank.length ? `${bank.length} soal menunggu untuk dikuasai.` : 'Soal yang masih sulit akan muncul di sini.'}</p></span>${badge(bank.length ? `${bank.length} soal` : '0 soal', 'coral')}</button>
    </div>
    <div class="section-head"><div><h2>Perjalanan belajarmu</h2><p>${history.length ? 'Setiap latihan adalah langkah maju.' : 'Selesaikan satu sesi untuk mulai mencatat nilai.'}</p></div>${btn('Lihat riwayat', 'history', 'text-button small-btn')}</div>
    ${statsHtml(history)}
    <div class="note-card"><div class="note-icon" aria-hidden="true">✦</div><div><strong>Untuk orang tua</strong><p>Latihan 5–10 soal secara rutin lebih nyaman daripada memaksa anak mengejar waktu. Mulai dengan pemahaman angka simpanan.</p>${btn('Panduan belajar', 'guide', 'text-button small-btn')}</div></div>`;
  }
  function modeBlurb(key) {
    return {
      multiply: 'Kenali pola perkalian dasar dan latih tabel yang masih membingungkan.',
      addition: 'Dari satuan, puluhan, hingga penjumlahan tiga angka untuk bekal perkalian silang.',
      subtraction: 'Belajar mengurangi satuan, puluhan, hingga 170, termasuk teknik meminjam.',
      division: 'Berlatih membagi rata tanpa sisa, dari pembagi yang mudah hingga tabel 1–10.'
    }[key] || '';
  }

  function newSetup(mode) {
    if (!owns(MODES, mode)) return;
    state.setup = { mode, level: MODES[mode].levels[0]?.id || 'review', count: 10, table: 6, review: mode === 'review' ? reviewQuestions(history) : [] };
    changeView('setup');
  }

  function renderSetup() {
    const s = state.setup;
    if (!s) return renderHome();
    const mode = MODES[s.mode];
    const isReview = s.mode === 'review';
    const reviewCount = s.review.length;
    const customTable = (s.mode === 'multiply' && s.level === 'm-custom') || (s.mode === 'division' && s.level === 'd-custom');
    const levelHtml = mode.levels.map(l => `<button type="button" class="level-card" data-action="set-level" data-level="${l.id}" aria-pressed="${s.level === l.id}"><div class="radio-dot" aria-hidden="true"></div><span class="level-title">${esc(l.title)}</span><span class="level-detail">${esc(l.detail)}</span><span class="level-example">${esc(l.example)}</span>${l.tag ? badge(l.tag, l.tag === 'Bonus' ? 'gold' : 'teal') : ''}</button>`).join('');
    return `<section class="setup-shell"><div class="page-top"><div class="setup-heading">${modeIcon(s.mode)}<div><h1>${esc(mode.label)}</h1><p>${isReview ? 'Kuatkan kembali yang belum lancar.' : 'Atur latihan sesuai kemampuanmu.'}</p></div></div>${backButton()}</div>
    <div class="panel setup-panel">${isReview ? `<div class="subhead"><h2>${reviewCount ? 'Siap mencoba lagi?' : 'Belum ada soal untuk diulang'}</h2><p>${reviewCount ? `Ada ${reviewCount} soal yang sebelumnya memerlukan bantuan. Soal akan dipilih secara acak.` : 'Selesaikan latihan biasa dahulu. Soal yang perlu dilatih kembali akan tersimpan otomatis.'}</p></div>${reviewCount ? `<div class="note-card" style="margin-top:0"><div class="note-icon">✦</div><div><strong>Kesempatan baru</strong><p>Soal yang berhasil dijawab benar pada percobaan pertama tanpa petunjuk akan keluar dari daftar ulang.</p></div></div>` : `<div class="empty-state"><span class="empty-graphic">✓</span>${btn('Pilih latihan', 'home', 'primary')}</div>`}` : `<div class="subhead"><h2>Pilih level</h2><p>Mulai dari level yang membuatmu merasa percaya diri.</p></div><div class="level-grid">${levelHtml}</div>${customTable ? `<div class="custom-table"><label for="table-select">${s.mode === 'division' ? 'Pilih angka pembagi' : 'Tabel perkalian'}</label><select id="table-select" class="select">${Array.from({ length: 10 }, (_, i) => `<option value="${i + 1}" ${s.table === i + 1 ? 'selected' : ''}>${s.mode === 'division' ? 'Pembagi' : 'Tabel'} ${i + 1}</option>`).join('')}</select></div>` : ''}`}
    ${!isReview || reviewCount ? `<div class="setup-footer"><div><span class="count-label">Jumlah soal</span><div class="count-options" aria-label="Jumlah soal">${COUNTS.map(n => `<button class="count-option" type="button" data-action="set-count" data-count="${n}" aria-pressed="${s.count === n}">${n}</button>`).join('')}</div></div>${btn('Mulai latihan', 'start', 'primary')}</div><p class="setup-hint">${isReview && reviewCount < s.count ? `Sesi ini berisi ${reviewCount} soal yang tersedia. ` : customTable && s.count > 10 ? 'Jika lebih dari 10 soal, beberapa fakta hitung akan diulang. ' : ''}Tidak ada batas waktu. Gunakan petunjuk jika perlu.</p>` : ''}</div></section>`;
  }

  async function makeSession(settings) {
    let questions;
    try {
      questions = await invoke('generate', { mode: settings.mode, level: settings.level || 'review', count: settings.count || 10, table: settings.table || 6, review: settings.review || [] });
    } catch (err) {
      toast(String(err && err.message ? err.message : err));
      return false;
    }
    state.session = { id: createId(), mode: settings.mode, level: settings.level, table: settings.table || 6, questions, index: 0, results: [], entry: '', attempts: 0, firstAnswer: null, usedHint: false, phase: 'answering', hintVisible: false, hint: '', solution: [], lastWrong: false };
    persistDraft();
    changeView('quiz');
    return true;
  }

  function confirmReplace(onConfirm) {
    if (!state.session) { onConfirm(); return; }
    const backdrop = document.createElement('div');
    backdrop.className = 'dialog-backdrop';
    backdrop.innerHTML = `<div class="dialog" role="dialog" aria-modal="true" aria-labelledby="replace-title"><h2 id="replace-title">Mulai latihan baru?</h2><p>Latihan sebelumnya belum selesai. Memulai latihan baru akan menggantikannya. Riwayat sesi yang sudah selesai tetap aman.</p><div class="button-group"><button type="button" class="button secondary" data-confirm="cancel">Batal</button><button type="button" class="button primary" data-confirm="yes">Mulai baru</button></div></div>`;
    document.body.append(backdrop);
    const close = yes => { backdrop.remove(); if (yes) onConfirm(); };
    backdrop.addEventListener('click', e => { const t = e.target.closest('[data-confirm]'); if (t) close(t.dataset.confirm === 'yes'); else if (e.target === backdrop) close(false); });
  }

  function keypadHtml() {
    return `<div class="keypad" aria-label="Papan angka">${[1, 2, 3, 4, 5, 6, 7, 8, 9].map(n => `<button type="button" class="key" data-action="digit" data-digit="${n}" aria-label="${n}">${n}</button>`).join('')}<button type="button" class="key utility" data-action="clear" aria-label="Hapus semua angka">Hapus</button><button type="button" class="key" data-action="digit" data-digit="0" aria-label="0">0</button><button type="button" class="key utility" data-action="backspace" aria-label="Hapus satu angka"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M8 5h13v14H8L2 12zM12 9l6 6m0-6-6 6"/></svg></button></div>`;
  }
  const solutionHtml = () => `<div class="solution-card"><strong>Cara menghitung</strong><ul>${(state.session?.solution || []).map(l => `<li>${esc(l)}</li>`).join('')}</ul></div>`;

  function renderQuiz() {
    const s = state.session;
    if (!s) return renderHome();
    const q = s.questions[s.index];
    const done = s.phase !== 'answering';
    const independent = s.results.filter(i => i.independent).length;
    const shown = done ? String(q.answer) : (s.entry || '?');
    let support = '';
    if (s.phase === 'correct') {
      const item = s.results[s.results.length - 1];
      support = `<div class="feedback good" role="status"><span class="feedback-icon">✓</span><div><strong>Benar! Hebat!</strong><br>${item.independent ? 'Kamu menjawab dengan benar tanpa bantuan.' : 'Kamu berhasil setelah berlatih. Teruskan!'}</div></div>`;
    } else if (s.phase === 'revealed') {
      support = `<div class="feedback info" role="status"><span class="feedback-icon">✦</span><div><strong>Ini jawabannya.</strong><br>Pelajari caranya, lalu coba lagi nanti. Tidak apa-apa!</div></div>${solutionHtml()}`;
    } else {
      if (s.lastWrong) support += `<div class="feedback try" role="status"><span class="feedback-icon">☺</span><div><strong>Belum tepat, yuk coba lagi!</strong><br>${s.attempts > 1 ? 'Lihat petunjuk jika perlu, atau pelajari cara menghitungnya.' : 'Periksa kembali perhitungannya.'}</div></div>`;
      if (s.hintVisible) support += `<div class="feedback info" role="status"><span class="feedback-icon">✦</span><div><strong>Petunjuk</strong><br>${esc(s.hint)}</div></div>`;
    }
    const percent = Math.round(s.results.length / s.questions.length * 100);
    return `<section class="quiz-shell"><div class="quiz-top"><span class="quiz-type">${esc(MODES[s.mode].label)} · ${esc(getLevelLabel(s.mode, s.level, s.table))}</span>${backButton('Jeda', 'pause')}</div><div class="quiz-progress-meta"><span>Soal ${s.index + 1} dari ${s.questions.length}</span><span class="accuracy-live">✓ ${independent} mandiri</span></div><div class="progress-track" role="progressbar" aria-label="Soal selesai" aria-valuemin="0" aria-valuemax="${s.questions.length}" aria-valuenow="${s.results.length}"><div class="progress-fill" style="width:${percent}%"></div></div>
    <div class="panel quiz-panel"><div class="quiz-grid"><div class="question-area"><div class="question-box"><div class="question-title">Berapa hasilnya?</div><div class="question-equation ${q.nums.length === 3 ? 'triple' : ''}">${esc(equation(q))}</div><output class="answer-output ${!s.entry && !done ? 'empty' : ''} ${s.phase === 'correct' ? 'correct' : s.phase === 'revealed' ? 'revealed' : ''}" id="answer-output" tabindex="0" aria-label="Jawaban" aria-live="polite">${esc(shown)}</output></div>${support}</div><div class="quiz-form">${done ? `<div class="note-card" style="margin:0"><div class="note-icon">${s.phase === 'correct' ? '★' : '✦'}</div><div><strong>${s.phase === 'correct' ? 'Kerja bagus!' : 'Tetap semangat!'}</strong><p>${s.index === s.questions.length - 1 ? 'Semua soal sudah dipelajari. Lihat hasil latihanmu.' : 'Siap untuk soal selanjutnya?'}</p></div></div>${btn(s.index === s.questions.length - 1 ? 'Lihat hasil' : 'Soal berikutnya', 'next', 'primary full next-action')}` : `${keypadHtml()}<button type="button" class="button primary full" id="check-button" data-action="check" ${s.entry === '' ? 'disabled' : ''}>Cek jawaban</button><div class="helper-buttons">${btn(s.hintVisible ? 'Petunjuk terbuka' : '✦ Petunjuk', 'hint', 'secondary', s.hintVisible ? 'disabled' : '')}${btn('Lihat cara', 'reveal', 'neutral')}</div><p class="quiz-helper-note">Nilai mandiri dihitung dari jawaban pertama tanpa petunjuk. Tidak ada batas waktu.</p>`}</div></div></div></section>`;
  }

  function updateEntry() {
    const s = state.session;
    if (!s) return;
    const output = document.getElementById('answer-output');
    const check = document.getElementById('check-button');
    if (output) { output.textContent = s.entry || '?'; output.classList.toggle('empty', !s.entry); }
    if (check) check.disabled = !s.entry;
    persistDraft();
  }
  function changeEntry(action, digit) {
    const s = state.session;
    if (state.view !== 'quiz' || !s || s.phase !== 'answering') return;
    if (action === 'digit' && /^\d$/.test(digit) && s.entry.length < 4) s.entry = s.entry === '0' ? String(digit) : s.entry + digit;
    else if (action === 'clear') s.entry = '';
    else if (action === 'backspace') s.entry = s.entry.slice(0, -1);
    updateEntry();
  }
  async function checkAnswer() {
    const s = state.session;
    if (state.view !== 'quiz' || !s || s.phase !== 'answering' || !s.entry) return;
    const q = s.questions[s.index];
    const entered = Number(s.entry);
    s.attempts++;
    if (s.firstAnswer === null) s.firstAnswer = entered;
    if (entered === q.answer) {
      s.results.push({ q, solved: true, revealed: false, attempts: s.attempts, usedHint: s.usedHint, independent: s.attempts === 1 && !s.usedHint, firstAnswer: s.firstAnswer });
      s.phase = 'correct'; s.lastWrong = false; s.hintVisible = false;
    } else {
      s.lastWrong = true; s.entry = '';
    }
    persistDraft(); render();
    if (s.phase === 'answering') document.getElementById('answer-output')?.focus({ preventScroll: true });
    else document.querySelector('[data-action="next"]')?.focus({ preventScroll: true });
  }
  async function showHint() {
    const s = state.session;
    if (state.view !== 'quiz' || !s || s.phase !== 'answering' || s.hintVisible) return;
    s.usedHint = true; s.hintVisible = true;
    try { s.hint = await invoke('get_hint', { question: s.questions[s.index] }); } catch { s.hint = ''; }
    persistDraft(); render();
  }
  async function revealAnswer() {
    const s = state.session;
    if (state.view !== 'quiz' || !s || s.phase !== 'answering') return;
    const q = s.questions[s.index];
    s.usedHint = true;
    s.results.push({ q, solved: false, revealed: true, attempts: s.attempts, usedHint: true, independent: false, firstAnswer: s.firstAnswer });
    s.phase = 'revealed'; s.lastWrong = false; s.hintVisible = false;
    try { s.solution = await invoke('get_solution', { question: q }); } catch { s.solution = []; }
    persistDraft(); render();
    document.querySelector('[data-action="next"]')?.focus({ preventScroll: true });
  }
  async function finish() {
    const s = state.session;
    if (!s || s.results.length !== s.questions.length) return;
    const record = { id: s.id, date: new Date().toISOString(), mode: s.mode, level: s.level, table: s.table, items: s.results.map(r => ({ q: r.q, solved: r.solved, revealed: r.revealed, attempts: r.attempts, usedHint: r.usedHint, independent: r.independent, firstAnswer: r.firstAnswer })) };
    history = [record, ...history].sort((a, b) => new Date(b.date) - new Date(a.date));
    state.record = record; state.session = null;
    writeRaw(draftKey(), null);
    state.view = 'result'; render();
    window.scrollTo({ top: 0, left: 0, behavior: 'auto' });
    try {
      await invoke('save_history', { token: auth.token, records: history });
      toast('Nilai tersimpan di perangkat ini.');
    } catch (err) {
      toast('Nilai tampil, tapi gagal disimpan: ' + (err.message || err));
    }
  }
  function nextQuestion() {
    const s = state.session;
    if (state.view !== 'quiz' || !s || s.phase === 'answering') return;
    if (s.index === s.questions.length - 1) { void finish(); return; }
    s.index++; s.entry = ''; s.attempts = 0; s.firstAnswer = null; s.usedHint = false; s.phase = 'answering'; s.hintVisible = false; s.hint = ''; s.solution = []; s.lastWrong = false;
    persistDraft(); render();
    window.scrollTo({ top: 0, left: 0, behavior: 'auto' });
    document.getElementById('answer-output')?.focus({ preventScroll: true });
  }
  function reviewSpecific(record) {
    const qs = [...new Map(record.items.filter(i => !i.independent).map(i => [questionKey(i.q), i.q])).values()];
    if (!qs.length) { toast('Semua soal pada sesi ini sudah dikuasai mandiri.'); return; }
    confirmReplace(() => makeSession({ mode: 'review', level: 'review', count: qs.length, table: 6, review: qs }));
  }

  function scoreHtml(record) {
    const { score, independent, solved, total, practice } = calculateScore(record.items);
    return `<div class="score-area"><div class="score-ring" style="--pct:${score}" role="img" aria-label="Nilai mandiri ${score} dari 100"><div class="score-ring-inner"><strong>${score}</strong><small>Nilai / 100</small></div></div><div class="score-metrics"><div class="score-metric"><span>Benar mandiri</span><strong>${independent} / ${total}</strong></div><div class="score-metric"><span>Total dijawab benar</span><strong>${solved} / ${total}</strong></div><div class="score-metric"><span>Perlu latihan ulang</span><strong>${practice} soal</strong></div></div></div><p class="score-note">Nilai mandiri = benar pada percobaan pertama tanpa petunjuk, dibagi jumlah soal.</p>`;
  }
  function questionListHtml(items) {
    return `<div class="question-list">${items.map(item => {
      const needs = !item.independent;
      const detail = item.independent ? 'Benar pada percobaan pertama' : item.revealed ? (item.firstAnswer === null ? 'Melihat cara menghitung' : `Jawaban pertama: ${item.firstAnswer} · Melihat cara`) : `${item.firstAnswer !== null && item.firstAnswer !== item.q.answer ? `Jawaban pertama: ${item.firstAnswer} · ` : ''}${item.usedHint ? 'Menggunakan petunjuk' : `${item.attempts} percobaan`}`;
      return `<article class="question-row ${needs ? 'needs' : ''}"><div class="round-indicator" aria-hidden="true">${needs ? '✦' : '✓'}</div><div class="qrow-main"><strong>${esc(equation(item.q))} = ${item.q.answer}</strong><small>${esc(detail)}</small></div>${badge(needs ? 'Latih lagi' : 'Mandiri', needs ? 'gold' : 'teal')}</article>`;
    }).join('')}</div>`;
  }
  function renderResult() {
    const r = state.record;
    if (!r) return renderHome();
    const stats = calculateScore(r.items);
    const headline = stats.score === 100 ? 'Luar biasa!' : stats.score >= 70 ? 'Kerja bagus!' : 'Sesi selesai, hebat!';
    return `${profileStrip()}<div class="panel finished-panel"><header class="finish-header"><div class="finish-stars" aria-hidden="true">★ ✦ ★</div><h1>${headline}</h1><p>${esc(MODES[r.mode].label)} · ${esc(getLevelLabel(r.mode, r.level, r.table))}</p></header>${scoreHtml(r)}<div class="finish-actions">${stats.practice ? btn('Ulang soal yang sulit', 'review-record', 'primary') : btn('Latihan lagi', 'again', 'primary')}${btn('Lihat riwayat', 'history', 'secondary')}${stats.practice ? btn('Latihan baru', 'home', 'neutral full-width') : btn('Kembali ke beranda', 'home', 'neutral full-width')}</div><div class="finish-detail"><h2>Catatan soal</h2>${questionListHtml(r.items)}</div></div>`;
  }

  function miniChart(records) {
    if (!records.length) return '';
    const recent = records.slice(0, 7).reverse();
    return `<section class="panel chart-panel"><div class="chart-head"><div><h2>Perkembangan nilai</h2><p>Maksimal tujuh sesi terakhir, skala 0–100.</p></div>${badge('Nilai mandiri', '')}</div><div class="mini-chart" aria-label="Grafik perkembangan nilai">${recent.map(r => {
      const score = calculateScore(r.items).score;
      return `<div class="chart-col" title="${esc(dateOf(r.date))}: ${score}/100" role="img" aria-label="${esc(dateOf(r.date))}, nilai ${score}"><div class="bar-space"><div class="bar" style="--v:${score}"><strong>${score}</strong></div></div><div class="bar-date">${esc(formatShortDate.format(new Date(r.date)))}</div></div>`;
    }).join('')}</div></section>`;
  }

  function renderHistory() {
    const filter = state.historyFilter;
    const records = filter === 'all' ? history : history.filter(r => r.mode === filter);
    const blank = history.length ? 'Belum ada sesi pada kategori ini.' : 'Riwayat nilai masih kosong.';
    return `<section><div class="history-head"><div class="eyebrow">Perjalanan belajar</div><h1>Riwayat nilai</h1><p>Lihat kemajuan dari waktu ke waktu dan ulangi soal yang masih sulit.</p></div>${profileStrip()}${statsHtml(history)}${miniChart(records)}<div class="history-toolbar"><h2>Catatan latihan</h2><div class="filter-control"><label for="history-filter">Jenis</label><select id="history-filter" class="select"><option value="all" ${filter === 'all' ? 'selected' : ''}>Semua</option>${Object.entries(MODES).map(([key, m]) => `<option value="${key}" ${filter === key ? 'selected' : ''}>${esc(m.title)}</option>`).join('')}</select></div></div>${records.length ? `<div class="history-list">${records.map(r => {
      const s = calculateScore(r.items);
      return `<button type="button" class="history-item" data-action="detail" data-id="${esc(r.id)}">${modeIcon(r.mode)}<span class="history-copy"><strong>${esc(MODES[r.mode].label)}</strong><small>${esc(dateOf(r.date))} · ${esc(getLevelLabel(r.mode, r.level, r.table))}</small></span><span class="history-score">${s.score}<small>${s.independent}/${s.total} mandiri</small></span></button>`;
    }).join('')}</div>` : `<section class="panel empty-state"><div class="empty-graphic">▤</div><h2>${blank}</h2><p>${history.length ? 'Pilih kategori lain atau mulai latihan baru.' : 'Selesaikan latihan pertamamu. Nilai dan soal yang perlu dilatih akan tersimpan otomatis.'}</p>${btn('Mulai latihan', 'home', 'primary')}</section>`}${historyTools()}</section>`;
  }
  const historyTools = () => `<section class="panel history-tools"><h3>Cadangkan riwayat</h3><p>Riwayat profil ini tersimpan di perangkat. Cadangan JSON bisa diimpor kembali kapan saja; CSV bisa dibuka di Excel.</p><div class="button-group">${btn('Unduh CSV', 'export-csv', 'secondary small-btn', history.length ? '' : 'disabled')}${btn('Cadangan JSON', 'export-json', 'secondary small-btn', history.length ? '' : 'disabled')}${btn('Impor cadangan', 'import-json', 'neutral small-btn')}</div></section>`;

  function renderDetail() {
    const r = state.record;
    if (!r) return renderHistory();
    const stats = calculateScore(r.items);
    return `<section class="setup-shell"><div class="page-top"><div class="detail-title">${modeIcon(r.mode)}<div><h1>${esc(MODES[r.mode].label)}</h1><p>${esc(dateOf(r.date))} · ${esc(getLevelLabel(r.mode, r.level, r.table))}</p></div></div>${backButton('Riwayat', 'history')}</div><div class="panel detail-panel">${scoreHtml(r)}${stats.practice ? `<div class="finish-actions">${btn('Ulang soal yang sulit', 'review-record', 'primary full-width')}</div>` : ''}<div class="finish-detail"><h2>Rincian jawaban</h2>${questionListHtml(r.items)}</div></div></section>`;
  }

  function renderGuide() {
    return `<div class="history-head"><div class="eyebrow">Untuk orang tua</div><h1>Panduan belajar</h1><p>Latih empat operasi dasar secara bertahap, lalu kembangkan ke perkalian silang.</p></div><div class="guide-grid">
    <article class="panel guide-card"><div class="guide-icon">×</div><h2>Perkalian 1–10</h2><p>Mulai dengan kelompok benda atau penjumlahan berulang. Setelah paham, ulangi fakta perkalian secara santai.</p><ol class="guide-list"><li>Tabel 1, 2, 5, dan 10.</li><li>Tabel 3 dan 4.</li><li>Tabel 6, 7, 8, dan 9.</li><li>Latih tabel tertentu yang masih sulit.</li></ol>${btn('Latih perkalian', 'choose-mode', 'primary small-btn', 'data-mode="multiply"')}</article>
    <article class="panel guide-card"><div class="guide-icon" style="background:var(--teal-soft);color:var(--teal)">+</div><h2>Penjumlahan hingga 170</h2><p>Latih pasangan 10, puluhan dan satuan, lalu teknik tulis dan simpan.</p><ol class="guide-list"><li>Satuan dan hasil hingga 20.</li><li>Dua digit tanpa simpanan.</li><li>Penjumlahan dengan simpanan.</li><li>Hasil 101–170 dan tiga angka.</li></ol><div class="guide-example">47 + 38 = 70 + 15 = 85</div></article>
    <article class="panel guide-card"><div class="guide-icon sub">−</div><h2>Pengurangan hingga 170</h2><p>Gunakan benda atau garis bilangan untuk menghitung sisa. Naik dari pengurangan kecil ke puluhan tanpa pinjam, dengan pinjam, lalu angka hingga 170.</p><ol class="guide-list"><li>Mundur di garis bilangan hingga 20.</li><li>Pisahkan puluhan dan satuan.</li><li>Pinjam atau kurangi secara bertahap bila melintasi puluhan.</li></ol><div class="guide-example">52 − 28 = 52 − 20 − 8 = 24</div>${btn('Latih pengurangan', 'choose-mode', 'sub small-btn', 'data-mode="subtraction"')}</article>
    <article class="panel guide-card"><div class="guide-icon div">÷</div><h2>Pembagian 1–10</h2><p>Pembagian berarti membagi sama rata. Hubungkan dengan perkalian: jika 7 × 8 = 56, maka 56 ÷ 7 = 8.</p><ol class="guide-list"><li>Mulai dengan pembagi 1, 2, 5, dan 10.</li><li>Lanjutkan pembagi 3 dan 4.</li><li>Latih pembagi 6–9, lalu campurkan semuanya.</li></ol><div class="guide-example">42 ÷ 6 = 7, karena 6 × 7 = 42</div>${btn('Latih pembagian', 'choose-mode', 'div small-btn', 'data-mode="division"')}</article>
    <article class="panel guide-card"><div class="guide-icon" style="background:var(--gold-soft);color:#92690e">✦</div><h2>Jembatan ke perkalian silang</h2><p>Jika perkalian dasar dan angka simpanan sudah lancar, pilih level Bekal perkalian silang. Anak belajar menjumlahkan dua hasil perkalian dan simpanan.</p><div class="guide-example">72 + 81 + 8 = 80 + 81 = 161</div>${btn('Latih bekal silang', 'guide-cross', 'secondary small-btn')}</article>
    <article class="panel guide-card"><div class="guide-icon">✓</div><h2>Cara menilai</h2><p>Nilai 0–100 mengukur jawaban yang benar pada percobaan pertama tanpa petunjuk. Jawaban yang memerlukan bantuan tetap dicatat sebagai latihan, bukan kegagalan.</p><ul class="guide-list"><li>Mulai 5–10 soal per sesi, tanpa batas waktu.</li><li>Berhenti jika anak lelah atau kurang nyaman.</li><li>Gunakan riwayat untuk memilih latihan ulang, bukan untuk membandingkan dengan anak lain.</li></ul></article>
    </div><div class="section-head"><div><h2>Kartu bantu</h2><p>Dipakai bersama anak saat menghitung di kertas.</p></div></div><section class="asset-grid"><article class="asset-card"><img src="assets/numbers.png" alt="Kartu angka 1 sampai 10"><h3>Deret angka 1–10</h3><p>Hitung maju dan mundur bersama-sama.</p></article><article class="asset-card"><img src="assets/example.png" alt="Contoh penjumlahan 1 + 2 = 3"><h3>Contoh pertama</h3><p>Mulai dari 1 + 2 = 3 sebelum lanjut ke penjumlahan besar.</p></article></section><section class="privacy-note"><h3>Riwayat dan privasi</h3><p>Gunakan nama panggilan, bukan nama lengkap. Setiap profil memiliki PIN dan riwayatnya sendiri yang tersimpan di perangkat ini. Aplikasi ini bekerja sepenuhnya offline dan tidak mengirim data ke internet.</p></section>`;
  }

  function downloadFile(content, file, type) {
    try {
      const blob = new Blob([content], { type });
      const url = URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url; a.download = file; a.target = '_self';
      document.body.append(a); a.click(); a.remove();
      setTimeout(() => URL.revokeObjectURL(url), 1000);
      toast('File cadangan siap diunduh.');
    } catch { toast('Gagal mengunduh file.'); }
  }
  function exportCsv() {
    if (!history.length) return;
    const quote = v => '"' + String(v).replace(/"/g, '""') + '"';
    const rows = [['Nama pengguna', 'Tanggal', 'Jenis latihan', 'Level', 'Jumlah soal', 'Benar mandiri', 'Benar termasuk bantuan', 'Soal perlu latihan', 'Nilai (0–100)'], ...history.map(r => {
      const s = calculateScore(r.items);
      return [auth.profile.name, dateOf(r.date), MODES[r.mode].label, getLevelLabel(r.mode, r.level, r.table), s.total, s.independent, s.solved, s.practice, s.score];
    })];
    downloadFile('\ufeff' + rows.map(row => row.map(quote).join(',')).join('\r\n'), `teman-angka-riwayat-${new Date().toISOString().slice(0, 10)}.csv`, 'text/csv;charset=utf-8');
  }
  function exportJson() {
    if (!history.length) return;
    downloadFile(JSON.stringify({ app: 'teman-angka', version: 1, history }, null, 2), `teman-angka-cadangan-${new Date().toISOString().slice(0, 10)}.json`, 'application/json');
  }
  async function importBackup(file) {
    try {
      if (!file) return;
      const data = JSON.parse(await file.text());
      if (data?.app !== 'teman-angka' || data?.version !== 1 || !Array.isArray(data.history)) throw new Error('File ini bukan cadangan TemanAngka yang valid.');
      const incoming = data.history.filter(r => r && typeof r.id === 'string' && Array.isArray(r.items) && owns(MODES, r.mode));
      if (!incoming.length) throw new Error('Cadangan tidak berisi sesi yang bisa dibaca.');
      const known = new Set(history.map(r => r.id));
      history = [...incoming.filter(r => !known.has(r.id)), ...history].sort((a, b) => new Date(b.date) - new Date(a.date));
      await invoke('save_history', { token: auth.token, records: history });
      changeView('history');
      toast(`${incoming.length} sesi baru dimuat.`);
    } catch (e) {
      toast(e instanceof SyntaxError ? 'File JSON tidak dapat dibaca.' : e.message || 'Gagal mengimpor cadangan.');
    } finally { backupFile.value = ''; }
  }

  async function loadHistory() {
    try {
      const records = await invoke('get_history', { token: auth.token });
      history = Array.isArray(records) ? records : [];
    } catch { history = []; }
  }

  async function openProfile(name, pin) {
    try {
      const reply = await invoke('login', { name, pin });
      auth.token = reply.token;
      auth.profile = reply.profile;
      writeRaw(AUTH_KEY, { token: reply.token, profile: reply.profile, name });
      await loadHistory();
      state.session = readRaw(draftKey(), null);
      auth.ready = true;
      state.view = 'home';
      render();
      toast(reply.created ? 'Profil baru siap. Selamat belajar!' : `Selamat datang kembali, ${reply.profile.name}!`);
      return true;
    } catch (err) {
      toast(typeof err === 'string' ? err : (err.message || 'Gagal masuk.'));
      return false;
    }
  }

  async function switchProfile() {
    const old = auth.token;
    persistDraft();
    writeRaw(AUTH_KEY, null);
    auth = { token: null, profile: null, ready: true };
    history = []; state = { view: 'gate', setup: null, session: null, record: null, historyFilter: 'all' };
    render();
    if (old) { try { await invoke('logout', { token: old }); } catch { /* diabaikan */ } }
  }

  document.addEventListener('click', async event => {
    const target = event.target.closest('button[data-action]');
    if (!target || target.disabled) return;
    const { action, mode, level, count, digit, id } = target.dataset;
    switch (action) {
      case 'home': if (state.view === 'quiz') persistDraft(); changeView('home'); break;
      case 'history': if (state.view === 'quiz') persistDraft(); state.historyFilter = 'all'; changeView('history'); break;
      case 'guide': if (state.view === 'quiz') persistDraft(); changeView('guide'); break;
      case 'switch-profile': void switchProfile(); break;
      case 'choose-mode': newSetup(mode); break;
      case 'set-level': if (state.setup) { state.setup.level = level; render(); document.querySelector(`[data-level="${level}"]`)?.focus({ preventScroll: true }); } break;
      case 'set-count': if (state.setup && COUNTS.includes(Number(count))) { state.setup.count = Number(count); render(); document.querySelector(`[data-count="${count}"]`)?.focus({ preventScroll: true }); } break;
      case 'start': if (state.setup) confirmReplace(() => void makeSession(state.setup)); break;
      case 'resume': changeView('quiz'); break;
      case 'pause': persistDraft(); changeView('home'); toast('Latihan dijeda. Bisa dilanjutkan nanti.'); break;
      case 'digit': case 'clear': case 'backspace': changeEntry(action, digit); break;
      case 'check': void checkAnswer(); break;
      case 'hint': void showHint(); break;
      case 'reveal': void revealAnswer(); break;
      case 'next': nextQuestion(); break;
      case 'detail': { const record = history.find(r => r.id === id); if (record) { state.record = record; changeView('detail'); } break; }
      case 'review-record': if (state.record) reviewSpecific(state.record); break;
      case 'again': if (state.record) { newSetup(state.record.mode); state.setup.level = state.record.level; state.setup.table = state.record.table; state.setup.count = COUNTS.includes(state.record.items.length) ? state.record.items.length : 10; render(); } break;
      case 'guide-cross': newSetup('addition'); state.setup.level = 'a-cross'; render(); break;
      case 'export-csv': exportCsv(); break;
      case 'export-json': exportJson(); break;
      case 'import-json': backupFile.click(); break;
    }
  });

  document.addEventListener('submit', async e => {
    if (e.target?.id !== 'profile-form') return;
    e.preventDefault();
    const name = document.getElementById('profile-name')?.value || '';
    const pin = document.getElementById('profile-pin')?.value || '';
    const submit = e.target.querySelector('button[type="submit"]');
    if (submit) { submit.disabled = true; submit.textContent = 'Memeriksa…'; }
    const ok = await openProfile(name, pin);
    if (!ok && submit) { submit.disabled = false; submit.textContent = 'Mulai / Masuk belajar'; }
  });

  document.addEventListener('change', e => {
    if (e.target.id === 'table-select' && state.setup) state.setup.table = Number(e.target.value);
    else if (e.target.id === 'history-filter') { state.historyFilter = e.target.value; render(); document.getElementById('history-filter')?.focus({ preventScroll: true }); }
  });
  backupFile.addEventListener('change', () => importBackup(backupFile.files[0]));

  window.addEventListener('keydown', e => {
    if (!auth.profile || state.view !== 'quiz' || e.ctrlKey || e.metaKey || e.altKey || document.querySelector('.dialog-backdrop')) return;
    const s = state.session;
    if (!s) return;
    if (/^\d$/.test(e.key) && s.phase === 'answering') { e.preventDefault(); changeEntry('digit', e.key); }
    else if (e.key === 'Backspace' && s.phase === 'answering') { e.preventDefault(); changeEntry('backspace'); }
    else if (e.key === 'Delete' && s.phase === 'answering') { e.preventDefault(); changeEntry('clear'); }
    else if (e.key === 'Enter' && !(e.target instanceof HTMLButtonElement) && !(e.target instanceof HTMLSelectElement)) {
      e.preventDefault();
      if (s.phase === 'answering') void checkAnswer(); else nextQuestion();
    }
  });

  (async function boot() {
    try { MODES = (await invoke('modes')).modes.reduce((acc, m) => { acc[m.key] = m; return acc; }, {}); }
    catch (err) { toast('Gagal memuat data latihan.'); }
    const saved = readRaw(AUTH_KEY, null);
    if (saved && saved.token) {
      try {
        const reply = await invoke('restore', { token: saved.token });
        auth.token = reply.token; auth.profile = reply.profile;
        await loadHistory();
        state.session = readRaw(draftKey(), null);
        state.view = 'home';
      } catch { writeRaw(AUTH_KEY, null); }
    }
    auth.ready = true;
    render();
  })();
})();
