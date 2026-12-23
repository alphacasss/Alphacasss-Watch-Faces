# 🏃‍♂️ Watch Face Garmin Forerunner 165 — "Runner Pulse"

Desain watch face khusus **Garmin Forerunner 165** untuk Connect IQ.
Tampilan berfokus pada data penting pelari: waktu, detik, tanggal, detak jantung (HR), dan logo baterai.

## 🖼️ Preview Hasil

Tampilan asli watch face di FR165 (390 × 390, folder `preview-hasil/`):

| 1 · Chrono Runner | 2 · Minimal Light | 3 · Triathlon HUD |
|---|---|---|
| ![Chrono Runner](preview-hasil/design-1-chrono-runner.png) | ![Minimal Light](preview-hasil/design-2-minimal-light.png) | ![Triathlon HUD](preview-hasil/design-3-triathlon-hud.png) |

| 4 · Sunset Glow | 5 · Trail Compass | 6 · Neon Pulse |
|---|---|---|
| ![Sunset Glow](preview-hasil/design-4-sunset-glow.png) | ![Trail Compass](preview-hasil/design-5-trail-compass.png) | ![Neon Pulse](preview-hasil/design-6-neon-pulse.png) |

Versi slot metrik alternatif ada di `preview-hasil/*-alt.png`.

## 🎨 Konsep Desain

| Elemen | Detail |
|--------|--------|
| Layar | Bulat 390 × 390 px (AMOLED, `fr165`) — desain diskalakan otomatis dari basis 240 |
| Tema | Gelap hemat daya + aksen neon oranye & cyan |
| Waktu | Digital besar di tengah (HH:MM) |
| Detik | Ring + angka kecil |
| Tanggal | Bagian atas |
| HR & Baterai | HR atas, logo baterai bawah (Chrono Runner) |
| Tombol | Atas/Bawah untuk ganti layar data |

## 📁 Struktur Proyek

```
Garmin_FR165_WatchFace/
├── monkey.jungle          # Definisi proyek Connect IQ
├── build.xml              # Konfigurasi build
├── README.md              # Dokumentasi ini
├── source/
│   └── WatchFace.mc       # Kode Monkey C (logika & gambar)
└── resources/
    ├── layouts/
    │   └── main.xml       # Tata letak field
    └── resources.xml      # String, warna, gambar
```

## ⚙️ Prasyarat Build

1. Install **Garmin Connect IQ SDK** (https://developer.garmin.com/connect-iq/)
2. Tambahkan SDK ke PATH: `monkeyc`, `monkeydo`
3. Periksa ID perangkat: `monkeyc --devices` (cari `Forerunner165`)

## 🚀 Build & Install

```bash
cd Garmin_FR165_WatchFace

monkeyc -f monkey.jungle -o bin/RunnerPulse.prg -d fr165 -y developer_key.der
monkeydo bin/RunnerPulse.prg fr165
```

> ID Forerunner 165 = `fr165`. Format proyek Connect IQ 9.3.1 (`manifest.xml` + `monkey.jungle` + `AppBase`).
> 6 tema lain ada di folder `desain-1…6`, pola build sama.

## 📦 Build Siap Install

File `.prg` final FR165 ada di folder `dist/`:

| File | Desain |
|------|--------|
| `ChronoRunner.prg` | 1 · Chrono Runner |
| `MinimalLight.prg` | 2 · Minimal Light |
| `TriathlonHud.prg` | 3 · Triathlon HUD |
| `SunsetGlow.prg` | 4 · Sunset Glow |
| `TrailCompass.prg` | 5 · Trail Compass |
| `NeonPulse.prg` | 6 · Neon Pulse |

Salin `.prg` ke `Internal Storage\GARMIN\Apps` lewat USB, lalu restart jam / pilih watch face dari daftar Connect IQ.

## 🎛️ Kustomisasi Data (Slot Dinamis)

Semua 6 desain punya slot data yang bisa diganti sesuai kebutuhan:

| Desain | Jumlah Slot | Default |
|--------|-------------|---------|
| 1 · Chrono Runner | 2 (atas, bawah) | HR, Battery |
| 2 · Minimal Light | 2 (kiri, kanan) | HR, Steps |
| 3 · Triathlon HUD | 3 | HR, Stress, Recovery |
| 4 · Sunset Glow | 2 (pill kiri, kanan) | HR, Steps |
| 5 · Trail Compass | 2 (atas, bawah) | HR, Steps |
| 6 · Neon Pulse | 3 | HR, Stress, Recovery |

Pilihan metrik: Off, Heart Rate (HR), Stress, Recovery, Steps, Distance (km), Calories (kcal), Battery.
Ganti lewat **Settings di jam** (tahan tombol menu pada watch face) atau **Garmin Connect / Connect IQ** setelah aplikasi terpasang. Slot disimpan di properties `Slot1`, `Slot2` (dan `Slot3` untuk D3/D6).

## Kompatibilitas
Semua 7 proyek mendukung **69 produk bulat** (102 varian device) — Forerunner 165/170/255/265/570/955/965/970, fēnix 6–9, Venu 2–4, vívoactive 4–6, epix 2, MARQ 2, Descent, Instinct 3, Approach, D2, Legacy.
Layar 218×218 sampai 454×454, MIP & AMOLED. Skala otomatis `_k = dc.getWidth() / 240.0`.

Build paket multi-device:
```
monkeyc -f monkey.jungle -o bin\RunnerPulse-all.iq -e -y "%APPDATA%\Garmin\ConnectIQ\developer_key.der"
```

## 🛠 Kustomisasi Warna

Buka `resources/resources.xml` dan ubah nilai warna:

```xml
<colour name="primary">#FF6B00</colour>   <!-- aksen oranye -->
<colour name="secondary">#00BFFF</colour> <!-- aksen cyan -->
<colour name="background">#0A0A0A</colour> <!-- latar gelap -->
```

## 📄 Lisensi

Dibuat untuk penggunaan pribadi / pembelajaran Garmin Connect IQ.
