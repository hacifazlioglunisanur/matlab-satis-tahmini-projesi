% topluluk_modeli.m - Topluluk modelleri: rastgele orman ve LSBoost
% Girdi: temiz_veri.csv   Çıktı: grafikler/ klasöründe 6 ve 7 numaralı PNG'ler
% Veri hazırlığı ve test ayrımı agac_modeli.m ile aynı, sonuçlar karşılaştırılabilir.
clear; clc; close all; rng(42);

T = readtable('temiz_veri.csv');
T.HaftaNo = max(T.HaftaNo, 2);       % 1. haftayı 2 ile birleştir
T.HaftaNo = categorical(T.HaftaNo);
T.Store   = categorical(T.Store);

tarihler = unique(T.Date);
sinir  = tarihler(end-51);           % son 52 hafta test
egitim = T(T.Date < sinir, :);
test   = T(T.Date >= sinir, :);

girdiler = {'Store','HaftaNo','Holiday_Flag','Temperature', ...
    'Fuel_Price','CPI','Unemployment'};
sutunlar = [girdiler, {'Weekly_Sales'}];

%% Doğrulama ayrımı
% Ayarlar test verisine bakılarak seçilirse sonuç olduğundan iyi görünür.
% Bu yüzden eğitimin son 26 haftası doğrulama için ayrılır.
egitimTarih = unique(egitim.Date);
dSinir    = egitimTarih(end-25);
altEgitim = egitim(egitim.Date < dSinir, sutunlar);
dogrulama = egitim(egitim.Date >= dSinir, sutunlar);

%% Rastgele orman: ayar seçimi
% Ağaçlar birbirinden bağımsız kurulur, tahminlerin ortalaması alınır.
% DegiskenSayisi: her bölünmede rastgele denenen değişken sayısı
ormanAyar = table([3; 5; 7], nan(3, 1), 'VariableNames', {'DegiskenSayisi','RMSE'});
for k = 1:height(ormanAyar)
    rng(42);
    m = ormanKur(altEgitim, ormanAyar.DegiskenSayisi(k));
    ormanAyar.RMSE(k) = kokHata(dogrulama.Weekly_Sales, predict(m, dogrulama));
end
ormanAyar
[ormanEnIyi, i] = min(ormanAyar.RMSE);
degiskenSayisi  = ormanAyar.DegiskenSayisi(i);

%% LSBoost: ayar seçimi
% Ağaçlar sırayla kurulur, her yeni ağaç öncekilerin hatasını düzeltir.
[b, o] = ndgrid([8 16 32], [0.05 0.1]);
boostAyar = table(b(:), o(:), nan(numel(b), 1), ...
    'VariableNames', {'BolunmeSayisi','OgrenmeOrani','RMSE'});
for k = 1:height(boostAyar)
    rng(42);
    m = boostKur(altEgitim, boostAyar.BolunmeSayisi(k), boostAyar.OgrenmeOrani(k));
    boostAyar.RMSE(k) = kokHata(dogrulama.Weekly_Sales, predict(m, dogrulama));
end
boostAyar
[boostEnIyi, i] = min(boostAyar.RMSE);
bolunme = boostAyar.BolunmeSayisi(i);
oran    = boostAyar.OgrenmeOrani(i);

%% Son modeller: seçilen ayarlarla bütün eğitim verisi
rng(42);  agac  = fitrtree(egitim(:, sutunlar), 'Weekly_Sales', 'MinLeafSize', 5);
rng(42);  orman = ormanKur(egitim(:, sutunlar), degiskenSayisi);
rng(42);  boost = boostKur(egitim(:, sutunlar), bolunme, oran);

%% Test sonuçları
% Basit ölçüt: her mağazanın eğitim ortalaması
ort = groupsummary(egitim, 'Store', 'mean', 'Weekly_Sales');
[~, sira] = ismember(test.Store, ort.Store);

y         = test.Weekly_Sales;
tahminler = [ort.mean_Weekly_Sales(sira), predict(agac, test), ...
             predict(orman, test), predict(boost, test)];
hata      = y - tahminler;

Model     = {'Mağaza ortalaması'; 'Karar ağacı'; 'Rastgele orman'; 'LSBoost'};
RMSE      = sqrt(mean(hata.^2))';
MAE       = mean(abs(hata))';
R2        = (1 - sum(hata.^2) / sum((y - mean(y)).^2))';
YuzdeHata = mean(100 * abs(hata) ./ y)';
sonuclar  = table(Model, RMSE, MAE, R2, YuzdeHata)

