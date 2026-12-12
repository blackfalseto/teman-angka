//! Teman Angka — mesin latihan berhitung (Rust core).
//! Semua logika: pembangkit soal, petunjuk, langkah penyelesaian, profil PIN, dan riwayat.

use rand::seq::SliceRandom;
use rand::RngCore;
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use std::collections::HashMap;
use std::fs;
use std::path::PathBuf;
use std::sync::{Arc, Mutex};

uniffi::setup_scaffolding!();

/* ------------------------------------------------------------------ tipe ---- */

#[derive(uniffi::Record, Clone, Debug, Serialize, Deserialize)]
pub struct Question {
    pub kind: String,
    pub nums: Vec<i32>,
    pub answer: i32,
}

#[derive(uniffi::Record, Clone, Debug)]
pub struct LevelInfo {
    pub id: String,
    pub title: String,
    pub detail: String,
    pub example: String,
    pub tag: String,
}

#[derive(uniffi::Record, Clone, Debug)]
pub struct ModeInfo {
    pub key: String,
    pub title: String,
    pub label: String,
    pub icon: String,
    pub tone: String,
    pub levels: Vec<LevelInfo>,
}

#[derive(uniffi::Record, Clone, Debug)]
pub struct Profile {
    pub id: String,
    pub name: String,
    pub token: String,
    pub created: bool,
}

#[derive(uniffi::Record, Clone, Debug, Serialize, Deserialize)]
pub struct HistoryItem {
    pub question: Question,
    pub solved: bool,
    pub revealed: bool,
    pub attempts: i32,
    pub used_hint: bool,
    pub independent: bool,
    pub first_answer: Option<i32>,
}

#[derive(uniffi::Record, Clone, Debug, Serialize, Deserialize)]
pub struct HistoryRecord {
    pub id: String,
    pub date: String,
    pub mode: String,
    pub level: String,
    pub table: i32,
    pub items: Vec<HistoryItem>,
}

#[derive(uniffi::Record, Clone, Debug, Serialize, Deserialize)]
pub struct ScoreSummary {
    pub total: i32,
    pub independent: i32,
    pub solved: i32,
    pub practice: i32,
    pub score: i32,
}

#[derive(Debug, thiserror::Error, uniffi::Error)]
pub enum AppError {
    #[error("{message}")]
    Message { message: String },
}

impl From<String> for AppError {
    fn from(message: String) -> Self {
        AppError::Message { message }
    }
}

impl From<std::io::Error> for AppError {
    fn from(err: std::io::Error) -> Self {
        AppError::Message {
            message: format!("Penyimpanan gagal: {err}"),
        }
    }
}

/* ------------------------------------------------------------- generator ---- */

fn make(kind: &str, nums: Vec<i32>) -> Question {
    let answer = match kind {
        "mul" => nums[0] * nums[1],
        "sub" => nums[0] - nums[1],
        "div" => nums[0] / nums[1],
        _ => nums.iter().sum(),
    };
    Question { kind: kind.to_string(), nums, answer }
}

fn operator(kind: &str) -> &'static str {
    match kind {
        "add" => "+",
        "sub" => "\u{2212}",
        "mul" => "\u{00d7}",
        "div" => "\u{00f7}",
        _ => "+",
    }
}

fn equation(q: &Question) -> String {
    let nums: Vec<String> = q.nums.iter().map(|n| n.to_string()).collect();
    nums.join(&format!(" {} ", operator(&q.kind)))
}

fn question_key(q: &Question) -> String {
    let mut nums = q.nums.clone();
    if q.kind == "mul" || q.kind == "add" {
        nums.sort();
    }
    let joined: Vec<String> = nums.iter().map(|n| n.to_string()).collect();
    format!("{}:{}", q.kind, joined.join(","))
}

fn shuffled<T: Clone>(values: &[T]) -> Vec<T> {
    let mut arr = values.to_vec();
    arr.shuffle(&mut rand::thread_rng());
    arr
}

