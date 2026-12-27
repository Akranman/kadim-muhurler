# Kadim Mühürler (Godot 4.3 — Ultra FPS & Astral Obsidian Edition)

El işaretleriyle 4 kadim mührü kombine edip temel büyüler oluşturduğunuz ve iki eldeki temel büyüleri birleştirip (**Süpernova**, **Fırtına Duvarı**, **Kara Fırtına** vb.) düşman dalgalarına karşı savaştığınız **Godot 4.3 (`GL Compatibility` / OpenGL 3.3)** tabanlı birinci şahıs roguelike oyunu.

## Hemen Oyna (Windows `.exe` — Kurulumsuz)
1. Bu deponun sağındaki **Releases** bölümünden `KadimMuhurler-Windows-x64.zip` dosyasını indir.
2. Arşivi bir klasöre çıkar (`.exe` ve `.pck` dosyaları aynı klasörde kalmalı).
3. `KadimMuhurler.exe` dosyasını çalıştır (**`GL Compatibility`** motoru ile eski/entegre ekran kartlarında bile akıcı çalışır; daha fazla FPS için **`F3`** ile **`Ultra Performans`** moduna geç).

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
| `Q` | Sol elde tutulan temel büyüyü ateşler (boşsa `Mühür Kıvılcımı`) |
| `E` | Sağ elde tutulan temel büyüyü ateşler (boşsa `Mühür Kıvılcımı`) |
| `F` / `R` | **İki Eli Birleştir & Ateşle** (Kombine Büyü) |
| `WASD` · `Space` · `Shift` | Hareket · Zıpla · Atılma (Dash) |
| `F3` | Grafik Kalitesi Değiştir (`Ultra Performans / Dengeli / Yüksek / Ultra`) |
| `Tab` / `K` | Mühür Kitabı (Keşfedilen büyüler, reaksiyonlar ve tarifler) |
| `Esc` / `P` | Duraklat |

## v0.7.0 10 Benzersiz Büyü, Çift Fazlı Füzyon & Canlı Tarif Sistemi
- **10 Farklı Fiziksel Mekanik (`scripts/SpellSystem.gd`, `scripts/SpellDefinitions.gd`):** Tüm temel büyüler birbirinin kopyası olmaktan çıkarıldı:
  - `Kinetik Dalga`: Düşman büyüsünü yansıtan geniş şok duvarı (`deflect_bolts_in_box`) + saldırı iptali.
  - `Ateş Topu`: Eğri (parabolik) yerçekimli bomba → dikey ateş sütunu + `4.5s` yanan lav havuzu (`spell_zone.gdshader`).
  - `Zincir Yıldırım`: Çatallı çoklu yıldırım + düşmanları birbirine bağlayan `0.65s` canlı elektrik bağı.
  - `Boşluk Küresi`: Arenada yürüyerek düşmanları sürükleyen kara delik + eğik yörünge halkası + zemin girdabı.
  - `Magma Mızrağı`: `74 m/s` prosedürel 3B mızrak (`ImmediateMesh`) + delici hat + havada kalan kor izi.
  - `Fırtına Çekici`: Nişan alınan zeminde dönen şimşek sigili → `18m` gökten inen yıldırım sütunu (`spell_pillar.gdshader`) + havaya fırlatma.
  - `Yerçekimi Ezmesi`: Çift fazlı (`0.48s` havaya kaldırma → `-22 m/s` yere çarpma) + `%65` yavaşlatma.
  - `Plazma Işını`: Çift ters dönen sarmal (helix) şeritli `1.15s` takip eden ışın.
  - `Cehennem Tohumu`: Yapışan kızıl kafes + çeken bağlar + ölünce yakındaki düşmana bulaşma (`contagion`).
  - `Gölge Kıvılcımı`: Yanlardan kavisli `S` çizerek dalan 5 prosedürel gölge hançeri.
- **4 Farklı Hızlı Atış (`Q`/`E` boş el):** `KUVVET` (kısa menzil itme/yansıtma), `ALEV` (eğri kor), `ŞOK` (anında hitscan şok), `GÖLGE` (çeken kanca).
- **Çift Fazlı Füzyon & İmza Şovları:** Modüler birleşimler `[A delivery] + [B payload]` çalıştırır; `Güneş Meteoru` gökten çapraz iner, `Süpernova` vakumlayıp havaya kaldırır ve lav krateri açar.
- **Canlı Tarif Önizlemesi & Düşman Göstergeleri (`scripts/HudController.gd`):** Tek el mühürlendiğinde karşı kanatta **`RMB → <Büyü>` / `LMB → <Büyü>`** önizlemesi görünür; hasarlı/işaretli düşmanların üstünde havuzlanmış (`16` slot) can ve element işaret çubukları çıkar. Eldeki büyüler türe göre görsel olarak farklılaşır (`HandsViewModel.gd`).

