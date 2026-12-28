% regresyon_modeli.m - Doğrusal regresyon (fitlm) ile haftalık satış tahmini
% Girdi: temiz_veri.csv   Çıktı: grafikler/8_regresyon_gercek_tahmin.png
% Veri bölme agac_modeli.m ile aynıdır, sonuçlar karşılaştırılabilir.
% Girdilerde tek fark: Holiday_Flag ana modelde yok (nedeni aşağıda).
clear; clc; close all;

%% Veriyi oku ve hazırla
T = readtable('temiz_veri.csv');
T.HaftaNo = max(T.HaftaNo, 2);       % 1. haftayı 2 ile birleştir
T.HaftaNo = categorical(T.HaftaNo);  % her hafta ayrı bir etki alsın
T.Store   = categorical(T.Store);    % mağaza numarası büyüklük değil, etiket

%% Eğitim ve test verisi (zamana göre, rastgele değil)
tarihler = unique(T.Date);
sinir  = tarihler(end-51);           % son 52 hafta test
egitim = T(T.Date < sinir, :);
test   = T(T.Date >= sinir, :);
fprintf('Eğitim: %d satır, test: %d satır, test başlangıcı: %s\n', ...
    height(egitim), height(test), string(sinir, 'yyyy-MM-dd'));

%% Doğrusal regresyon
% Eğitimde tatiller hep aynı haftalara denk geliyor (7, 37, 48, 53). Yani
% HaftaNo bilinince Holiday_Flag de biliniyor ve fitlm iki etkiyi ayıramıyor
% (tam çoklu doğrusallık, "rank deficient" uyarısı). Testte Super Bowl 6.,
% İşçi Bayramı 36. haftaya kaydığı için bu durum büyük hatalara yol açıyor.
% Bu yüzden ana modelde Holiday_Flag kullanılmıyor.
girdiler = {'Store','HaftaNo','Temperature','Fuel_Price','CPI','Unemployment'};

% fitlm kategorik sütunları kendisi 0/1 sütunlarına çevirir
model  = fitlm(egitim(:, [girdiler, {'Weekly_Sales'}]), 'ResponseVar', 'Weekly_Sales');
tahmin = predict(model, test(:, girdiler));

% Karşılaştırma için: ağaç modeliyle aynı 7 girdi (Holiday_Flag dahil)
girdiler7 = [girdiler, {'Holiday_Flag'}];
uyari = warning('off', 'all');       % beklenen "rank deficient" uyarısını gizle
model7 = fitlm(egitim(:, [girdiler7, {'Weekly_Sales'}]), 'ResponseVar', 'Weekly_Sales');
warning(uyari);                      % uyarı ayarını geri al
tahmin7 = predict(model7, test(:, girdiler7));

%% Basit ölçüt: her mağazanın eğitim ortalaması
ort = groupsummary(egitim, 'Store', 'mean', 'Weekly_Sales');
[~, sira] = ismember(test.Store, ort.Store);
tBaz = ort.mean_Weekly_Sales(sira);

%% Performans
y         = test.Weekly_Sales;
hata      = y - tahmin;
tumHata   = y - [tBaz, tahmin7, tahmin];   % her sütun bir model
Model     = {'Mağaza ortalaması'; 'Regresyon (Holiday_Flag ile)'; 'Regresyon (ana model)'};
RMSE      = sqrt(mean(tumHata.^2))';
MAE       = mean(abs(tumHata))';
R2        = (1 - sum(tumHata.^2) / sum((y - mean(y)).^2))';
YuzdeHata = mean(100 * abs(tumHata) ./ y)';
sonuclar  = table(Model, RMSE, MAE, R2, YuzdeHata);
disp(sonuclar);
fprintf('Eğitim verisinde R2: %.4f\n', model.Rsquared.Ordinary);

%% Katsayılar: sayısal değişkenler
% Estimate: diğer değişkenler sabitken 1 birim artışın satışa etkisi ($)
% pValue: 0.05'ten küçükse etki istatistiksel olarak anlamlı
sayisal = {'Temperature','Fuel_Price','CPI','Unemployment'};
disp(model.Coefficients(sayisal, :));

%% Hata analizi
test.Tahmin    = tahmin;
test.YuzdeHata = 100 * abs(hata) ./ y;

ayHata    = groupsummary(test, 'Ay', 'mean', 'YuzdeHata');
tatilHata = groupsummary(test, 'Holiday_Flag', 'mean', 'YuzdeHata');
magaza    = groupsummary(test, 'Store', 'mean', 'YuzdeHata');
enKotu    = head(sortrows(magaza, 'mean_YuzdeHata', 'descend'), 5);
disp(ayHata); disp(tatilHata); disp(enKotu);

%% Grafik: gerçek ve tahmin (45 mağazanın toplamı)
haftalik = groupsummary(test, 'Date', 'sum', {'Weekly_Sales','Tahmin'});

f = figure('Color', 'w', 'Position', [100 100 1100 480], 'Theme', 'light');
plot(haftalik.Date, haftalik.sum_Weekly_Sales / 1e6, ...
    'Color', [42 120 214] / 255, 'LineWidth', 1.8);
hold on;
plot(haftalik.Date, haftalik.sum_Tahmin / 1e6, '--', ...
    'Color', [235 104 52] / 255, 'LineWidth', 1.8);
hold off;
grid on; box off;
xtickformat('MM.yyyy');
legend({'Gerçek', 'Tahmin'}, 'Box', 'off');
ylabel('Toplam haftalık satış (milyon $)');
title('Doğrusal regresyon: gerçek ve tahmin');

if ~isfolder('grafikler'), mkdir('grafikler'); end
exportgraphics(f, 'grafikler/8_regresyon_gercek_tahmin.png', 'Resolution', 200);