fn choose_unique(pool: &[Question], count: usize) -> Vec<Question> {
    if pool.is_empty() {
        return Vec::new();
    }
    let mut out: Vec<Question> = Vec::new();
    while out.len() < count {
        let mut items = shuffled(pool);
        if let Some(last) = out.last() {
            if items.len() > 1 && equation(&items[0]) == equation(last) {
                items.swap(0, 1);
            }
        }
        let need = count - out.len();
        out.extend(items.into_iter().take(need));
    }
    out
}

fn range(a: i32, b: i32) -> Vec<i32> {
    (a..=b).collect()
}

fn multiplication_pool(level: &str, table: i32) -> Vec<Question> {
    let factors: Vec<i32> = match level {
        "m-start" => vec![1, 2, 5, 10],
        "m-middle" => vec![3, 4],
        "m-hard" => vec![6, 7, 8, 9],
        "m-custom" => vec![table.clamp(1, 10)],
        _ => range(1, 10),
    };
    factors
        .into_iter()
        .flat_map(|a| range(1, 10).into_iter().map(move |b| make("mul", vec![a, b])))
        .collect()
}

fn division_pool(level: &str, table: i32) -> Vec<Question> {
    let divisors: Vec<i32> = match level {
        "d-start" => vec![1, 2, 5, 10],
        "d-middle" => vec![3, 4],
        "d-hard" => vec![6, 7, 8, 9],
        "d-custom" => vec![table.clamp(1, 10)],
        _ => range(1, 10),
    };
    divisors
        .into_iter()
        .flat_map(|d| range(1, 10).into_iter().map(move |q| make("div", vec![d * q, d])))
        .collect()
}

fn addition_pool(level: &str) -> Vec<Question> {
    let mut pool = Vec::new();
    if level == "a-cross" {
        let products: Vec<i32> = {
            let mut v: Vec<i32> = (0..=9).flat_map(|a| (0..=9).map(move |b| a * b)).collect();
            v.sort_unstable();
            v.dedup();
            v
        };
        for a in &products {
            for b in &products {
                for c in 0..=8 {
                    let total = a + b + c;
                    if total >= 1 && total <= 170 && (*a >= 10 || *b >= 10) {
                        pool.push(make("add", vec![*a, *b, c]));
                    }
                }
            }
        }
    } else if level == "a-start" {
        for a in 0..=10 {
            for b in 0..=10 {
                let total = a + b;
                if total >= 1 && total <= 20 {
                    pool.push(make("add", vec![a, b]));
                }
            }
        }
    } else {
        for a in 10..=99 {
            let start = if level == "a-carry" { 1 } else { 10 };
            for b in start..=99 {
                let total = a + b;
                let carries = a % 10 + b % 10 >= 10;
                let ok = match level {
                    "a-plain" => total <= 99 && !carries,
                    "a-carry" => total <= 100 && carries,
                    "a-high" => (101..=170).contains(&total),
                    _ => total <= 170,
                };
                if ok {
                    pool.push(make("add", vec![a, b]));
                }
            }
        }
    }
    pool
}

fn subtraction_pool(level: &str) -> Vec<Question> {
    let mut pool = Vec::new();
    if level == "s-start" {
        for a in 0..=20 {
            for b in 0..=a {
                pool.push(make("sub", vec![a, b]));
            }
        }
    } else if level == "s-high" {
        for a in 100..=170 {
            for b in 1..=a {
                pool.push(make("sub", vec![a, b]));
            }
        }
    } else {
        for a in 10..=99 {
            let start = if level == "s-plain" { 10 } else { 1 };
            for b in start..=a {
                let borrow = a % 10 < b % 10;
                if (level == "s-plain" && !borrow) || (level == "s-borrow" && borrow) {
                    pool.push(make("sub", vec![a, b]));
                }
            }
        }
    }
    pool
}

