use rand::seq::SliceRandom;
use rand::RngCore;
use serde::{Deserialize, Serialize};
use serde_json::json;
use sha2::{Digest, Sha256};
use std::collections::HashMap;
use std::fs;
use std::path::PathBuf;
use tauri::{AppHandle, Manager};

#[derive(Serialize, Deserialize, Clone, Debug)]
pub struct Question {
    #[serde(rename = "type")]
    pub kind: String,
    pub nums: Vec<i32>,
    pub answer: i32,
}

fn make(kind: &str, nums: Vec<i32>) -> Question {
    let answer = match kind {
        "mul" => nums[0] * nums[1],
        "sub" => nums[0] - nums[1],
        "div" => nums[0] / nums[1],
        _ => nums.iter().sum(),
    };
    Question {
        kind: kind.to_string(),
        nums,
        answer,
    }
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
    let mut rng = rand::thread_rng();
    arr.shuffle(&mut rng);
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

fn multiplication_factors(level: &str, table: i32) -> Vec<i32> {
    match level {
        "m-start" => vec![1, 2, 5, 10],
        "m-middle" => vec![3, 4],
        "m-hard" => vec![6, 7, 8, 9],
        "m-custom" => vec![table.clamp(1, 10)],
        _ => range(1, 10),
    }
}

fn multiplication_pool(level: &str, table: i32) -> Vec<Question> {
    multiplication_factors(level, table)
        .into_iter()
        .flat_map(|a| range(1, 10).into_iter().map(move |b| make("mul", vec![a, b])))
        .collect()
}

fn division_divisors(level: &str, table: i32) -> Vec<i32> {
    match level {
        "d-start" => vec![1, 2, 5, 10],
        "d-middle" => vec![3, 4],
        "d-hard" => vec![6, 7, 8, 9],
        "d-custom" => vec![table.clamp(1, 10)],
        _ => range(1, 10),
    }
}

fn division_pool(level: &str, table: i32) -> Vec<Question> {
    division_divisors(level, table)
        .into_iter()
        .flat_map(|d| {
            range(1, 10)
                .into_iter()
                .map(move |q| make("div", vec![d * q, d]))
        })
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
            if level == "a-all" {
                mixed_addition(n)
            } else {
                choose_unique(&addition_pool(level), n)
            }
        }
        "subtraction" => {
            let valid = ["s-start", "s-plain", "s-borrow", "s-high", "s-all"].contains(&level);
            let lev = if valid { level } else { "s-start" };
            if lev == "s-all" {
                mixed_subtraction(n)
            } else {
                choose_unique(&subtraction_pool(lev), n)
            }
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
                    "multiply" => out.extend(choose_unique(
                        &multiplication_pool(if easy { "m-start" } else { "m-all" }, table),
                        amount,
                    )),
                    "addition" => out.extend(if easy {
                        choose_unique(&addition_pool("a-start"), amount)
                    } else {
                        mixed_addition(amount)
                    }),
                    "subtraction" => out.extend(if easy {
                        choose_unique(&subtraction_pool("s-start"), amount)
                    } else {
                        mixed_subtraction(amount)
                    }),
                    _ => out.extend(choose_unique(
                        &division_pool(if easy { "d-start" } else { "d-all" }, table),
                        amount,
                    )),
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
                "Mengurangi sebuah angka dengan 0 tidak mengubah nilainya.".to_string()
            } else if a == b {
                "Jika sebuah angka dikurangi angka yang sama, tidak ada yang tersisa.".to_string()
            } else if b < 10 && a >= 10 && a % 10 > 0 && b > a % 10 {
                format!(
                    "Mundur {} langkah sampai {}, lalu mundur {} langkah lagi.",
                    a % 10,
                    a - a % 10,
                    b - a % 10
                )
            } else if a <= 20 {
                format!("Mulai dari {}. Ambil atau mundur {} langkah, lalu hitung sisanya.", a, b)
            } else {
                let chunks: Vec<String> = subtraction_chunks(a, b).iter().map(|c| c.to_string()).collect();
                format!("Pecah {} menjadi {}. Kurangi {} sedikit demi sedikit.", b, chunks.join(" + "), a)
            }
        }
        "div" => {
            let (a, b) = (q.nums[0], q.nums[1]);
            if b == 1 {
                "Membagi dengan 1 berarti semua benda tetap dalam satu kelompok.".to_string()
            } else {
                format!(
                    "Bayangkan {} benda dibagi rata ke {} kelompok. Cari angka yang jika dikalikan {} menghasilkan {}.",
                    a, b, b, a
                )
            }
        }
        "mul" => {
            let (a, b) = (q.nums[0], q.nums[1]);
            if a == 1 || b == 1 {
                "Jika sebuah angka dikalikan 1, nilainya tetap sama.".to_string()
            } else if a == 10 || b == 10 {
                "Kalikan angka lainnya dengan 10: setiap satuan berubah menjadi satu puluhan.".to_string()
            } else if a == 2 || b == 2 {
                let v = if a == 2 { b } else { a };
                format!("Ingat perkalian 2 sama dengan {} + {}.", v, v)
            } else if a <= 5 {
                format!("Bayangkan {} kelompok yang masing-masing berisi {}. Jumlahkan semuanya.", a, b)
            } else {
                format!(
                    "Pecah {} menjadi 5 + {}. Hitung 5 \u{00d7} {}, lalu ({} \u{00d7} {}), dan jumlahkan.",
                    a,
                    a - 5,
                    b,
                    a - 5,
                    b
                )
            }
        }
        _ => {
            if q.nums.len() == 3 {
                let (a, b, c) = (q.nums[0], q.nums[1], q.nums[2]);
                if a % 10 + c == 10 {
                    format!("Coba kelompokkan {} + {} terlebih dahulu agar menjadi puluhan penuh.", a, c)
                } else if b % 10 + c == 10 {
                    format!("Coba kelompokkan {} + {} terlebih dahulu agar menjadi puluhan penuh.", b, c)
                } else {
                    format!(
                        "Jumlahkan {} dan {} dengan memisahkan puluhan serta satuan, lalu tambahkan {}.",
                        a, b, c
                    )
                }
            } else {
                let (a, b) = (q.nums[0], q.nums[1]);
                if a < 11 && b < 11 {
                    format!(
                        "Mulai dari angka {} dan tambahkan {}. Gunakan pasangan 10 bila lebih mudah.",
                        a.max(b),
                        a.min(b)
                    )
                } else {
                    format!(
                        "Jumlahkan puluhan dahulu ({} + {} = {}), lalu tambahkan satuan ({} + {}).",
                        (a / 10) * 10,
                        (b / 10) * 10,
                        (a / 10) * 10 + (b / 10) * 10,
                        a % 10,
                        b % 10
                    )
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

#[derive(Serialize, Deserialize, Clone)]
struct Profile {
    id: String,
    name: String,
    salt: String,
    hash: String,
}

#[derive(Serialize, Deserialize, Default)]
struct Store {
    profiles: Vec<Profile>,
    sessions: HashMap<String, String>,
}

fn data_dir(app: &AppHandle) -> PathBuf {
    let dir = app
        .path()
        .app_data_dir()
        .unwrap_or_else(|_| std::env::temp_dir().join("teman-angka"));
    let _ = fs::create_dir_all(&dir);
    dir
}

fn store_path(app: &AppHandle) -> PathBuf {
    data_dir(app).join("profiles.json")
}

fn load_store(app: &AppHandle) -> Store {
    let path = store_path(app);
    if let Ok(text) = fs::read_to_string(&path) {
        if let Ok(store) = serde_json::from_str::<Store>(&text) {
            return store;
        }
    }
    Store::default()
}

fn save_store(app: &AppHandle, store: &Store) -> Result<(), String> {
    let text = serde_json::to_string_pretty(store).map_err(|e| e.to_string())?;
    fs::write(store_path(app), text).map_err(|e| format!("Gagal menyimpan profil: {}", e))
}

fn hash_pin(salt: &str, pin: &str) -> String {
    let mut hasher = Sha256::new();
    hasher.update(salt.as_bytes());
    hasher.update(pin.as_bytes());
    hex::encode(hasher.finalize())
}

fn new_salt() -> String {
    let mut bytes = [0u8; 16];
    rand::thread_rng().fill_bytes(&mut bytes);
    hex::encode(bytes)
}

fn new_token() -> String {
    let mut bytes = [0u8; 32];
    rand::thread_rng().fill_bytes(&mut bytes);
    hex::encode(bytes)
}

fn new_id() -> String {
    let mut bytes = [0u8; 16];
    rand::thread_rng().fill_bytes(&mut bytes);
    format!("p-{}", hex::encode(bytes))
}

fn history_path(app: &AppHandle, id: &str) -> PathBuf {
    data_dir(app).join(format!("history-{}.json", id))
}

fn profile_for_token(store: &Store, token: &str) -> Option<Profile> {
    let id = store.sessions.get(token)?;
    store.profiles.iter().find(|p| &p.id == id).cloned()
}

fn levels_json() -> serde_json::Value {
    json!({
        "modes": [
            {
                "key": "multiply", "title": "Perkalian", "label": "Perkalian 1\u{2013}10", "icon": "\u{00d7}", "tone": "",
                "levels": [
                    {"id": "m-start", "title": "Kenalan dulu", "detail": "Tabel 1, 2, 5, dan 10", "example": "2 \u{00d7} 7", "tag": "Mulai di sini"},
                    {"id": "m-middle", "title": "Tambah percaya diri", "detail": "Tabel 3 dan 4", "example": "4 \u{00d7} 6", "tag": ""},
                    {"id": "m-hard", "title": "Jago perkalian", "detail": "Tabel 6, 7, 8, dan 9", "example": "7 \u{00d7} 8", "tag": ""},
                    {"id": "m-all", "title": "Semua tabel", "detail": "Perkalian 1\u{2013}10 acak", "example": "9 \u{00d7} 6", "tag": ""},
                    {"id": "m-custom", "title": "Satu tabel khusus", "detail": "Pilih tabel yang ingin dilatih", "example": "6 \u{00d7} ?", "tag": ""}
                ]
            },
            {
                "key": "addition", "title": "Penjumlahan", "label": "Penjumlahan 1\u{2013}170", "icon": "+", "tone": "add",
                "levels": [
                    {"id": "a-start", "title": "Satuan", "detail": "Hasil 1\u{2013}20", "example": "7 + 8", "tag": "Mulai di sini"},
                    {"id": "a-plain", "title": "Puluhan tanpa simpanan", "detail": "Dua digit, hasil hingga 99", "example": "32 + 46", "tag": ""},
                    {"id": "a-carry", "title": "Tulis dan simpan", "detail": "Melewati puluhan, hasil hingga 100", "example": "47 + 38", "tag": ""},
                    {"id": "a-high", "title": "Sampai 170", "detail": "Dua angka, hasil 101\u{2013}170", "example": "72 + 81", "tag": ""},
                    {"id": "a-cross", "title": "Bekal perkalian silang", "detail": "Dua hasil perkalian + simpanan, hasil \u{2264} 170", "example": "72 + 81 + 8", "tag": "Bonus"},
                    {"id": "a-all", "title": "Semua penjumlahan", "detail": "Campuran hasil 1\u{2013}170", "example": "38 + 67", "tag": ""}
                ]
            },
            {
                "key": "subtraction", "title": "Pengurangan", "label": "Pengurangan 0\u{2013}170", "icon": "\u{2212}", "tone": "sub",
                "levels": [
                    {"id": "s-start", "title": "Kenalan pengurangan", "detail": "Angka 0\u{2013}20, hasil tidak negatif", "example": "14 \u{2212} 6", "tag": "Mulai di sini"},
                    {"id": "s-plain", "title": "Puluhan tanpa pinjam", "detail": "Dua digit tanpa meminjam", "example": "76 \u{2212} 34", "tag": ""},
                    {"id": "s-borrow", "title": "Puluhan dengan pinjam", "detail": "Belajar melewati batas puluhan", "example": "52 \u{2212} 28", "tag": ""},
                    {"id": "s-high", "title": "Sampai 170", "detail": "Angka awal 100\u{2013}170", "example": "125 \u{2212} 48", "tag": ""},
                    {"id": "s-all", "title": "Semua pengurangan", "detail": "Campuran soal hingga 170", "example": "163 \u{2212} 79", "tag": ""}
                ]
            },
            {
                "key": "division", "title": "Pembagian", "label": "Pembagian 1\u{2013}10", "icon": "\u{00f7}", "tone": "div",
                "levels": [
                    {"id": "d-start", "title": "Kenalan pembagian", "detail": "Pembagi 1, 2, 5, dan 10", "example": "20 \u{00f7} 5", "tag": "Mulai di sini"},
                    {"id": "d-middle", "title": "Tambah percaya diri", "detail": "Pembagi 3 dan 4", "example": "24 \u{00f7} 4", "tag": ""},
                    {"id": "d-hard", "title": "Jago pembagian", "detail": "Pembagi 6, 7, 8, dan 9", "example": "56 \u{00f7} 7", "tag": ""},
                    {"id": "d-all", "title": "Semua pembagi", "detail": "Pembagi 1\u{2013}10, hasil 1\u{2013}10", "example": "90 \u{00f7} 9", "tag": ""},
                    {"id": "d-custom", "title": "Satu pembagi khusus", "detail": "Pilih angka pembagi yang ingin dilatih", "example": "42 \u{00f7} 6", "tag": ""}
                ]
            },
            {
                "key": "mixed", "title": "Campuran", "label": "Latihan campuran", "icon": "\u{2726}", "tone": "mix",
                "levels": [
                    {"id": "mix-start", "title": "Campuran dasar", "detail": "Empat operasi dengan soal dasar", "example": "5 \u{00d7} 6 \u{00b7} 7 + 8 \u{00b7} 14 \u{2212} 6 \u{00b7} 20 \u{00f7} 5", "tag": "Mulai di sini"},
                    {"id": "mix-all", "title": "Campuran lengkap", "detail": "Empat operasi, semua tingkat utama", "example": "8 \u{00d7} 7 \u{00b7} 78 + 69 \u{00b7} 125 \u{2212} 48 \u{00b7} 63 \u{00f7} 9", "tag": ""}
                ]
            },
            {
                "key": "review", "title": "Latihan ulang", "label": "Latihan ulang", "icon": "\u{21bb}", "tone": "review",
                "levels": []
            }
        ]
    })
}

#[tauri::command]
fn modes() -> serde_json::Value {
    levels_json()
}

#[tauri::command]
fn generate(mode: String, level: String, count: i32, table: i32, review: Vec<Question>) -> Result<Vec<Question>, String> {
    let questions = generate_questions(&mode, &level, count, table, review);
    if questions.is_empty() {
        return Err("Belum ada soal yang dapat dilatih.".to_string());
    }
    Ok(questions)
}

#[tauri::command]
fn get_hint(question: Question) -> String {
    hint(&question)
}

#[tauri::command]
fn get_solution(question: Question) -> Vec<String> {
    solution(&question)
}

#[tauri::command]
fn login(app: AppHandle, name: String, pin: String) -> Result<serde_json::Value, String> {
    let name = name.trim().to_string();
    if name.chars().count() < 2 || name.chars().count() > 40 {
        return Err("Nama panggilan harus 2\u{2013}40 huruf.".to_string());
    }
    if pin.len() != 6 || !pin.chars().all(|c| c.is_ascii_digit()) {
        return Err("PIN harus 6 angka.".to_string());
    }
    let mut store = load_store(&app);
    let lower = name.to_lowercase();
    let mut created = false;
    let profile = match store.profiles.iter().find(|p| p.name.to_lowercase() == lower).cloned() {
        Some(existing) => {
            if hash_pin(&existing.salt, &pin) != existing.hash {
                return Err("PIN tidak cocok untuk nama ini.".to_string());
            }
            existing
        }
        None => {
            let salt = new_salt();
            let profile = Profile {
                id: new_id(),
                name: name.clone(),
                salt: salt.clone(),
                hash: hash_pin(&salt, &pin),
            };
            created = true;
            store.profiles.push(profile.clone());
            profile
        }
    };
    let token = new_token();
    store.sessions.insert(token.clone(), profile.id.clone());
    save_store(&app, &store)?;
    Ok(json!({
        "token": token,
        "created": created,
        "profile": { "id": profile.id, "name": profile.name }
    }))
}

#[tauri::command]
fn restore(app: AppHandle, token: String) -> Result<serde_json::Value, String> {
    let store = load_store(&app);
    match profile_for_token(&store, &token) {
        Some(profile) => Ok(json!({ "token": token, "profile": { "id": profile.id, "name": profile.name }, "created": false })),
        None => Err("Sesi tidak ditemukan. Masuk kembali.".to_string()),
    }
}

#[tauri::command]
fn get_history(app: AppHandle, token: String) -> Result<serde_json::Value, String> {
    let store = load_store(&app);
    let profile = profile_for_token(&store, &token).ok_or("Sesi tidak ditemukan. Masuk kembali.")?;
    let path = history_path(&app, &profile.id);
    if let Ok(text) = fs::read_to_string(&path) {
        let value: serde_json::Value = serde_json::from_str(&text).unwrap_or_else(|_| json!([]));
        return Ok(value);
    }
    Ok(json!([]))
}

#[tauri::command]
fn save_history(app: AppHandle, token: String, records: Vec<serde_json::Value>) -> Result<bool, String> {
    let store = load_store(&app);
    let profile = profile_for_token(&store, &token).ok_or("Sesi tidak ditemukan. Masuk kembali.")?;
    let text = serde_json::to_string(&records).map_err(|e| e.to_string())?;
    fs::write(history_path(&app, &profile.id), text).map_err(|e| format!("Gagal menyimpan riwayat: {}", e))?;
    Ok(true)
}

#[tauri::command]
fn logout(app: AppHandle, token: String) -> Result<bool, String> {
    let mut store = load_store(&app);
    store.sessions.remove(&token);
    save_store(&app, &store)?;
    Ok(true)
}

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    tauri::Builder::default()
        .invoke_handler(tauri::generate_handler![
            modes,
            generate,
            get_hint,
            get_solution,
            login,
            restore,
            get_history,
            save_history,
            logout
        ])
        .run(tauri::generate_context!())
        .expect("error while running tauri application");
}

#[cfg(test)]
mod tests {
    use super::*;

    fn check(q: &Question) {
        match q.kind.as_str() {
            "mul" => assert_eq!(q.answer, q.nums[0] * q.nums[1]),
            "add" => assert_eq!(q.answer, q.nums.iter().sum::<i32>()),
            "sub" => assert!(q.answer >= 0),
            "div" => {
                assert_eq!(q.nums[0] % q.nums[1], 0);
                assert_eq!(q.answer, q.nums[0] / q.nums[1]);
            }
            _ => panic!("jenis tidak dikenal"),
        }
    }

    #[test]
    fn levels_generate_valid_answers() {
        for mode in ["multiply", "addition", "subtraction", "division"] {
            let levels = ["a-start", "a-plain", "a-carry", "a-high", "a-cross", "a-all", "s-start", "s-plain", "s-borrow", "s-high", "s-all", "m-start", "m-middle", "m-hard", "m-all", "m-custom", "d-start", "d-middle", "d-hard", "d-all", "d-custom"];
            for level in levels {
                let qs = generate_questions(mode, level, 10, 6, Vec::new());
                assert_eq!(qs.len(), 10, "{} {}", mode, level);
                for q in &qs {
                    if (mode == "multiply" && q.kind == "mul") || (mode == "division" && q.kind == "div") || (mode == "addition" && q.kind == "add") || (mode == "subtraction" && q.kind == "sub") {
                        check(q);
                    }
                }
            }
        }
    }

    #[test]
    fn mixed_sessions_are_complete() {
        for level in ["mix-start", "mix-all"] {
            let qs = generate_questions("mixed", level, 12, 6, Vec::new());
            assert_eq!(qs.len(), 12);
            for q in &qs {
                check(q);
            }
        }
    }

    #[test]
    fn review_questions_are_deduplicated() {
        let qs = vec![make("mul", vec![2, 3]), make("mul", vec![3, 2]), make("add", vec![4, 5])];
        let out = generate_questions("review", "review", 10, 6, qs);
        assert_eq!(out.len(), 2);
    }

    #[test]
    fn addition_bounds_are_respected() {
        for level in ["a-start", "a-plain", "a-carry", "a-high", "a-cross"] {
            for q in generate_questions("addition", level, 20, 6, Vec::new()) {
                assert!(q.answer >= 1 && q.answer <= 170, "{} pada {}", q.answer, level);
            }
        }
    }

    #[test]
    fn hints_and_solutions_exist() {
        let q = make("sub", vec![125, 48]);
        assert!(!hint(&q).is_empty());
        assert_eq!(solution(&q).last().unwrap(), "Jadi, 125 \u{2212} 48 = 77");
    }
}
