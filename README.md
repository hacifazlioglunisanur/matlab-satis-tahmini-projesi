# Walmart Mağazalarında Haftalık Satış Tahmini

MATLAB dersi grup projesi. 45 Walmart mağazasının haftalık satışları tahmin edilmiştir.

## Veri

[Walmart Dataset (Kaggle)](https://www.kaggle.com/datasets/yasserh/walmart-dataset): 6435 satır, 05.02.2010 - 26.10.2012.

## Dosyalar

| Dosya | Görevi |
|---|---|
| `veri_hazirla.m` | Veriyi kontrol eder, aykırı değerleri inceler, `temiz_veri.csv` üretir |
| `grafikler.m` | Veri analizi grafiklerini çizer |
| `agac_modeli.m` | Karar ağacı modeli ve hata analizi |
| `topluluk_modeli.m` | Rastgele orman ve LSBoost modelleri |
| `regresyon_modeli.m` | Doğrusal regresyon modeli |
| `grafikler/` | Üretilen grafikler |

## Çalıştırma

Gereksinim: MATLAB (R2025a veya üzeri) ve Statistics and Machine Learning Toolbox.

MATLAB'de proje klasörünü açıp şu sırayla çalıştırın:

1. `veri_hazirla.m`
2. `grafikler.m`
3. `agac_modeli.m`
4. `topluluk_modeli.m`
5. `regresyon_modeli.m`

## Sonuçlar

İlk 91 hafta eğitim, son 52 hafta test verisidir.

| Model | RMSE ($) | MAE ($) | R² | Yüzde hata |
|---|---|---|---|---|
| Mağaza ortalaması | 182.960 | 102.550 | 0,899 | %9,4 |
| Doğrusal regresyon | 144.390 | 101.970 | 0,937 | %12,9 |
| Karar ağacı | 111.000 | 76.752 | 0,963 | %7,6 |
| Rastgele orman | 97.266 | 69.098 | 0,971 | %7,2 |
| **LSBoost** | **97.308** | **65.399** | **0,971** | **%6,5** |

Model seçimi doğrulama hatasına göre yapılmıştır: **LSBoost**.