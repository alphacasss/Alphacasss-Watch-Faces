# 🎨 Galeri 6 Desain Watch Face — Garmin Forerunner 165

| # | Nama | Karakter | Tema | Cocok untuk |
|---|------|----------|------|-------------|
| 1 | **Chrono Runner** | Analog + digital hybrid | Gelap + jingga | Lari harian, look klasik sporty |
| 2 | **Minimal Light** | Ultra-minimalis digital | Terang (MIP-friendly) | Sehari-hari, hemat baterai, elegan |
| 3 | **Triathlon HUD** | Dashboard + arc gauge | Gelap + cyan/amber | Latihan serius, data padat |
| 4 | **Sunset Glow** | Jam dua baris + progress detik | Ungu + coral/amber | Gaya hangat, santai, estetik |
| 5 | **Trail Compass** | Ring kompas + kartu waktu | Night Forest (hijau neon) | Trail running / petualangan |
| 6 | **Neon Pulse** | Meter HR 10 segmen + neon | Hitam + magenta/cyan | Latihan malam, energik |

> **Catatan layar:** Forerunner 165 = **390 × 390 AMOLED** (`fr165`). Semua kode diskalakan otomatis dari basis 240 ke lebar layar device (`_k = dc.getWidth() / 240.0`). Tema terang (Desain 2) tetap hemat baterai di AMOLED.
>
> **Kustomisasi data:** Semua desain punya slot data dinamis (D1/D2/D4/D5: 2 slot; D3/D6: 3 slot). Metrik: Off, HR, Stress, Recovery, Steps, Distance, Calories, Battery. Atur lewat Settings di jam atau Garmin Connect / Connect IQ.

---

## 1️⃣ CHRONO RUNNER — Analog + Digital Hybrid

```
        _________________________
       /      |  |  |  |         \
      |    \  |  |  |  /          |
      |     \ ───●─── /           |  ← Jarum jam (jingga)
      |  ──── ●──────── ────      |  ← Jarum menit (putih)
      |     /   │    \           |
      |    /    │     \          |  ← HR atas
      |         ♥ 72             |
      |   ┌────────────────┐     |
      |   │   12:34  Sen   │     |  ← Jendela digital 6 jam
      |   └────────────────┘     |
      |        [####] baterai    |
       \_________________________/
```

- 12 penanda jam di tepi lingkaran
- Jarum jam & menit + jarum detik tipis jingga
- Jendela digital kecil di bawah tengah
- HR di atas, logo baterai di bawah (tanpa tulisan)

Folder: `desain-1-chrono-runner/`

---

## 2️⃣ MINIMAL LIGHT — Ultra-Minimalis (MIP Friendly)

```
        _________________________
       /                         \
      |                           |
      |       SENIN, 21 DES       |  ← Abu-abu tipis
      |                           |
      |         12:34             |  ← Angka besar navy
      |                           |
      |  ──────────────────────   |  ← Garis pemisah hairline
      |                           |
      |   ♥ 72        👣 8432     |  ← Data minimal
      |                           |
      |                      ▮▮▮  |  ← Baterai kecil
       \_________________________/
```

- Latar putih bersih `#F4F4F0`
- Tipografi besar, tanpa ornamen
- Satu lingkaran hairline di tepi
- Paling hemat daya di layar MIP

Folder: `desain-2-minimal-light/`

---

## 3️⃣ TRIATHLON HUD — Dashboard Data-Rich

```
        _________________________
       / ┌─                  ─┐ \
      |  │     12:34:56        │  |  ← Waktu penuh + detik
      |  │     SEN 21 DES      │  |
      |  │  ╭───╮      ╭───╮   │  |
      |  │  │72 │ ♥    │8.4│k  │  |  ← 2 arc gauge: HR & Langkah
      |  │  ╰───╯      ╰───╯   │  |
      |  │  [ ZONA 3 ]         │  |
      |  │  ━━━━━━━━ 88% 🔋    │  |  ← Bar baterai
      |  └─                  ─┘  |
       \_________________________/
```

- Sudut bracket bergaya HUD
- Dua busur (arc) untuk HR & target langkah
- Label zona HR otomatis (Z1–Z5)
- Waktu lengkap `HH:MM:SS` + bar baterai

Folder: `desain-3-triathlon-hud/`

---

## 4️⃣ SUNSET GLOW — Dua Baris Besar + Progress Detik

```
        _________________________
       /     SELASA, 22 DES  ▮▮  \
      |                           |
      |           15              |  ← Jam besar (cream)
      |     ━━━━━━━━━━━━━━━━━     |  ← Progress bar detik (coral)
      |           17              |  ← Menit besar (cream)
      |                           |
      |   ( HR 72 )  ( 8.4k )     |  ← Pill coral & amber
       \_________________________/
```

- Tipografi dua baris tanpa titik dua, progress bar detik menggantikan angka detik
- Dua pill data di bawah, palet ungu tua + coral + amber

Folder: `desain-4-sunset-glow/`

---

## 5️⃣ TRAIL COMPASS — Ring Kompas + Kartu Waktu

```
        _________________________
       /            N            \
      |            ▲ N           |
      |   W    ┌──────────┐    E  |  ← Ring kompas N/E/S/W
      |        │ SEL 22 DS│       |
      |        │  15:17   │       |  ← Kartu waktu tengah
      |        └──────────┘       |
      |       ♥ HR 72 BPM         |
      |     8.432 LANGKAH         |
       \_________________________/
```

- Titik lime berputar mengikuti detik di ring kompas
- Palet **Night Forest** (`#0F1A14` / `#9DFF7A` / `#D9F2C4`) — hijau neon tajam untuk trail malam

Folder: `desain-5-trail-compass/`

---

## 6️⃣ NEON PULSE — Meter HR Vertikal

```
        _________________________
       /                    ▮▮   \
      |  ▮       15:17            |
      |  ▮         38             |  ← Detik cyan
      |  ▮  ━━━━━━━━━━━━━━━━━     |
      |  ▮  HR 72                 |
      |  ▮  STEPS 8.432           |
      |  ▮  (ring detik magenta)  |
       \_________________________/
```

- 10 segmen vertikal di kiri menyala sesuai HR (ungu → magenta)
- Ring detik magenta + tipografi neon di atas hitam pekat

Folder: `desain-6-neon-pulse/`

---

## 🚀 Cara Build Salah Satu

Trail Compass (sudah format SDK 9, device `fr165`):

```bash
cd "Garmin_FR165_WatchFace/desain-5-trail-compass"
monkeyc -f monkey.jungle -o bin/TrailCompass.prg -d fr165 -y "%APPDATA%\Garmin\ConnectIQ\developer_key.der"
monkeydo bin/TrailCompass.prg fr165
```

Atau build semua sekaligus: `.\build-all.ps1` dari folder `Garmin_FR165_WatchFace`.

> SDK 9.3.1 + device `fr165` + kunci `developer_key.der` sudah terpasang. PATH user sudah ditambah `bin\`.

Mau saya gabungkan ketiganya jadi **satu watch face dengan tombol ganti tema** (pilih desain langsung di jam)?
