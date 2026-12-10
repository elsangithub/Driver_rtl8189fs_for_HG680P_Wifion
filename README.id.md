<p align="right">
  <a href="README.md">English</a> | <b>Bahasa Indonesia</b>
</p>

# Driver Wi-Fi Realtek RTL8189FS SDIO untuk FiberHome HG680-P (Armbian)

[![Release](https://img.shields.io/badge/release-v1.0.5-blue.svg)](https://github.com/elsangithub/Driver_rtl8189fs_for_HG680P_Wifion/releases)
[![Downloads](https://img.shields.io/github/downloads/elsangithub/Driver_rtl8189fs_for_HG680P_Wifion/total.svg)](https://github.com/elsangithub/Driver_rtl8189fs_for_HG680P_Wifion/releases)
[![Build & Release](https://img.shields.io/badge/build-passing-brightgreen.svg)](https://github.com/elsangithub/Driver_rtl8189fs_for_HG680P_Wifion/actions)
[![DKMS Ready](https://img.shields.io/badge/DKMS-Automated_Build-brightgreen.svg)](https://github.com/elsangithub/Driver_rtl8189fs_for_HG680P_Wifion)
[![License: GPL-2.0](https://img.shields.io/badge/License-GPL_v2-blue.svg)](LICENSE)

Driver out-of-tree Linux dengan integrasi DKMS untuk chipset Wi-Fi **Realtek RTL8189FS** (SDIO 802.11b/g/n), dirancang dan dioptimalkan secara khusus untuk STB **FiberHome HG680-P** (Amlogic S905X / Meson-GXL) yang menjalankan Linux/Armbian.

---

## 🔍 Ringkasan & Target Perangkat

- **Perangkat yang Teruji & Didukung Penuh**:
  - **FiberHome HG680-P** (Amlogic S905X / ARM64)
  - **ZTE ZXV10 B860H V2** (Amlogic S905X / ARM64)
- **Chipset Wi-Fi**: Realtek RTL8189FS / RTL8189FTV (SDIO `0x024c:0xf179`)
  - *Catatan*: `RTL8189FS` adalah nama resmi keluarga produk SDIO dari Realtek, sedangkan `RTL8189FTV` adalah kode nomor komponen IC fisik yang disolder pada motherboard ZTE B860H V2. Keduanya berbagi arsitektur silikon yang identik dan menggunakan driver yang sama.
- **Modul Kernel**: `8189fs.ko`
- **Arsitektur Didukung**: ARM64 / aarch64 (Armbian, Debian, Ubuntu)

### ⚠️ Prasyarat DTB (Device Tree Blob) Wajib

Berbeda dengan dongle USB Wi-Fi, chipset Realtek seri RTL8189 pada HG680-P dan B860H tersolder langsung pada motherboard dan terhubung melalui jalur **SDIO internal** (`mmc@70000`). Modul ini mewajibkan kernel Linux untuk mengontrol urutan kelistrikan GPIO reset/daya (`sdio-pwrseq`) dan sinyal clock referensi 32.768 kHz (`wifi32k`) saat proses *booting*.

> [!IMPORTANT]
> **JANGAN PERNAH MENUKAR BERKAS DTB ANTARA HG680-P DAN B860H!**
> Meskipun kedua STB sama-sama menggunakan SoC Amlogic S905X, jalur fisik pin GPIO reset Wi-Fi pada motherboard keduanya **berbeda jalur**:
> - **FiberHome HG680-P**: Menggunakan pin reset **offset `0x55`** $\rightarrow$ wajib pakai `meson-gxl-s905x-hg680p.dtb`.
> - **ZTE B860H V2**: Menggunakan pin reset **offset `0x4c`** $\rightarrow$ wajib pakai `meson-gxl-s905x-b860h.dtb`.
>
> Jika Anda salah menggunakan DTB (misalnya memakai DTB HG680-P di B860H, atau memakai DTB generik `meson-gxl-s905x-p212.dtb`), pin reset Wi-Fi tidak akan dipicu. Chipset akan tetap mati tanpa daya, `cat /sys/bus/sdio/devices/*/device` akan bernilai kosong, dan interface `wlan0` tidak akan pernah muncul meskipun driver terpasang.

#### Konfigurasi DTB Sesuai Perangkat Anda:

1. **Untuk FiberHome HG680-P**:
   * **Berkas DTB (Standar / Semua Kernel)**: `meson-gxl-s905x-hg680p.dtb` *(mode polling, aman untuk Linux 5.x & 6.1 awal)*
   * **Unduh dari Aset Rilis**:
     ```bash
     sudo wget -O /boot/dtb/amlogic/meson-gxl-s905x-hg680p.dtb https://github.com/elsangithub/Driver_rtl8189fs_for_HG680P_Wifion/releases/download/v1.0.5/meson-gxl-s905x-hg680p.dtb
     ```
   * **Konfigurasi Boot** (pada `/boot/uEnv.txt`):
     ```text
     FDT=/dtb/amlogic/meson-gxl-s905x-hg680p.dtb
     ```
   * **Varian Opsional untuk Linux 6.2+ / 6.18+ (`cap-sdio-irq`)**: `dtb/meson-gxl-s905x-hg680p-cap-sdio-irq.dtb` *(tersedia di folder `dtb/` repositori; mengaktifkan hardware SDIO IRQ tanpa polling `ksdioirqd` untuk latensi lebih rendah dan throughput lebih tinggi — jangan digunakan pada Linux 5.x atau 6.1 awal tanpa patch)*:
     ```bash
     sudo wget -O /boot/dtb/amlogic/meson-gxl-s905x-hg680p-cap-sdio-irq.dtb https://github.com/elsangithub/Driver_rtl8189fs_for_HG680P_Wifion/raw/main/dtb/meson-gxl-s905x-hg680p-cap-sdio-irq.dtb
     ```

2. **Untuk ZTE ZXV10 B860H V2**:
   * **Berkas DTB**: `meson-gxl-s905x-b860h.dtb` *(bawaan Armbian / tersedia di folder `dtb/` repositori)*
   * **Konfigurasi Boot** (pada `/boot/uEnv.txt`):
     ```text
     FDT=/dtb/amlogic/meson-gxl-s905x-b860h.dtb
     ```

### Cara Memeriksa DTB & Deteksi Chipset Wi-Fi di STB:
Jalankan perintah berikut di terminal STB Anda sebelum melakukan instalasi:
```bash
# 1. Pastikan model DTB sesuai dengan perangkat Anda
cat /proc/device-tree/model
# Output pada HG680-P : FiberHome HG680-P (atau "FiberHome HG680-P (SDIO IRQ)")
# Output pada B860H   : ZTE B860H

# 2. Pastikan chipset RTL8189 menerima daya dan terdeteksi di bus SDIO
cat /sys/bus/sdio/devices/*/device 2>/dev/null
# Output wajib: 0xf179 (Device ID resmi Realtek RTL8189FS / RTL8189FTV)
```
Jika `0xf179` terdeteksi, konfigurasi hardware dan DTB Anda sudah benar, dan paket DKMS ini (`rtl8189fs-dkms`) akan langsung mengaktifkan antarmuka Wi-Fi secara optimal.

---

## 🚀 Fitur Utama

- **Siklus Hidup DKMS Otomatis**: Otomatis mengompilasi dan mengaitkan modul driver dengan header kernel Linux yang terpasang di sistem.
- **Tuning Manajemen Daya (Power Save)**: Menonaktifkan mode hemat daya agresif (`rtw_power_mgnt=0`, `rtw_ips_mode=0`) via modprobe untuk mencegah drop paket dan putus koneksi secara tiba-tiba.
- **Strict Namespacing**: Menghindari konflik kepemilikan paket di sistem global menggunakan identitas unik `rtl8189fs-*` dan `99-rtl8189fs-*`.
- **Optimasi IRQ & RPS**: Skrip udev khusus (`rtl8189fs-irq-tune.sh`) mendistribusikan beban paket jaringan antar core CPU untuk throughput maksimal dan latensi rendah.
- **Packaging Debian Turnkey**: Berkas tunggal `.deb` memasang seluruh kebutuhan tanpa kompilasi manual.

---

## 📦 Panduan Instalasi

### Opsi 1: Instalasi Cepat via Paket Biner `.deb` (Direkomendasikan)

Unduh dan pasang paket rilis terbaru dari GitHub Releases:

```bash
# 1. Pasang paket dependensi (DKMS, peralatan build & wget)
sudo apt update
sudo apt install -y dkms build-essential wget

# 2. Verifikasi ketersediaan kernel headers
ls -d /usr/src/linux-headers-$(uname -r)

# 3. Unduh paket rilis
wget https://github.com/elsangithub/Driver_rtl8189fs_for_HG680P_Wifion/releases/download/v1.0.5/rtl8189fs-dkms_1.0.5_all.deb

# 4. Pasang paket ke sistem
sudo dpkg -i rtl8189fs-dkms_1.0.5_all.deb
```

### Opsi 2: Kompilasi dan Buat Paket Debian Lokal

Untuk membangun paket biner `.deb` langsung dari kode sumber:

```bash
# Clone repositori
git clone https://github.com/elsangithub/Driver_rtl8189fs_for_HG680P_Wifion.git
cd Driver_rtl8189fs_for_HG680P_Wifion

# Buat paket .deb
chmod +x build-deb.sh
./build-deb.sh

# Pasang paket hasil kompilasi
sudo dpkg -i rtl8189fs-dkms_1.0.5_all.deb
```

### Opsi 3: Menyambungkan Wi-Fi Setelah Install via LAN (atau Upgrade Hanya via Wi-Fi)

Jika Anda memasang paket melalui **kabel LAN (Ethernet)**, hubungkan STB ke Wi-Fi dengan NetworkManager:

```bash
# Pindai jaringan Wi-Fi yang tersedia
nmcli device wifi list

# Hubungkan ke SSID Anda
sudo nmcli device wifi connect "<SSID>" password "<PASSWORD>"

# Cek alamat IP wlan0
ip -br addr show wlan0
```

> [!WARNING]
> **Upgrade lewat SSH Wi-Fi (`wlan0`) tanpa kabel LAN?** Jangan menjalankan `dpkg -P` atau `dpkg -i` langsung di sesi SSH Wi-Fi, karena restart driver akan memutus SSH di tengah proses. Unduh langsung ke `/root/` dan jalankan terisolasi via `systemd-run`:
> ```bash
> sudo wget -P /root https://github.com/elsangithub/Driver_rtl8189fs_for_HG680P_Wifion/releases/download/v1.0.5/rtl8189fs-dkms_1.0.5_all.deb
> sudo systemd-run --unit=rtl8189fs-upgrade bash -c 'dpkg -i /root/rtl8189fs-dkms_1.0.5_all.deb && rm -f /root/rtl8189fs-dkms_1.0.5_all.deb && sleep 2 && sync && reboot'
> ```
> Setelah perintah di atas dikirim, tunggu pasif minimal **10 menit** (DKMS mengompilasi dengan `-j2` untuk menjaga suhu CPU sebelum auto-reboot) dan jangan mencabut adaptor sebelum STB selesai menyala kembali.

---

## 🛠️ Verifikasi & Diagnostik

Periksa status registrasi modul di DKMS:
```bash
dkms status -m rtl8189fs
```

Pastikan modul driver telah dimuat oleh kernel:
```bash
lsmod | grep 8189fs
```

Periksa log kernel terkait driver:
```bash
sudo dmesg | grep -i 8189fs
```

---

## 📄 Lisensi
Proyek ini dilisensikan di bawah GNU General Public License v2.0 (GPL-2.0).
