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

## v0.2.0 Yenilikleri
- **Kamera & Karakter Fiziği Düzeltmesi:** Menü yörünge kamerası oyuncu kamerasından tamamen ayrıldı (`MenuCamera3D`); fare çevrildiğinde kameranın dev daire çizip duvarlardan geçmesi çözüldü. `_head_pivot` yürüyüş salınımı, zıplama/iniş eğilmesi, yana adım yatması ve atılma (Dash) FOV tepkisi eklendi.
- **Fizik Katmanları:** Arena (`1`), Oyuncu (`2`) ve Düşman (`4`) çarpışma katmanları ayrıldı; düşmanların oyuncuyu sertçe itmesi önlendi.
- **Yenilenen El & Parmak Animasyonları:** Başparmak kıvrım ekseni düzeltildi, 2. mührün 0ms'de kaybolması yerine **İkili Mühür Tutuş + Rezonans Kavuşma (`0.54s`)** koreografisi, aktif büyü tutma avuç beşiği (`cradle`), `[Q]/[E]` tekli ve `[F]` çift elli patlama pozları, dönen mühür rün halkası ve hareket/dash el tepkileri eklendi.
- **96m × 96m Büyük Çok Bölgeli Zindan Arenası:** `MultiMeshInstance3D` ile tek çizim çağrısında 576 zemin taşı, kemerli/pencereli duvarlar, sütunlu koridorlar, 16 meşale ve 12 uzak doğuş noktası.
- **Kalın 3B Şerit Işınlar & Nişangâh Yakınsaması:** `PRIMITIVE_TRIANGLE_STRIP` çift katmanlı yıldırım/plazma şeritleri ve 65m raycast nişangâh yakınsaması.

## Google Colab GPU 3B Model & Animasyon Fabrikası (Yol 1)
Yeni özel düşmanlar, eldiven/el modelleri veya zindan eşyalarını GPU'da üretip doğrudan oyuna aktarmak için:
1. `tools/colab/Kadim_Muhurler_3D_GPU_Factory.ipynb` defterini Google Colab'da aç (`T4 GPU` seç).
2. Hücreleri çalıştırarak `Hunyuan3D-2mini` + **Headless Blender 4.2** ile Godot uyumlu, iskelet/animasyon bağlı `.glb` dosyalarını Google Drive'daki `KadimMuhurler-3D-Factory/exports/` klasörüne üret.
3. Yeni modelleri projeye çekmek için:
   ```bash
   python tools/sync_drive_models.py --local-drive-dir "G:/My Drive/KadimMuhurler-3D-Factory/exports" --import-godot
   ```
   (veya bulutta `python tools/sync_drive_models.py --use-gdrive-cli --import-godot`).
