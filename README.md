# Windows-to-Mac

Membuat Windows 10/11 terasa seperti macOS: **shortcut keyboard ala Mac**, Spotlight, **dock**, **Explorer dengan tab**, dan wallpaper Golden Gate, tetap **ringan** (±350 MB RAM total). Tanpa winget/Chocolatey, jadi jalan juga di Windows 10 LTSC.

## Isi

| Alat | Fungsi | RAM |
|---|---|---|
| [Kinto](https://github.com/rbreaves/kinto) + AutoHotkey v1.1 | Shortcut Mac (Cmd+C/V/Q/Tab/Space, Cmd+←/→, dll) | ~12 MB |
| [Flow Launcher](https://github.com/Flow-Launcher/Flow.Launcher) | Pengganti Spotlight | ~230 MB |
| **MacDock** (folder `dock/`, buatan sendiri) | Dock ala macOS | ~75 MB |
| [QTTabBar](https://github.com/indiff/qttabbar) | Tab di File Explorer (folder baru = tab, bukan jendela baru) | menempel di Explorer |
| [Windhawk](https://github.com/ramensoftware/windhawk) | Mod tampilan (kebanyakan mod khusus Win11) | ~17 MB |
| Wallpaper Golden Gate | Wikimedia Commons, CC BY 2.5 | - |

Semua alat pihak ketiga diunduh dari rilis resmi GitHub saat instalasi.

## Cara pasang

1. Unduh repo ini (Code → Download ZIP), ekstrak.
2. Buka PowerShell di folder itu, jalankan:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

3. Klik **Yes** setiap muncul UAC (AutoHotkey, Windhawk, QTTabBar).
4. Tab Explorer diaktifkan otomatis. Kalau bar tab belum muncul: buka File Explorer → tab **View** → panah kecil di bawah **Options** → centang **QTTabBar**.

> Jalankan perintah di atas **dari dalam folder repo**. Cara gampang: buka folder hasil ekstrak (biasanya `Windows-to-Mac-main`) di Explorer, klik address bar, ketik `powershell`, Enter.

Opsi (bisa digabung):

```powershell
.\install.ps1 -Layout mac       # pakai keyboard Apple
.\install.ps1 -SkipFlow         # tanpa Flow Launcher
.\install.ps1 -SkipWindhawk     # tanpa Windhawk
.\install.ps1 -SkipTabs         # tanpa QTTabBar
.\install.ps1 -SkipDock         # tanpa MacDock
.\install.ps1 -SkipWallpaper    # tanpa ganti wallpaper
```

Script aman dijalankan ulang; alat yang sudah terpasang dilewati.

## Cara pakai (layout `win`, keyboard PC biasa)

Tombol **Alt** berfungsi sebagai **Cmd**:

| Shortcut | Aksi |
|---|---|
| Alt+C / Alt+V / Alt+X | Copy / Paste / Cut |
| Alt+Q | Tutup aplikasi |
| Alt+Tab | Pindah aplikasi |
| Alt+← / Alt+→ | Awal / akhir baris |
| Alt+Space | Spotlight (Flow Launcher) |

Copy/paste di terminal ikut disesuaikan. Kinto otomatis aktif setiap login (lewat folder Startup).

## MacDock

Dock ringan di folder `dock/`, ditulis dalam C# (WPF) dan dikompilasi dengan compiler bawaan Windows, tanpa install SDK.

- Kaca transparan, sudut membulat, bayangan
- Ikon membesar saat kursor lewat, label nama di atas ikon
- Titik di bawah aplikasi yang sedang berjalan, animasi memantul saat diklik
- Trash di ujung kanan
- Memesan ruang di bawah layar (AppBar), jadi jendela yang di-maximize berhenti tepat di atas dock
- Taskbar Windows di-auto-hide oleh installer

Pasang/rebuild dock saja:

```powershell
powershell -ExecutionPolicy Bypass -File .\dock\build-dock.ps1 -Install
```

Atur isi dock di `%LOCALAPPDATA%\MacDock\dock.txt`:

```
Nama|Path[|fileIkon,index]
-                      (pemisah)
```

`%VARIABEL%` boleh dipakai. Aplikasi `.exe` yang tidak ada di PC otomatis dilewati. Setelah mengedit, tutup MacDock lewat Task Manager lalu jalankan `%LOCALAPPDATA%\MacDock\MacDock.exe`.

## Yang sengaja tidak dipakai

- **Nexus Dock**: sudah dicoba, tampilannya kurang rapi, diganti MacDock.
- **ExplorerPatcher**: berisiko di Windows 10 LTSC 21H2.
- **Tombol close di kiri**: tidak bisa rapi di semua aplikasi Windows 10 tanpa patch sistem.
- **macOS Transformation Pack** / tema yang mem-patch file sistem: berat dan sering rusak setelah update.
- **PowerToys lengkap**: fungsinya sudah tertutup Kinto + Flow.

## Catatan

- Beberapa shortcut bawaan Windows tertimpa (misal Win+panah untuk snap).
- Fullscreen sungguhan (F11, video, game) tetap menutupi dock, sama seperti di Mac.
- Lokasi file: config Kinto di `%USERPROFILE%\.kinto`, MacDock di `%LOCALAPPDATA%\MacDock`, installer di `%USERPROFILE%\Downloads\mac-setup`.

## Uninstall

```powershell
powershell -ExecutionPolicy Bypass -File .\uninstall-kinto.ps1
```

MacDock: matikan di Task Manager, hapus `%LOCALAPPDATA%\MacDock` dan shortcut `MacDock` di folder Startup (`shell:startup`).
AutoHotkey, Flow Launcher, QTTabBar, dan Windhawk dihapus lewat Settings → Apps.

## Kredit

- Wallpaper: Golden Gate Bridge oleh Rich Niewiroski Jr., CC BY 2.5, [Wikimedia Commons](https://commons.wikimedia.org/wiki/File:GoldenGateBridge-001.jpg).
- [Kinto](https://github.com/rbreaves/kinto), [Flow Launcher](https://github.com/Flow-Launcher/Flow.Launcher), [QTTabBar](https://github.com/indiff/qttabbar), [Windhawk](https://github.com/ramensoftware/windhawk), [AutoHotkey](https://github.com/AutoHotkey/AutoHotkey).