fn mixed_subtraction(count: usize) -> Vec<Question> {
    let levels = shuffled(&["s-start", "s-plain", "s-borrow", "s-high"]);
    let mut out: Vec<Question> = Vec::new();
    for i in 0..count {
        let pool = subtraction_pool(levels[i % levels.len()]);
        let used: Vec<String> = out.iter().map(question_key).collect();
        let options: Vec<Question> = pool.into_iter().filter(|q| !used.contains(&question_key(q))).collect();
        if options.is_empty() {
            continue;
        }
        let idx = (rand::random::<u32>() as usize) % options.len();
        out.push(options[idx].clone());
    }
    shuffled(&out)
}

fn mixed_addition(count: usize) -> Vec<Question> {
    let levels = shuffled(&["a-start", "a-plain", "a-carry", "a-high"]);
    let mut out: Vec<Question> = Vec::new();
    for i in 0..count {
        let pool = addition_pool(levels[i % levels.len()]);
        let options: Vec<Question> = pool.into_iter().filter(|q| !out.iter().any(|o| equation(o) == equation(q))).collect();
        if options.is_empty() {
            continue;
        }
        let idx = (rand::random::<u32>() as usize) % options.len();
        out.push(options[idx].clone());
    }
    shuffled(&out)
}

fn generate_questions(mode: &str, level: &str, count: i32, table: i32, review: Vec<Question>) -> Vec<Question> {
    let n = count.clamp(1, 20) as usize;
    match mode {
        "review" => {
            let mut seen: Vec<String> = Vec::new();
            let mut unique: Vec<Question> = Vec::new();
            for q in review {
                let key = question_key(&q);
                if !seen.contains(&key) {
                    seen.push(key);
                    unique.push(q);
                }
            }
            shuffled(&unique).into_iter().take(n).collect()
        }
        "multiply" => choose_unique(&multiplication_pool(level, table), n),
        "addition" => {
            if level == "a-all" { mixed_addition(n) } else { choose_unique(&addition_pool(level), n) }
        }
        "subtraction" => {
            let valid = ["s-start", "s-plain", "s-borrow", "s-high", "s-all"].contains(&level);
            let lev = if valid { level } else { "s-start" };
            if lev == "s-all" { mixed_subtraction(n) } else { choose_unique(&subtraction_pool(lev), n) }
        }
        "division" => choose_unique(&division_pool(level, table), n),
        "mixed" => {
            let easy = level == "mix-start";
            let mut out: Vec<Question> = Vec::new();
            let order = shuffled(&["multiply", "addition", "subtraction", "division"]);
            for (i, kind) in order.iter().enumerate() {
                let amount = n / 4 + if i < n % 4 { 1 } else { 0 };
                if amount == 0 {
                    continue;
                }
                match *kind {
                    "multiply" => out.extend(choose_unique(&multiplication_pool(if easy { "m-start" } else { "m-all" }, table), amount)),
                    "addition" => out.extend(if easy { choose_unique(&addition_pool("a-start"), amount) } else { mixed_addition(amount) }),
                    "subtraction" => out.extend(if easy { choose_unique(&subtraction_pool("s-start"), amount) } else { mixed_subtraction(amount) }),
                    _ => out.extend(choose_unique(&division_pool(if easy { "d-start" } else { "d-all" }, table), amount)),
                }
            }
            shuffled(&out)
        }
        _ => Vec::new(),
    }
}

fn subtraction_chunks(a: i32, b: i32) -> Vec<i32> {
    if b == 0 {
        return vec![0];
    }
    if b < 10 && a >= 10 && a % 10 > 0 && b > a % 10 {
        return vec![a % 10, b - a % 10];
    }
    vec![(b / 100) * 100, ((b % 100) / 10) * 10, b % 10]
        .into_iter()
        .filter(|x| *x > 0)
        .collect()
}