## v0.6.0 Karakter, El Görünürlüğü & Savaş/Büyü Sistemi Sıfırdan Yeniden Tasarımı
- **Hero-Stage 3/4 El Pozları & Tam Parmak Okunabilirliği (`scripts/HandsViewModel.gd`):** Tüm 9 el pozu `_make_hand_basis` ile `det > 0` garantili 3/4 kamera açısına taşındı; parmaklar artık üst üste binmeden ve alevler tarafından kapatılmadan net seçiliyor (`KUVVET`: 5 parmak açık avuç + cyan rün halkası, `ALEV`: dik 2 parmak kılıç mührü + kemik takipli parmak ucu alevi, `ŞOK`: çapraz boynuz çatalı + `index-tip ↔ pinky-tip` canlı yıldırım arkı, `GÖLGE`: avuç içi karanlık vakum küresi). Kompakt el alevleri mühür sırasında `amount_ratio=0.20` ile kısılıyor.
- **Sıfırdan Savaş, Reaksiyon & Akış Sistemi (`scripts/SpellSystem.gd`, `scripts/SpellDefinitions.gd`):** Gerçek 3B hacimsel küre (`shaders/spell_orb.gdshader`) ve yatay hilal şok dalgası (`shaders/spell_wave.gdshader`), **`Q`/`E` Hızlı Mühür Kıvılcımı** (`0.28s`), **`0.14s` Füzyon Giriş Tamponu**, 4 **Element Reaksiyonu** (`AŞIRI YÜK!`, `PARÇALANMA!`, `TUTULMA!`, `ARK FIRTINA!`), **`Kadim Akış`** kombo çarpanı (`1.0× → 1.65×`) ve öldürmede **%35 Dash bekleme iadesi** eklendi.
- **Tok Hareket, Gerçek Zamanlı Hitstop & Yeni Ses Motoru:** `PlayerController.gd` (`8.4 m/s`, coyote time `0.12s`, jump buffer `0.12s`, `19.5 m/s` dash, geri tepme/FOV kick), `EnemyUnit.gd` (`0.32s` saldırı telgrafı + element işaretleri + yukarı savurma) ve `SoundEngine.gd` (`44100 Hz`, 12 kanal katmanlı prosedürel SFX) sıfırdan yenilendi.
- **Diegetik Crosshair Kanatları & Açık Alt Köşeler (`scripts/HudController.gd`):** `SOL | + | SAĞ` nişangâh kanatları, birleşime hazır **`[F] BİRLEŞTİR`** kapsülü ve ince alt-orta 4-mühür çubuğu ile sol/sağ alt köşeler 3B eldiven ve manşetler için tamamen açıldı.

## v0.5.0 Model & Görsel Sistem Overhaul (Blender 4.0 Pipeline)
- **Hero FPS Eldivenler (`models/hands/{left,right}.glb`, `2,090` üçgen):** Exact 25 WebXR kemiği korunarak (`0.00000m` kemik sapması) **3B pahlı altın bilek manşeti** ve dirseğe uzanan **fasetli obsidyen önkol zırhı** (`y = 0.195m`) Blender 4.0'da modellendi. Örtüşmeyen UV yerleşimi üzerine `512×512` opak RGB anatomik çatlak/altın/dikiş maskeleri (`gauntlet_{left,right}_mask.png`) bake edildi; el alevleri `stylized_flame_atlas.png` (`256×256` SDF cel cutout, `10` parçacık) ile çizgi roman netliğine kavuştu.
- **Düşman İskeletler & Resmi KayKit Silahlar (`18.8 MB → 2.1 MB`, `2,082–2,482` üçgen):** 4 sınıfın tamamı (`Skeleton_Minion`, `Skeleton_Rogue`, `Skeleton_Warrior`, `Skeleton_Mage`) `9–10` parçadan **tek skinned mesh** (`ObsidianArmor` + `GlowingEyes`, 2 materyal slotu) olarak birleştirildi; Warrior'a dik hizalı `Axe + Shield_Large_A`, Rogue'a çift `Blade`, Mage'e dik `Staff` kemiklere skin'lenerek eklendi. `95` animasyon yerine sınıfa özgü `6–7` klip tutuldu ve ortak `obsidian_skeleton_atlas.png` + sınıf bazlı paylaşımlı materyal kullanıldı.
- **Astral Tapınak & Fasetli Elmas Kristal (`models/dungeon/*.glb`, `astral_dungeon_atlas.png`):** Taş/yan parçaları temizlenen `crystal_sanctum.glb`, **42 üçgenlik keskin çift uçlu elmas kristal** olarak yeniden üretildi. Zemin **`188 → 48` üçgene (−%74,5)**, duvar ve sütunlar **%18–48** azaltıldı; `FramingArchesMM` ve kalabalık prop'lar temizlenerek `ss.png` stili **açık gökyüzlü kemerler, zemin kristal haleleri ve alacakaranlık arduaz paletine** geçildi.
- **0-Döngü `ss.png` Shaderları & Performans:** `obsidian_gauntlet.gdshader` (`0` döngü, `0` trig), `astral_sanctuary_stone.gdshader` (`fwidth()` AA ince zemin çemberi + `4m` taş derzi), `astral_sky.gdshader` (küp yüzü dairesel yıldızlar), `sanctum_crystal.gdshader`, `godray_shaft.gdshader` ve menüde `SubViewport.UPDATE_DISABLED`. **1280×720 CPU Mesa OpenGL3:** `BENCH_MS` `17318 → 7280 ms` (**2.38× hızlı**), menü `prims` `156,306 → 42,922` (**−%72,5**), `draws` `117 → 57` (**−%51,3**).

