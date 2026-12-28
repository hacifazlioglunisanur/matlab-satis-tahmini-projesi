clear; clc; rng(42);

T = readtable('temiz_veri.csv');
T.HaftaNo = max(T.HaftaNo, 2);       % 1. haftayı 2 ile birleştir
T.HaftaNo = categorical(T.HaftaNo);
T.Store   = categorical(T.Store);

tarihler = unique(T.Date);
sinir  = tarihler(end-51);           % son 52 hafta test
egitim = T(T.Date < sinir, :);
test   = T(T.Date >= sinir, :);

size(egitim)
size(test)
sinir

%% Karar ağacı
girdiler = {'Store','HaftaNo','Holiday_Flag','Temperature', ...
    'Fuel_Price','CPI','Unemployment'};
X = egitim(:, [girdiler, {'Weekly_Sales'}]);

agac   = fitrtree(X, 'Weekly_Sales', 'MinLeafSize', 5);
tahmin = predict(agac, test);

y    = test.Weekly_Sales;
hata = y - tahmin;
RMSE = sqrt(mean(hata.^2))
MAE  = mean(abs(hata))
R2   = 1 - sum(hata.^2) / sum((y - mean(y)).^2)

%% Basit ölçüt: her mağazanın eğitim ortalaması
ort = groupsummary(egitim, 'Store', 'mean', 'Weekly_Sales');
[~, sira] = ismember(test.Store, ort.Store);
tBaz = ort.mean_Weekly_Sales(sira);

RMSE_baz = sqrt(mean((y - tBaz).^2))
MAE_baz  = mean(abs(y - tBaz))
R2_baz   = 1 - sum((y - tBaz).^2) / sum((y - mean(y)).^2)

%% Hata analizi
test.Tahmin    = tahmin;
test.YuzdeHata = 100 * abs(y - tahmin) ./ y;

ayHata    = groupsummary(test, 'Ay', 'mean', 'YuzdeHata')
tatilHata = groupsummary(test, 'Holiday_Flag', 'mean', 'YuzdeHata')

magaza = groupsummary(test, 'Store', 'mean', 'YuzdeHata');
enKotu = head(sortrows(magaza, 'mean_YuzdeHata', 'descend'), 5)

haftalik = groupsummary(test, 'Date', 'sum', {'Weekly_Sales','Tahmin'});
figure;
plot(haftalik.Date, haftalik.sum_Weekly_Sales, ...
    haftalik.Date, haftalik.sum_Tahmin);
legend('Gerçek', 'Tahmin');
ylabel('Toplam haftalık satış');
title('Karar ağacı: gerçek ve tahmin');
if ~isfolder('grafikler'), mkdir('grafikler'); end
ax = gca;
set(findall(gcf,'Type','line'),'LineWidth',1.5)
yt = yticks; ax.YAxis.Exponent = 0;
yticklabels(string(yt/1e6))
ylabel('Toplam haftalık satış (milyon $)')
xtickformat('MM.yyyy')
exportgraphics(gcf, 'grafikler/5_agac_gercek_tahmin.png', 'Resolution', 200);