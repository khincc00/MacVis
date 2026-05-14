# MacVis

**MacVis** adalah aplikasi macOS native untuk kontrol manual penuh webcam dan kamera eksternal. Dibangun dengan SwiftUI + AVFoundation.

## Fitur

- **Multi-camera support** — mendeteksi semua kamera yang terhubung (built-in FaceTime HD, USB webcam, Continuity Camera iPhone, Desk View, kamera eksternal). Bisa ganti device kapan saja dari toolbar.
- **Manual Exposure** — kontrol shutter speed (1/1s – 1/8000s) dan ISO dengan rentang sesuai kemampuan device.
- **Manual Focus** — slider posisi lensa 0–100% (near–far) untuk kamera yang mendukung locked focus.
- **Manual White Balance** — temperature (2500–10000 K) + tint, plus preset cepat (Tungsten / Fluorescent / Daylight / Cloudy).
- **Image adjustments** — brightness, contrast, saturation, sharpness, digital zoom (1–5×), dan mirror toggle.
- **Preset System** — simpan, terapkan, rename, hapus preset. Ikon hotkey `⌘1`–`⌘9` untuk recall instan. Preset dipersist ke `~/Library/Application Support/MacVis/presets.json`.
- **Recording** — rekam video langsung ke `~/Movies/MacVis/` dalam format `.mov`. Shortcut `⇧⌘R`.
- **Snapshot** — simpan frame saat ini sebagai PNG/JPEG (`⌘S`).
- **3-pane layout** — sidebar preset · live preview · panel kontrol.

## Cara Build

1. **Buka project di Xcode**
   - Unzip folder `MacVis`
   - Double-click `MacVis.xcodeproj`
   - Atau dari terminal: `open MacVis.xcodeproj`

2. **Pilih signing team**
   - Klik project `MacVis` di sidebar Xcode → tab `Signing & Capabilities`
   - Set `Team` ke Apple ID Anda (gratis Apple ID juga bisa untuk personal use)
   - Bundle ID default: `com.macvis.MacVis` — ganti jika perlu

3. **Run**
   - Pilih scheme `MacVis` dan target `My Mac`
   - Tekan `⌘R`
   - Saat pertama jalan, macOS akan minta izin akses kamera dan mikrofon → klik **Allow**

**Requirements:**
- macOS 13 (Ventura) atau lebih baru
- Xcode 15+
- Swift 5

## Cara Pakai

1. **Pilih device** dari menu kamera di toolbar kiri atas.
2. **Sesuaikan setting** di panel kanan — ubah mode ke "Manual" untuk membuka slider exposure/focus/white balance.
3. **Simpan preset** dengan klik tombol **Save Preset** di toolbar atau ikon `+` di sidebar preset.
4. **Recall preset** dengan klik nama preset di sidebar, atau tekan `⌘1`–`⌘9` jika sudah di-assign hotkey (klik kanan preset → Assign Hotkey).
5. **Rekam atau snapshot** lewat toolbar atau menu `Camera`.

## Catatan Kompatibilitas Manual Control

Tidak semua kamera mendukung manual control penuh:

- **MacBook built-in (FaceTime HD / Studio Display kamera)** — dukungan manual exposure & WB bervariasi per generasi. M-series umumnya mendukung manual exposure dan custom WB.
- **USB webcam (Logitech, Razer, dll)** — biasanya hanya mendukung auto. Manual focus jarang tersedia.
- **iPhone via Continuity Camera** — mendukung manual exposure, focus, dan WB penuh.
- **Kamera DSLR/mirrorless via capture card** — tampil sebagai webcam biasa, kontrolnya tergantung capture card.

Jika device tidak mendukung suatu kontrol, segmented picker akan disabled dan ada pesan "Selected device doesn't support …" — efek post-processing (brightness/contrast/saturation/sharpness/zoom/mirror) tetap selalu bekerja karena di-apply via Core Image.

## Output sebagai Virtual Camera (untuk Zoom / Meet / OBS)

macOS tidak mengizinkan aplikasi sandboxed mendaftarkan virtual camera tanpa System Extension (CMIO DAL plug-in atau Core Media IO extension). Ini memerlukan:

1. **Disable sandbox** di `MacVis.entitlements`, atau
2. **Tambah Camera Extension target** ke project (App → New Target → Camera Extension), atau
3. **Pakai OBS Virtual Camera sebagai bridge** — pilih MacVis sebagai window source di OBS, lalu Start Virtual Camera di OBS. Cara paling cepat tanpa coding tambahan.

Untuk MVP ini saya pilih opsi 3 (lewat OBS) karena Camera Extension butuh signing identity & code signing entitlements khusus yang tidak bisa di-bundle di template. Jika Anda butuh built-in virtual camera, beri tahu saya untuk menambahkan Camera Extension target.

## Struktur Project

```
MacVis/
├── MacVis.xcodeproj/
└── MacVis/
    ├── MacVisApp.swift          App entry point
    ├── ContentView.swift        Main 3-pane layout
    ├── PreviewPane.swift        Live camera preview
    ├── ControlsPane.swift       Manual control panel
    ├── PresetSidebar.swift      Preset list & hotkey UI
    ├── CameraManager.swift      AVFoundation logic
    ├── CameraSettings.swift     Settings & preset models
    ├── PresetStore.swift        Preset persistence
    ├── Info.plist
    ├── MacVis.entitlements
    └── Assets.xcassets
```

## Troubleshooting

- **"Camera access denied"** → System Settings → Privacy & Security → Camera → enable MacVis.
- **Preview hitam / kosong** → Cek device terpilih di toolbar. Klik `Camera → Refresh Devices` (`⌘R`).
- **Manual slider abu-abu** → Device tidak mendukung mode tersebut secara hardware. Pakai post-processing di section "Image".
- **Recording tidak muncul** → Cek folder `~/Movies/MacVis/`. Finder akan otomatis terbuka saat rekaman selesai.

Selamat memakai MacVis!
