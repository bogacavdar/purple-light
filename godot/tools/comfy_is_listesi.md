# ComfyUI iş listesi · grafik yenileme (5 Aralık 2026)

Kural: aynı anda en çok 2 iş, sıranın sonuna eklenir (öbür projenin önüne geçmez); "ComfyUI'yi bırak" denince kuyruktaki bizim işler silinir, yeni iş verilmez; "devam" denince buradan sürer.
İş akışı: Z-Image Turbo (z_image_turbo_bf16) + qwen_3_4b (lumina2) + ae VAE + LoRA pixel_art_style_z_image_turbo (1,0), AuraFlow shift 3, 9 adım, cfg 1, euler/simple.
Çıktı klasörü: ComfyUI output/purple (oturuma bağlı klasör). İşleme: tools/zemin2x.py (dokular), tools/nesne2x.py (mor zeminli nesneler).
İşe yarayan istemler: çim "cartoon grass tufts" ve serpiştirme (tools/serpistir.py), kavak "plump teardrop". Su dokuları eskisinden kötü çıktı, kullanılmadı.

## Zemin (Çayır)
- [x] zemin2x_cim_a — düz, sıkıcı çıktı; yerine b/c
- [x] zemin2x_kum_a
- [ ] zemin2x_koyu_a · zemin2x_gol_a · zemin2x_cim_b · zemin2x_cim_c · zemin2x_deniz_a · zemin2x_sig_a

## Ağaçlar (Çayır: Elma, Armut, Kavak, Çam; her biri 3 çeşit, iki kat boy)
- [ ] agac2x_elma_0..2 · agac2x_armut_0..2 · agac2x_kavak_0..2 · agac2x_cam_0..2

## Sırada
- Çayır yerdeki şeyler ve maden kayaları (Kireçtaşı, Kumtaşı, Bakır cevheri)
- Karolar arası yumuşak geçişler (kod)
- Parçalı kahraman: önce tek yönde örnek, Boğaç'a gösterilir