fn hint(q: &Question) -> String {
    match q.kind.as_str() {
        "sub" => {
            let (a, b) = (q.nums[0], q.nums[1]);
            if b == 0 {
                "Mengurangi dengan 0 tidak mengubah nilainya.".to_string()
            } else if a == b {
                "Angka dikurangi angka yang sama tidak bersisa.".to_string()
            } else if b < 10 && a >= 10 && a % 10 > 0 && b > a % 10 {
                format!("Mundur {} langkah sampai {}, lalu mundur {} lagi.", a % 10, a - a % 10, b - a % 10)
            } else if a <= 20 {
                format!("Mulai dari {}. Mundur {} langkah, lalu hitung sisanya.", a, b)
            } else {
                let chunks: Vec<String> = subtraction_chunks(a, b).iter().map(|c| c.to_string()).collect();
                format!("Pecah {} menjadi {}. Kurangi {} bertahap.", b, chunks.join(" + "), a)
            }
        }
        "div" => {
            let (a, b) = (q.nums[0], q.nums[1]);
            if b == 1 {
                "Membagi 1 berarti semua tetap satu kelompok.".to_string()
            } else {
                format!("Bayangkan {} benda dibagi rata ke {} kelompok. Cari angka yang dikali {} hasilnya {}.", a, b, b, a)
            }
        }
        "mul" => {
            let (a, b) = (q.nums[0], q.nums[1]);
            if a == 1 || b == 1 {
                "Dikali 1 nilainya tetap sama.".to_string()
            } else if a == 10 || b == 10 {
                "Kalikan angka lainnya dengan 10: satuannya jadi puluhan.".to_string()
            } else if a == 2 || b == 2 {
                let v = if a == 2 { b } else { a };
                format!("Perkalian 2 sama dengan {} + {}.", v, v)
            } else if a <= 5 {
                format!("Bayangkan {} kelompok berisi {}. Jumlahkan semuanya.", a, b)
            } else {
                format!("Pecah {} jadi 5 + {}. Hitung 5 \u{00d7} {}, lalu {} \u{00d7} {}, jumlahkan.", a, a - 5, b, a - 5, b)
            }
        }
        _ => {
            if q.nums.len() == 3 {
                let (a, b, c) = (q.nums[0], q.nums[1], q.nums[2]);
                if a % 10 + c == 10 {
                    format!("Kelompokkan {} + {} dulu agar jadi puluhan penuh.", a, c)
                } else if b % 10 + c == 10 {
                    format!("Kelompokkan {} + {} dulu agar jadi puluhan penuh.", b, c)
                } else {
                    format!("Jumlahkan puluhan {} + {}, satuan {} + {}, lalu tambah {}.", a, b, a % 10, b % 10, c)
                }
            } else {
                let (a, b) = (q.nums[0], q.nums[1]);
                if a < 11 && b < 11 {
                    format!("Mulai dari {} lalu tambah {}. Gunakan pasangan 10.", a.max(b), a.min(b))
                } else {
                    format!("Jumlahkan puluhan ({} + {}), lalu satuan ({} + {}).", (a / 10) * 10, (b / 10) * 10, a % 10, b % 10)
                }
            }
        }
    }
}

