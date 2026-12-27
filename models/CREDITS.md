# 3D Model Kaynakları, Lisanslar ve Optimizasyon Notları

Bu projede kullanılan tüm 3B modeller hazır `.glb`/`.gltf` varlıklarından yüklenmiş ve **Blender 4.0** ile görsel olarak iyileştirilip optimize edilmiştir (hiçbir karakter, el veya çevre modeli kod primitifleriyle üretilmemiştir).

## FPS Rigged Eller (25 Kemikli Sol & Sağ El)
- **Kaynak:** `@webxr-input-profiles/assets` (`generic-hand/left.glb`, `generic-hand/right.glb`)
- **Depo:** https://github.com/immersive-web/webxr-input-profiles
- **Lisans:** MIT License
- **v0.5.0 İyileştirme:** Exact 25 kemik korunarak 3B pahlı altın bilek manşeti ve fasetli obsidyen önkol zırhı modellendi (`y = 0.195m`), örtüşmeyen UV yerleşimi ve `512×512` anatomik opak RGB çatlak/altın/dikiş maskesi (`gauntlet_left_mask.png`, `gauntlet_right_mask.png`) ile `2,090` üçgene optimize edildi.

## Animasyonlu Düşmanlar ve Silahlar (4 İskelet Sınıfı)
- **Kaynak:** KayKit Character Pack: Skeletons 1.0 (`Skeleton_Minion.glb`, `Skeleton_Rogue.glb`, `Skeleton_Warrior.glb`, `Skeleton_Mage.glb`)
- **Eklenen Resmi Silahlar (CC0):** `Skeleton_Axe.gltf`, `Skeleton_Shield_Large_A.gltf` (Warrior), çift `Skeleton_Blade.gltf` (Rogue), `Skeleton_Staff.gltf` (Mage)
- **Depo:** https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Skeletons-1.0
- **Lisans:** Creative Commons Zero (CC0 1.0 Universal)
- **v0.5.0 İyileştirme:** Her düşman `9–10` parçadan **tek skinned mesh** (`ObsidianArmor` + `GlowingEyes`, 2 materyal slotu) hâlinde birleştirildi, başlık/pelerin/silahlar doğrudan kemiklere skin'lendi, `95` animasyondan yalnızca sınıfa özgü aktif klipler tutuldu ve ortak `obsidian_skeleton_atlas.png` (`512×512`) kullanıldı.

## Astral Tapınak Mimarisi & Kristal
- **Kaynak:** KayKit Dungeon Remastered 1.0 (`floor_tile_large`, `wall`, `wall_arched`, `wall_archedwindow_open`, `pillar`, `pillar_decorated`, `column`)
- **Depo:** https://github.com/KayKit-Game-Assets/KayKit-Dungeon-Remastered-1.0
- **Lisans:** Creative Commons Zero (CC0 1.0 Universal)
- **Tapınak Kristali:** Kenney Tower Defense Kit (`detail_crystalLarge.glb` → `crystal_sanctum.glb`, CC0) — v0.5.0'da taş/yan parçalar kaldırılıp ayna simetrik çift uçlu fasetli elmas kristale (`56` üçgen, tek mesh) dönüştürüldü.
- **v0.5.0 İyileştirme:** Görünmeyen alt yüzeyler temizlendi, planar + UV-korumalı decimation ile üçgen sayısı `%24–40` düşürüldü ve ortak `astral_dungeon_atlas.png` (`512×512`) bağlandı.