## v0.4.0 Aşırı FPS Optimizasyonu (Ultra FPS Edition)
- **`GL Compatibility` (OpenGL 3.3) Render Hattına Geçiş:** `Forward+` Vulkan + 3B hacimsel sis froxel hesaplamaları kaldırıldı; hem tümleşik GPU'larda hem düşük donanımlarda büyük hız artışı sağlandı. `SkyShaderGLES3` uyumluluğu için yıldız katmanına `TIME` parametresi taşındı.
- **Işık & Gölge Çöküşünü Bitirme (`20 → 5` Işık):** Sahnede yalnızca `1` gölge atan `DirectionalLight3D` (`SHADOW_ORTHOGONAL`, `45m`) + `4` gölgesiz kristal `OmniLight3D` bırakıldı. `4` ağır `SpotLight3D` yerine unshaded **`godray_shaft.gdshader`** `QuadMesh` ışık hüzmeleri, `12` meşale ışığı yerine parıltı `Sprite3D`'leri kullanıldı; el görünümünde `3 → 1` yönlü ışık + `0` avuç içi ışığı ve normal mermilerde ışıksız (`is_fus` füzyon hariç) tasarım.
- **`4×` Daha Az Zemin, `2×` Daha Az Duvar & `MultiMeshInstance3D` Batching:** Arena `12×12` zemin (`8m`) ve kenar başına `12` duvar ile kuruldu; meşale, kaide, şamdan, sütun, kemer, sandık, varil ve burçlar **`MultiMeshInstance3D`** ile toplu çizime alındı. Düşmanlar tek geçişli Fresnel mürekkep dış hatla gölgesiz çizilir (geometri yükü yarıya indi).
- **`0` Döngülü Shaderlar & Hazır Dokular:** Eldiven Voronoi çatlakları açılışta bir kez üretilen **`128×128` kesintisiz `crack_tex`** dokusundan okunur; zemin dönüşüm çemberi polar katlama (`mod`) ile `0` döngüye, el alevleri `2` `noise2()` çağrısına indirildi.
- **Parçacık & Efekt Sınırları:** Yıldız tozu `120`, kristal kıvılcım `18×4`, el alevi `14`, avuç kıvılcım `12`, mermi izi `0.15s`, eşzamanlı patlama limiti `14`.
- **`Ultra Performans` Modu (`F3`):** `%75` 3B çözünürlük ölçeği, bloom/gölge/tanrı ışını kapalı.

## v0.3.1 Performans & FPS Optimizasyonu
- **Gölge & Işık Optimizasyonu:** `32` gölge geçişi (4 kristal × 6 küp yüzey + 4 spot + 4 ay split) → **`2` gölge geçişine** indirildi (`SHADOW_PARALLEL_2_SPLITS`, `64m`, gölgesiz hacimsel tanrı ışınları ve kristaller).
- **Varsayılan `Dengeli` Profil (`Forward+`):** Ağır `SDFGI`, `SSIL`, `SSR`, `SSAO` ve `TAA` / `4× MSAA` varsayılandan çıkarıldı; hacimsel sis `64×64` temporal reprojection'a alındı, `HandsViewModel` üzerindeki çift tam-ekran HDR Bloom kaldırıldı.
- **Shader & Parçacık Hızlandırma:** Eldivenlerdeki `54` döngülü 3B Voronoi yerine kesintisiz **`9` döngülü silindirik 2B Voronoi**, zemin dönüşüm çemberinde `r < 15.6m` erken çıkışı (~%85 piksel tasarrufu), alevlerde 2 oktav FBM, önbelleklenen taş/dış hat materyalleri ve dengelenmiş GPU parçacık sayıları (`320` yıldız tozu, `36` kristal kıvılcım, `24` avuç kıvılcım).
- **Canlı Grafik Ayarı (`[F3]` / Menü) ve FPS Sayacı:** Sağ üstte canlı FPS göstergesi ve oyun içi **`F3`** tuşu / menü butonlarıyla anında **`Performans / Dengeli / Yüksek / Ultra`** geçişi.