fn solution(q: &Question) -> Vec<String> {
    match q.kind.as_str() {
        "sub" => {
            let (a, b) = (q.nums[0], q.nums[1]);
            let mut current = a;
            let mut steps: Vec<String> = subtraction_chunks(a, b)
                .iter()
                .map(|part| {
                    let result = current - part;
                    let step = format!("{} \u{2212} {} = {}", current, part, result);
                    current = result;
                    step
                })
                .collect();
            if steps.len() > 1 {
                steps.push(format!("Jadi, {} \u{2212} {} = {}", a, b, q.answer));
            }
            steps
        }
        "div" => {
            let (a, b) = (q.nums[0], q.nums[1]);
            vec![
                format!("{} \u{00d7} {} = {}", b, q.answer, a),
                format!("{} \u{00f7} {} = {}", a, b, q.answer),
            ]
        }
        "mul" => {
            let (a, b) = (q.nums[0], q.nums[1]);
            if a <= 5 {
                let repeated: Vec<String> = (0..a).map(|_| b.to_string()).collect();
                vec![
                    format!("{} = {}", repeated.join(" + "), q.answer),
                    format!("{} \u{00d7} {} = {}", a, b, q.answer),
                ]
            } else {
                vec![
                    format!("5 \u{00d7} {} = {}; {} \u{00d7} {} = {}", b, 5 * b, a - 5, b, (a - 5) * b),
                    format!("{} + {} = {}", 5 * b, (a - 5) * b, q.answer),
                ]
            }
        }
        _ => {
            if q.nums.len() == 3 {
                let (a, b, c) = (q.nums[0], q.nums[1], q.nums[2]);
                vec![format!("{} + {} = {}", a, b, a + b), format!("{} + {} = {}", a + b, c, q.answer)]
            } else {
                let (a, b) = (q.nums[0], q.nums[1]);
                let tens = (a / 10) * 10 + (b / 10) * 10;
                let units = a % 10 + b % 10;
                vec![
                    format!("Puluhan: {} + {} = {}", (a / 10) * 10, (b / 10) * 10, tens),
                    format!("Satuan: {} + {} = {}", a % 10, b % 10, units),
                    format!("{} + {} = {}", tens, units, q.answer),
                ]
            }
        }
    }
}

fn summarize(items: &[HistoryItem]) -> ScoreSummary {
    let total = items.len() as i32;
    let independent = items.iter().filter(|i| i.independent).count() as i32;
    let solved = items.iter().filter(|i| i.solved).count() as i32;
    ScoreSummary {
        total,
        independent,
        solved,
        practice: total - independent,
        score: if total > 0 { (independent * 100 + total / 2) / total } else { 0 },
    }
}

/* ---------------------------------------------------------------- mode info ---- */

fn level(id: &str, title: &str, detail: &str, example: &str, tag: &str) -> LevelInfo {
    LevelInfo { id: id.into(), title: title.into(), detail: detail.into(), example: example.into(), tag: tag.into() }
}

