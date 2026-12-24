# Kadim Mühürler (Godot 4.3 — 3D FPS Büyü Kombinasyon Roguelike)

El işaretleriyle 4 kadim mührü kombine edip temel büyüler oluşturduğunuz ve iki eldeki temel büyüleri birleştirip (**Süpernova**, **Fırtına Duvarı**, **Kara Fırtına** vb.) düşman dalgalarına karşı savaştığınız **Godot 4.3** tabanlı birinci şahıs roguelike prototipi.

## Hemen Oyna (Windows `.exe` — Kurulumsuz)
1. Bu deponun sağındaki **Releases** bölümünden `KadimMuhurler-Windows-x64.zip` dosyasını indir.
2. Arşivi bir klasöre çıkar (`.exe` ve `.pck` dosyaları aynı klasörde kalmalı).
3. `KadimMuhurler.exe` dosyasını çalıştır.

## Godot 4.3 ile Projeyi Aç ve Düzenle
1. [Godot 4.3](https://godotengine.org/download/) sürümünü indir.
2. Project Manager üzerinden **Import** diyerek `project.godot` dosyasını seç.
3. **F5** ile doğrudan motor içinde başlat.

## Kontroller
| Tuş | İşlev |
| --- | --- |
| `Scroll` / `Orta Tık` / `1-4` | 4 Kadim Mühür arasında geçiş yap |
| `Sol Tık` (LMB) | Sol el seçili mührün parmak pozunu yapar |
| `Sağ Tık` (RMB) | Sağ el seçili mührün parmak pozunu yapar |
| `Q` | Sol elde tutulan temel büyüyü ateşler |
| `E` | Sağ elde tutulan temel büyüyü ateşler |
| `F` | **İki Eli Birleştir & Ateşle** (Kombine Büyü) |
| `WASD` · `Space` · `Shift` | Hareket · Zıpla · Atılma (Dash) |
| `Tab` / `K` | Mühür Kitabı (Keşfedilen büyüler ve tarifler) |
| `Esc` / `P` | Duraklat |

## Büyü Sistemi (2 Aşamalı Kombinasyon)
- **4 Kadim Mühür:** Kuvvet (`◈`), Alev (`▲`), Şok (`⚡`), Gölge (`◉`)
- **1. Aşama — 10 Temel Büyü (Sol Tık + Sağ Tık):** `Kinetik Dalga`, `Ateş Topu`, `Zincir Yıldırım`, `Boşluk Küresi`, `Magma Mızrağı`, `Fırtına Çekici`, `Yerçekimi Ezmesi`, `Plazma Işını`, `Cehennem Tohumu`, `Gölge Kıvılcımı`.
- **2. Aşama — Kombine Büyüler (`[F]`):** 12 özel imza kombo + tüm `10 × 10` çiftler için evrensel melez büyü birleştirici!

## 3B Model Kaynakları (Kodla Model Üretilmemiştir)
Bu projede kullanılan tüm eller, düşmanlar ve zindan yapıları hazır `.glb` dosyalarından yüklenir (`models/CREDITS.md`):
- **Rigged 25 Kemikli Eller:** `@webxr-input-profiles/assets` (MIT)
- **Animasyonlu İskelet Düşmanlar:** KayKit Character Pack: Skeletons 1.0 (CC0)
- **Zindan Arenası Modelleri:** KayKit Dungeon Remastered 1.0 (CC0)