%% Seçilen topluluk modeli
% Seçim test sonucuna göre değil, doğrulama hatasına göre yapılır.
if boostEnIyi < ormanEnIyi
    model = boost;  secilen = 4;
else
    model = orman;  secilen = 3;
end
fprintf('Seçilen model: %s\n', Model{secilen});
fprintf('Karar ağacına göre test RMSE değişimi: %%%.1f\n', ...
    100 * (RMSE(secilen) / RMSE(2) - 1));

%% Hata analizi
test.Agac      = tahminler(:, 2);
test.Tahmin    = tahminler(:, secilen);
test.YuzdeHata = 100 * abs(y - test.Tahmin) ./ y;

ayHata    = groupsummary(test, 'Ay', 'mean', 'YuzdeHata')
tatilHata = groupsummary(test, 'Holiday_Flag', 'mean', 'YuzdeHata')

magaza = groupsummary(test, 'Store', 'mean', 'YuzdeHata');
enKotu = head(sortrows(magaza, 'mean_YuzdeHata', 'descend'), 5)

%% Grafik 6: Gerçek satış, karar ağacı ve topluluk modeli
klasor = 'grafikler';
if ~isfolder(klasor), mkdir(klasor); end
mavi    = [42 120 214] / 255;
turuncu = [235 104 52] / 255;
gri     = [0.6 0.6 0.6];

haftalik = groupsummary(test, 'Date', 'sum', {'Weekly_Sales','Agac','Tahmin'});
f6 = figure('Color', 'w', 'Position', [100 100 1100 480], 'Theme', 'light');
plot(haftalik.Date, haftalik.sum_Agac / 1e6, ':', 'Color', gri, 'LineWidth', 1.5);
hold on;
plot(haftalik.Date, haftalik.sum_Weekly_Sales / 1e6, 'Color', mavi, 'LineWidth', 1.8);
plot(haftalik.Date, haftalik.sum_Tahmin / 1e6, 'Color', turuncu, 'LineWidth', 1.8);
hold off;
legend({'Karar ağacı', 'Gerçek', Model{secilen}}, 'Location', 'northeast', 'Box', 'off');
title(sprintf('%s: gerçek ve tahmin (45 mağaza toplamı)', Model{secilen}));
ylabel('Haftalık toplam satış (milyon $)');
xtickformat('MM.yyyy');
grid on; box off;
exportgraphics(f6, fullfile(klasor, '6_topluluk_gercek_tahmin.png'), 'Resolution', 200);

%% Grafik 7: Değişken önemi
onem = predictorImportance(model);
onem = 100 * onem / sum(onem);       % yüzde pay
[onem, s] = sort(onem);

f7 = figure('Color', 'w', 'Position', [100 100 900 420], 'Theme', 'light');
barh(onem, 0.7, 'FaceColor', mavi, 'EdgeColor', 'none');
text(onem + 1, 1:numel(onem), compose('%%%.1f', onem), 'VerticalAlignment', 'middle');
yticks(1:numel(onem));
yticklabels(model.PredictorNames(s));
set(gca, 'TickLabelInterpreter', 'none', 'XGrid', 'on', 'TickLength', [0 0]);
xlim([0 max(onem) * 1.12]);
box off;
xlabel('Toplam önem içindeki pay (%)');
title(sprintf('%s: değişken önemi', Model{secilen}));
exportgraphics(f7, fullfile(klasor, '7_topluluk_degisken_onemi.png'), 'Resolution', 200);

%% Yardımcı fonksiyonlar
function m = ormanKur(X, degiskenSayisi)
% 200 ağaçlı rastgele orman
    t = templateTree('MinLeafSize', 1, 'NumVariablesToSample', degiskenSayisi);
    m = fitrensemble(X, 'Weekly_Sales', 'Method', 'Bag', ...
        'NumLearningCycles', 200, 'Learners', t);
end

function m = boostKur(X, bolunme, oran)
% 300 ağaçlı LSBoost
    t = templateTree('MaxNumSplits', bolunme, 'MinLeafSize', 10);
    m = fitrensemble(X, 'Weekly_Sales', 'Method', 'LSBoost', ...
        'NumLearningCycles', 300, 'LearnRate', oran, 'Learners', t);
end

function r = kokHata(y, tahmin)
    r = sqrt(mean((y - tahmin).^2));
end