fn modes_data() -> Vec<ModeInfo> {
    vec![
        ModeInfo {
            key: "multiply".into(), title: "Perkalian".into(), label: "Perkalian 1\u{2013}10".into(),
            icon: "\u{00d7}".into(), tone: "orange".into(),
            levels: vec![
                level("m-start", "Kenalan dulu", "Tabel 1, 2, 5, dan 10", "2 \u{00d7} 7", "Mulai di sini"),
                level("m-middle", "Tambah percaya diri", "Tabel 3 dan 4", "4 \u{00d7} 6", ""),
                level("m-hard", "Jago perkalian", "Tabel 6, 7, 8, dan 9", "7 \u{00d7} 8", ""),
                level("m-all", "Semua tabel", "Perkalian 1\u{2013}10 acak", "9 \u{00d7} 6", ""),
                level("m-custom", "Satu tabel khusus", "Pilih tabel yang ingin dilatih", "6 \u{00d7} ?", ""),
            ],
        },
        ModeInfo {
            key: "addition".into(), title: "Penjumlahan".into(), label: "Penjumlahan 1\u{2013}170".into(),
            icon: "+".into(), tone: "green".into(),
            levels: vec![
                level("a-start", "Satuan", "Hasil 1\u{2013}20", "7 + 8", "Mulai di sini"),
                level("a-plain", "Puluhan tanpa simpanan", "Dua digit, hasil sampai 99", "32 + 46", ""),
                level("a-carry", "Tulis dan simpan", "Melewati puluhan, hasil sampai 100", "47 + 38", ""),
                level("a-high", "Sampai 170", "Dua angka, hasil 101\u{2013}170", "72 + 81", ""),
                level("a-cross", "Bekal perkalian silang", "Dua hasil perkalian + simpanan", "72 + 81 + 8", "Bonus"),
                level("a-all", "Semua penjumlahan", "Campuran hasil 1\u{2013}170", "38 + 67", ""),
            ],
        },
        ModeInfo {
            key: "subtraction".into(), title: "Pengurangan".into(), label: "Pengurangan 0\u{2013}170".into(),
            icon: "\u{2212}".into(), tone: "red".into(),
            levels: vec![
                level("s-start", "Kenalan pengurangan", "Angka 0\u{2013}20, hasil tidak negatif", "14 \u{2212} 6", "Mulai di sini"),
                level("s-plain", "Puluhan tanpa pinjam", "Dua digit tanpa meminjam", "76 \u{2212} 34", ""),
                level("s-borrow", "Puluhan dengan pinjam", "Melewati batas puluhan", "52 \u{2212} 28", ""),
                level("s-high", "Sampai 170", "Angka awal 100\u{2013}170", "125 \u{2212} 48", ""),
                level("s-all", "Semua pengurangan", "Campuran soal sampai 170", "163 \u{2212} 79", ""),
            ],
        },
        ModeInfo {
            key: "division".into(), title: "Pembagian".into(), label: "Pembagian 1\u{2013}10".into(),
            icon: "\u{00f7}".into(), tone: "purple".into(),
            levels: vec![
                level("d-start", "Kenalan pembagian", "Pembagi 1, 2, 5, dan 10", "20 \u{00f7} 5", "Mulai di sini"),
                level("d-middle", "Tambah percaya diri", "Pembagi 3 dan 4", "24 \u{00f7} 4", ""),
                level("d-hard", "Jago pembagian", "Pembagi 6, 7, 8, dan 9", "56 \u{00f7} 7", ""),
                level("d-all", "Semua pembagi", "Pembagi 1\u{2013}10, hasil 1\u{2013}10", "90 \u{00f7} 9", ""),
                level("d-custom", "Satu pembagi khusus", "Pilih pembagi yang ingin dilatih", "42 \u{00f7} 6", ""),
            ],
        },
        ModeInfo {
            key: "mixed".into(), title: "Campuran".into(), label: "Latihan campuran".into(),
            icon: "\u{2726}".into(), tone: "blue".into(),
            levels: vec![
                level("mix-start", "Campuran dasar", "Empat operasi dengan soal dasar", "5 \u{00d7} 6 \u{00b7} 14 \u{2212} 6", "Mulai di sini"),
                level("mix-all", "Campuran lengkap", "Empat operasi semua tingkat", "78 + 69 \u{00b7} 63 \u{00f7} 9", ""),
            ],
        },
        ModeInfo { key: "review".into(), title: "Latihan ulang".into(), label: "Latihan ulang".into(), icon: "\u{21bb}".into(), tone: "yellow".into(), levels: vec![] },
    ]
}

/* --------------------------------------------------------------- penyimpanan ---- */

#[derive(Serialize, Deserialize, Clone)]
struct ProfileRow {
    id: String,
    name: String,
    salt: String,
    hash: String,
}

#[derive(Serialize, Deserialize, Default)]
struct Store {
    profiles: Vec<ProfileRow>,
    sessions: HashMap<String, String>,
}

#[derive(uniffi::Object)]
pub struct Engine {
    dir: PathBuf,
    lock: Mutex<()>,
}

fn hash_pin(salt: &str, pin: &str) -> String {
    let mut hasher = Sha256::new();
    hasher.update(salt.as_bytes());
    hasher.update(pin.as_bytes());
    hex::encode(hasher.finalize())
}

fn random_hex(bytes: usize) -> String {
    let mut buf = vec![0u8; bytes];
    rand::thread_rng().fill_bytes(&mut buf);
    hex::encode(buf)
}

impl Engine {
    fn store_path(&self) -> PathBuf {
        self.dir.join("profiles.json")
    }

    fn history_path(&self, id: &str) -> PathBuf {
        self.dir.join(format!("history-{id}.json"))
    }

    fn load_store(&self) -> Store {
        fs::read_to_string(self.store_path())
            .ok()
            .and_then(|text| serde_json::from_str::<Store>(&text).ok())
            .unwrap_or_default()
    }

