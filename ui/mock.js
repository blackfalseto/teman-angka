/* Dev-only mock backend so the UI can be previewed in a plain browser (no Tauri runtime). */
(() => {
  const LV = {
    multiply: [['m-start','Kenalan dulu','Tabel 1, 2, 5, dan 10','2 × 7','Mulai di sini'],['m-middle','Tambah percaya diri','Tabel 3 dan 4','4 × 6',''],['m-hard','Jago perkalian','Tabel 6, 7, 8, dan 9','7 × 8',''],['m-all','Semua tabel','Perkalian 1–10 acak','9 × 6',''],['m-custom','Satu tabel khusus','Pilih tabel yang ingin dilatih','6 × ?','']],
    addition: [['a-start','Satuan','Hasil 1–20','7 + 8','Mulai di sini'],['a-plain','Puluhan tanpa simpanan','Dua digit, hasil hingga 99','32 + 46',''],['a-carry','Tulis dan simpan','Melewati puluhan, hasil hingga 100','47 + 38',''],['a-high','Sampai 170','Dua angka, hasil 101–170','72 + 81',''],['a-cross','Bekal perkalian silang','Dua hasil perkalian + simpanan, hasil ≤ 170','72 + 81 + 8','Bonus'],['a-all','Semua penjumlahan','Campuran hasil 1–170','38 + 67','']],
    subtraction: [['s-start','Kenalan pengurangan','Angka 0–20, hasil tidak negatif','14 − 6','Mulai di sini'],['s-plain','Puluhan tanpa pinjam','Dua digit tanpa meminjam','76 − 34',''],['s-borrow','Puluhan dengan pinjam','Belajar melewati batas puluhan','52 − 28',''],['s-high','Sampai 170','Angka awal 100–170','125 − 48',''],['s-all','Semua pengurangan','Campuran soal hingga 170','163 − 79','']],
    division: [['d-start','Kenalan pembagian','Pembagi 1, 2, 5, dan 10','20 ÷ 5','Mulai di sini'],['d-middle','Tambah percaya diri','Pembagi 3 dan 4','24 ÷ 4',''],['d-hard','Jago pembagian','Pembagi 6, 7, 8, dan 9','56 ÷ 7',''],['d-all','Semua pembagi','Pembagi 1–10, hasil 1–10','90 ÷ 9',''],['d-custom','Satu pembagi khusus','Pilih angka pembagi yang ingin dilatih','42 ÷ 6','']],
    mixed: [['mix-start','Campuran dasar','Empat operasi dengan soal dasar','5 × 6 · 7 + 8','Mulai di sini'],['mix-all','Campuran lengkap','Empat operasi, semua tingkat utama','8 × 7 · 78 + 69','']],
    review: []
  };
  const meta = { multiply: ['Perkalian','Perkalian 1–10','×',''], addition: ['Penjumlahan','Penjumlahan 1–170','+','add'], subtraction: ['Pengurangan','Pengurangan 0–170','−','sub'], division: ['Pembagian','Pembagian 1–10','÷','div'], mixed: ['Campuran','Latihan campuran','✦','mix'], review: ['Latihan ulang','Latihan ulang','↻','review'] };
  const rnd = n => Math.floor(Math.random() * n);
  function make(type, nums) {
    const answer = type === 'mul' ? nums[0] * nums[1] : type === 'sub' ? nums[0] - nums[1] : type === 'div' ? nums[0] / nums[1] : nums.reduce((a, b) => a + b, 0);
    return { type, nums, answer };
  }
  function one(mode, level, table) {
    if (mode === 'multiply' || (mode === 'mixed' && Math.random() < 0.25)) {
      const t = level === 'm-custom' ? table : (level === 'm-start' ? [1, 2, 5, 10][rnd(4)] : 1 + rnd(10));
      return make('mul', [t, 1 + rnd(10)]);
    }
    if (mode === 'division' || (mode === 'mixed' && Math.random() < 0.25)) {
      const d = level === 'd-custom' ? table : 1 + rnd(10);
      return make('div', [d * (1 + rnd(10)), d]);
    }
    if (mode === 'subtraction' || (mode === 'mixed' && Math.random() < 0.25)) {
      const a = level === 's-start' ? 1 + rnd(20) : level === 's-high' ? 100 + rnd(70) : 20 + rnd(80);
      return make('sub', [a, 1 + rnd(a)]);
    }
    if (level === 'a-cross') return make('add', [rnd(82), rnd(82), rnd(9)]);
    const a = level === 'a-start' ? rnd(11) : 10 + rnd(90);
    const b = level === 'a-start' ? rnd(11) : 10 + rnd(90);
    return make('add', [Math.max(1, a), Math.max(1, b)]);
  }
  let store = JSON.parse(localStorage.getItem('mock.store') || 'null') || { profiles: [], sessions: {} };
  const persist = () => localStorage.setItem('mock.store', JSON.stringify(store));
  window.__MOCK__ = async (cmd, args = {}) => {
    if (cmd === 'modes') return { modes: Object.keys(meta).map(k => ({ key: k, title: meta[k][0], label: meta[k][1], icon: meta[k][2], tone: meta[k][3], levels: LV[k].map(l => ({ id: l[0], title: l[1], detail: l[2], example: l[3], tag: l[4] })) })) };
    if (cmd === 'login') {
      const name = args.name.trim();
      let p = store.profiles.find(x => x.name.toLowerCase() === name.toLowerCase());
      let created = false;
      if (!p) { p = { id: 'p-' + Math.random().toString(16).slice(2), name, pin: args.pin }; store.profiles.push(p); created = true; }
      else if (p.pin !== args.pin) throw new Error('PIN tidak cocok untuk nama ini.');
      const token = 't' + Math.random().toString(16).slice(2);
      store.sessions[token] = p.id; persist();
      return { token, created, profile: { id: p.id, name: p.name } };
    }
    if (cmd === 'restore') {
      const id = store.sessions[args.token];
      const p = store.profiles.find(x => x.id === id);
      if (!p) throw new Error('Sesi tidak ditemukan.');
      return { token: args.token, created: false, profile: { id: p.id, name: p.name } };
    }
    if (cmd === 'logout') { delete store.sessions[args.token]; persist(); return true; }
    if (cmd === 'get_history') { const id = store.sessions[args.token]; return JSON.parse(localStorage.getItem('mock.history.' + id) || '[]'); }
    if (cmd === 'save_history') { const id = store.sessions[args.token]; localStorage.setItem('mock.history.' + id, JSON.stringify(args.records)); return true; }
    if (cmd === 'generate') {
      const n = Math.max(1, Math.min(20, args.count || 10));
      const out = [];
      if (args.mode === 'review') return (args.review || []).slice(0, n);
      for (let i = 0; i < n; i++) out.push(one(args.mode, args.level, args.table || 6));
      return out;
    }
    if (cmd === 'get_hint') return `Soal ${args.question.nums.join(' ')}: pecah menjadi puluhan dan satuan, lalu hitung bertahap.`;
    if (cmd === 'get_solution') return [`${args.question.nums.join(' + ')}`, `= ${args.question.answer}`];
    throw new Error('Perintah tidak dikenal: ' + cmd);
  };
})();
