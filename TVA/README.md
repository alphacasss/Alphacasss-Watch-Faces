# TVA Chronometer

Watch face orisinal tema Marvel / Time Variance Authority untuk Garmin Forerunner 165 & 165M (390x390 AMOLED, Connect IQ 5.2 / SDK 9.3.1).

Proyek ini **terpisah** dari `TVA-Sacred-Timeline` dan `Midnight-Cyan`; keduanya tidak diubah.

## Desain
- Layar bulat CRT amber retro (grid halus, cincin kronometer, tick kardinal, scan sweep bergerak) — seluruh konten aman di dalam area lingkaran.
- Jam digital chamfered besar + detik sejajar, mengikuti gaya `design/mockup_hud.jpg`.
- **Sacred Timeline** bergerak: satu trunk krim bergelombang mengikuti 12 titik kontrol dari layar Tempad film, 14 cabang panjang + 3 Y-fork yang tumbuh dari kiri ke kanan, memanas sebentar (burst), lalu prune dan tumbuh lagi (loop ~10,8 dtk).
- **Miss Minutes** bergerak: 12 frame opaque (bob, tilt, wave tangan, kedip), di atas plinth dengan 24 tick berputar dan halo berdenyut.
- Status ringkas & legible: baterai 3 sel hijau + %, langkah, tanggal (Franklin Gothic Demi Cond Regular).
- Strip HR mini di bawah; AOD = jam chamfered oranye redup di hitam murni (tanpa sensor/timer).

## Build
```powershell
$sdk="$env:LOCALAPPDATA\Garmin\ConnectIQ\Sdks\connectiq-sdk-win-9.3.1-2026-12-07-7ab200325"
$key="$env:APPDATA\Garmin\ConnectIQ\developer_key.der"
& "$sdk\bin\monkeyc.bat" -f monkey.jungle -d fr165 -o bin\tva_chronometer_fr165.prg -y $key -r -w
& "$sdk\bin\monkeyc.bat" -f monkey.jungle -d fr165m -o bin\tva_chronometer_fr165m.prg -y $key -r -w
```
Regenerate aset & font: `python tools\generate_assets.py`; preview konsep: `python tools\preview_concept.py`.

## Verifikasi
- `fr165` dan `fr165m`: `BUILD SUCCESSFUL`, tanpa warning.
- Simulator `fr165` (`monkeydo.bat bin\tva_chronometer_fr165.prg fr165`): 8 frame diverifikasi — jam, detik, status, timeline tumbuh/prune, Miss Minutes, dan plinth berputar; lihat `preview\concept_2x.png`, `preview\live_390.png`, `preview\live_strip.png`.

## Install
Saat jam tersambung MTP, salin `bin\tva_chronometer_fr165.prg` ke `Forerunner 165\Internal Storage\GARMIN\Apps\`, lalu copy-back dan bandingkan SHA-256.