## v0.3.0 Yenilikleri — Astral Obsidian & GPU Ultra
- **Obsidyen & Altın Bileklikli Büyücü Eldivenleri (`shaders/obsidian_gauntlet.gdshader`):** 25 kemikli WebXR elleri; kalınlığı yükseltilmiş fırçalanmış altın bilek manşeti, Voronoi lav çatlakları, önkol enerji kanalları, çizgi roman mürekkep dış hattı (`ink_outline.gdshader`) ve **`GPUParticles3D` stilize el alevleri** (`hand_flame.gdshader`) ile tamamen yenilendi. Seçilen mühre göre lav/enerji rengi dinamik olarak değişir.
- **Astral Tapınak & Devasa Zemin Dönüşüm Çemberi (`shaders/astral_sanctuary_stone.gdshader`):** 96m × 96m arena, `ss.png` stilinden esinlenilerek gece laciverti-arduaz taşlara ve altın mimari şeritlere büründürüldü. Merkezde parlayan altıgen yıldızlı transmutasyon çemberi, kuzey/güney ekseninde 12 kollu ışıklı gül pencere mandalası (`mandala_window.gdshader`), mavi sancaklar ve **4 adet yüzen kehribar tapınak kristali** (`crystal_sanctum.glb`, `sanctum_crystal.gdshader`, ikiz beyaz yörünge halkaları + gölge atan kehribar ışık + 120 GPU kıvılcım) eklendi.
- **Astral Obsidyen Düşmanlar (`shaders/astral_enemy.gdshader`):** Tüm iskelet sınıfları parlak gece-laciverti obsidyen zırh, sınıf renginde parlayan rün damarları ve mürekkep dış hat ile yeniden stilize edildi.
- **Tam GPU `Forward+` Vulkan Hattı:** `SDFGI`, `SSAO`, `SSIL`, `SSR`, `Volumetric Fog` + 4 diyagonal tanrı ışını `SpotLight3D`, `4096×4096` yumuşak gölgeler, `4× MSAA` + `TAA` + `FXAA`, HDR Bloom, `16×` anizotropik filtreleme ve `1.200+` GPU tabanlı yıldız tozu parçacığı.
- **Colab GPU Ultra 3B Fabrikası (`tools/colab/Kadim_Muhurler_3D_GPU_Factory.ipynb`):** `ss.png` referans alınarak üretilen 3 konsept çizim (`gauntlet_hand_concept.png`, `astral_guardian_concept.png`, `sanctum_altar_concept.png`) Drive `inputs/` klasörüne yüklendi; defter varsayılan `ENABLE_TEXTURE_PAINT = True`, `OCTREE_RESOLUTION = 384`, `NUM_INFERENCE_STEPS = 50`, `TARGET_FACES = 24000` ve hazır `PRESET_ASSET` seçimiyle güncellendi.

## Google Colab GPU 3B Model & Animasyon Fabrikası (Yol 1)
1. Google Colab'da `Kadim_Muhurler_3D_GPU_Factory.ipynb` defterini aç (**T4 / L4 / A100 GPU** seç).
2. Hücre 3'te `PRESET_ASSET` seç (`obsidian_gauntlet_left`, `obsidian_gauntlet_right`, `astral_guardian`, `sanctum_crystal_altar`) ve hücreleri sırayla çalıştır.
3. Yeni `.glb` modellerini projeye çekmek için:
   ```bash
   python tools/sync_drive_models.py --local-drive-dir "G:/My Drive/KadimMuhurler-3D-Factory/exports" --import-godot
   ```

## 3B Model Kaynakları (Kodla Model Üretilmemiştir)
Tüm eller, düşmanlar, zindan yapıları ve tapınak kristalleri hazır `.glb` dosyalarından yüklenir (`models/CREDITS.md`):
- **Rigged 25 Kemikli Eller:** `@webxr-input-profiles/assets` (MIT)
- **Animasyonlu İskelet Düşmanlar:** KayKit Character Pack: Skeletons 1.0 (CC0)
- **Zindan Arenası Modelleri:** KayKit Dungeon Remastered 1.0 (CC0)
- **Tapınak Kristali:** Kenney Tower Defense Kit (`crystal_sanctum.glb`, CC0)