    fn save_store(&self, store: &Store) -> Result<(), AppError> {
        fs::create_dir_all(&self.dir)?;
        let text = serde_json::to_string_pretty(store).map_err(|e| e.to_string())?;
        fs::write(self.store_path(), text)?;
        Ok(())
    }

    fn profile_for_token(&self, store: &Store, token: &str) -> Result<ProfileRow, AppError> {
        let id = store
            .sessions
            .get(token)
            .ok_or_else(|| AppError::from("Sesi tidak ditemukan. Masuk kembali.".to_string()))?;
        store
            .profiles
            .iter()
            .find(|p| &p.id == id)
            .cloned()
            .ok_or_else(|| AppError::from("Profil tidak ditemukan.".to_string()))
    }
}

#[uniffi::export]
impl Engine {
    #[uniffi::constructor]
    pub fn new(data_dir: String) -> Arc<Self> {
        let dir = PathBuf::from(data_dir);
        let _ = fs::create_dir_all(&dir);
        Arc::new(Engine { dir, lock: Mutex::new(()) })
    }

    pub fn modes(&self) -> Vec<ModeInfo> {
        modes_data()
    }

    pub fn generate(&self, mode: String, level: String, count: u32, table: i32, review: Vec<Question>) -> Result<Vec<Question>, AppError> {
        let questions = generate_questions(&mode, &level, count as i32, table, review);
        if questions.is_empty() {
            return Err(AppError::from("Belum ada soal yang dapat dilatih.".to_string()));
        }
        Ok(questions)
    }

    pub fn hint(&self, question: Question) -> String {
        hint(&question)
    }

    pub fn solution(&self, question: Question) -> Vec<String> {
        solution(&question)
    }

    pub fn score(&self, items: Vec<HistoryItem>) -> ScoreSummary {
        summarize(&items)
    }

    pub fn stats(&self, records: Vec<HistoryRecord>) -> ScoreSummary {
        let all: Vec<HistoryItem> = records.iter().flat_map(|r| r.items.clone()).collect();
        summarize(&all)
    }

    pub fn review_questions(&self, records: Vec<HistoryRecord>) -> Vec<Question> {
        let mut sorted = records;
        sorted.sort_by(|a, b| a.date.cmp(&b.date));
        let mut pending: Vec<(String, Question)> = Vec::new();
        for record in sorted {
            for item in record.items {
                let key = question_key(&item.question);
                if item.independent {
                    pending.retain(|(k, _)| k != &key);
                } else if let Some(entry) = pending.iter_mut().find(|(k, _)| k == &key) {
                    entry.1 = item.question;
                } else {
                    pending.push((key, item.question));
                }
            }
        }
        pending.into_iter().map(|(_, q)| q).collect()
    }

    pub fn login(&self, name: String, pin: String) -> Result<Profile, AppError> {
        let name = name.trim().to_string();
        let letters = name.chars().count();
        if letters < 2 || letters > 40 {
            return Err(AppError::from("Nama panggilan harus 2\u{2013}40 huruf.".to_string()));
        }
        if pin.len() != 6 || !pin.chars().all(|c| c.is_ascii_digit()) {
            return Err(AppError::from("PIN harus 6 angka.".to_string()));
        }
        let _guard = self.lock.lock().unwrap();
        let mut store = self.load_store();
        let lower = name.to_lowercase();
        let mut created = false;
        let profile = match store.profiles.iter().find(|p| p.name.to_lowercase() == lower).cloned() {
            Some(existing) => {
                if hash_pin(&existing.salt, &pin) != existing.hash {
                    return Err(AppError::from("PIN tidak cocok untuk nama ini.".to_string()));
                }
                existing
            }
            None => {
                let salt = random_hex(16);
                let row = ProfileRow { id: format!("p-{}", random_hex(16)), name: name.clone(), salt: salt.clone(), hash: hash_pin(&salt, &pin) };
                created = true;
                store.profiles.push(row.clone());
                row
            }
        };
        let token = random_hex(32);
        store.sessions.insert(token.clone(), profile.id.clone());
        self.save_store(&store)?;
        Ok(Profile { id: profile.id, name: profile.name, token, created })
    }

