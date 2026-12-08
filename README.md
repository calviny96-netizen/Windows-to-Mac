# Windows-to-Mac

Membuat Windows 10/11 terasa seperti macOS: **shortcut keyboard ala Mac**, Spotlight, dan tampilan, tetap **ringan** (±250 MB RAM total). Tanpa winget/Chocolatey, jadi jalan juga di Windows 10 LTSC.

## Isi

| Alat | Fungsi | RAM |
|---|---|---|
| [Kinto](https://github.com/rbreaves/kinto) + AutoHotkey v1.1 | Shortcut Mac (Cmd+C/V/Q/Tab, Cmd+←/→, dll) | ~12 MB |
| [Flow Launcher](https://github.com/Flow-Launcher/Flow.Launcher) | Pengganti Spotlight (**Alt+Space**) | ~230 MB |
| [Windhawk](https://github.com/ramensoftware/windhawk) | Mod tampilan ringan | ~17 MB |

Semua diunduh dari rilis resmi GitHub saat instalasi.

## Cara pasang

1. Unduh repo ini (Code → Download ZIP), ekstrak.
2. Buka PowerShell di folder itu, jalankan:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

3. Klik **Yes** saat muncul UAC (untuk AutoHotkey dan Windhawk).

Opsi:

```powershell
.\install.ps1 -Layout mac      # pakai keyboard Apple
.\install.ps1 -SkipFlow        # tanpa Flow Launcher
.\install.ps1 -SkipWindhawk    # tanpa Windhawk
```

## Cara pakai (layout `win`, keyboard PC biasa)

Tombol **Alt** berfungsi sebagai **Cmd**:

| Shortcut | Aksi |
|---|---|
| Alt+C / Alt+V / Alt+X | Copy / Paste / Cut |
| Alt+Q | Tutup aplikasi |
| Alt+Tab | Pindah aplikasi |
| Alt+← / Alt+→ | Awal / akhir baris |
| Alt+Space | Flow Launcher (Spotlight) |

Copy/paste di terminal ikut disesuaikan. Kinto otomatis aktif setiap login (lewat folder Startup).

## MacDock (dock buatan sendiri, ala macOS)

Dock ringan (~70 MB) di folder `dock/`: kaca transparan, ikon membesar saat kursor lewat, label nama, titik aplikasi yang sedang jalan, Trash di kanan. Dikompilasi dengan compiler C# bawaan Windows (tanpa install SDK).

```powershell
powershell -ExecutionPolicy Bypass -File .\dock\build-dock.ps1 -Install
```

Atur isi dock di `%LOCALAPPDATA%\MacDock\dock.txt` (format `Nama|Path[|fileIkon,index]`, `-` = pemisah), lalu tutup MacDock lewat Task Manager dan jalankan ulang. Taskbar Windows sebaiknya di-auto-hide (Taskbar settings → Automatically hide).

## Wallpaper

Golden Gate Bridge oleh Rich Niewiroski Jr., CC BY 2.5, [Wikimedia Commons](https://commons.wikimedia.org/wiki/File:GoldenGateBridge-001.jpg).

## Langkah manual (opsional)

- **Taskbar di atas** seperti menu bar: klik kanan taskbar → Taskbar settings → posisi **Top**.
- **Windhawk**: buka, cari mod "taskbar" atau "window corners".
- Font Inter / SF Pro dan paket ikon macOS.

## Yang sengaja tidak dipakai

- **ExplorerPatcher**: berisiko di Windows 10 LTSC 21H2.
- **macOS Transformation Pack** / tema yang mem-patch file sistem: berat dan sering rusak setelah update.
- **PowerToys lengkap**: fungsinya sudah tertutup Kinto + Flow.

## Catatan

- Beberapa shortcut bawaan Windows tertimpa (misal Win+panah untuk snap).
- Lokasi file: config Kinto di `%USERPROFILE%\.kinto`, installer di `%USERPROFILE%\Downloads\mac-setup`.

## Uninstall Kinto

```powershell
powershell -ExecutionPolicy Bypass -File .\uninstall-kinto.ps1
```

AutoHotkey, Flow Launcher, dan Windhawk dihapus lewat Settings → Apps.