    pub fn restore(&self, token: String) -> Result<Profile, AppError> {
        let store = self.load_store();
        let profile = self.profile_for_token(&store, &token)?;
        Ok(Profile { id: profile.id, name: profile.name, token, created: false })
    }

    pub fn logout(&self, token: String) -> Result<(), AppError> {
        let _guard = self.lock.lock().unwrap();
        let mut store = self.load_store();
        store.sessions.remove(&token);
        self.save_store(&store)
    }

    pub fn history(&self, token: String) -> Result<Vec<HistoryRecord>, AppError> {
        let store = self.load_store();
        let profile = self.profile_for_token(&store, &token)?;
        let path = self.history_path(&profile.id);
        if !path.exists() {
            return Ok(Vec::new());
        }
        let text = fs::read_to_string(path)?;
        let mut records: Vec<HistoryRecord> = serde_json::from_str(&text).unwrap_or_default();
        records.sort_by(|a, b| b.date.cmp(&a.date));
        Ok(records)
    }

    pub fn save_history(&self, token: String, records: Vec<HistoryRecord>) -> Result<(), AppError> {
        let _guard = self.lock.lock().unwrap();
        let store = self.load_store();
        let profile = self.profile_for_token(&store, &token)?;
        fs::create_dir_all(&self.dir)?;
        let text = serde_json::to_string(&records).map_err(|e| e.to_string())?;
        fs::write(self.history_path(&profile.id), text)?;
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn item(q: Question, independent: bool) -> HistoryItem {
        HistoryItem { question: q.clone(), solved: true, revealed: false, attempts: 1, used_hint: false, independent, first_answer: Some(q.answer) }
    }

    #[test]
    fn answers_are_valid() {
        for mode in ["multiply", "addition", "subtraction", "division", "mixed"] {
            let modes = modes_data();
            let info = modes.iter().find(|m| m.key == mode).unwrap();
            for level in &info.levels {
                for q in generate_questions(mode, &level.id, 10, 6, vec![]) {
                    match q.kind.as_str() {
                        "mul" => assert_eq!(q.answer, q.nums[0] * q.nums[1]),
                        "add" => assert_eq!(q.answer, q.nums.iter().sum::<i32>()),
                        "sub" => assert!(q.answer >= 0),
                        "div" => assert_eq!(q.nums[0], q.nums[1] * q.answer),
                        _ => panic!("jenis tak dikenal"),
                    }
                }
            }
        }
    }

    #[test]
    fn score_counts_only_independent() {
        let items = vec![item(make("mul", vec![3, 4]), true), item(make("add", vec![2, 5]), false)];
        let s = summarize(&items);
        assert_eq!((s.total, s.independent, s.practice, s.score), (2, 1, 1, 50));
    }

    #[test]
    fn review_list_drops_mastered_questions() {
        let q = make("mul", vec![3, 4]);
        let record = |date: &str, indep: bool| HistoryRecord {
            id: "r1".into(), date: date.into(), mode: "multiply".into(), level: "m-start".into(), table: 6,
            items: vec![HistoryItem { question: q.clone(), solved: true, revealed: false, attempts: 1, used_hint: !indep, independent: indep, first_answer: Some(12) }],
        };
        assert_eq!(Engine::new("/tmp/teman-angka-test".into()).review_questions(vec![record("2026-01-01T00:00:00Z", true)]).len(), 0);
        assert_eq!(Engine::new("/tmp/teman-angka-test".into()).review_questions(vec![record("2026-01-01T00:00:00Z", false), record("2026-01-02T00:00:00Z", true)]).len(), 0);
    }

    #[test]
    fn solution_and_hint_exist() {
        let q = make("sub", vec![125, 48]);
        assert!(!hint(&q).is_empty());
        assert_eq!(solution(&q).last().unwrap(), "Jadi, 125 \u{2212} 48 = 77");
    }
}
