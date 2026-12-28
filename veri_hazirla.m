clear; clc;

% Date sütununun gün-ay-yıl olduğunu belirt
opts = detectImportOptions('Walmart.csv');
opts = setvartype(opts, 'Date', 'datetime');
opts = setvaropts(opts, 'Date', 'InputFormat', 'dd-MM-yyyy');

T = readtable('Walmart.csv', opts);

head(T)      % ilk 8 satır
size(T)      % satır ve sütun sayısı
summary(T)   % sütun türleri ve özetleri

%% Eksik ve tekrar kontrolü
eksik  = sum(ismissing(T))           % sütun başına eksik değer
tekrar = height(T) - height(unique(T))   % birebir aynı satırlar

% Aynı mağaza + aynı tarih iki kez girilmiş mi?
ayniKayit = height(T) - height(unique(T(:, {'Store','Date'})))

% Her mağazada kaç hafta var?
sayim = groupcounts(T, 'Store');
unique(sayim.GroupCount)

%% Aykırı değerler (çeyrekler yöntemi)
aykiri = isoutlier(T.Weekly_Sales, 'quartiles');

toplamAykiri = sum(aykiri)
tatildeAykiri = sum(aykiri & T.Holiday_Flag == 1)

tabulate(month(T.Date(aykiri)))   % hangi aylarda toplanıyor?

figure;
boxchart(T.Weekly_Sales);
ylabel('Haftalık satış');
title('Haftalık satışlarda aykırı değerler');
if ~isfolder('grafikler'), mkdir('grafikler'); end
exportgraphics(gcf, 'grafikler/9_aykiri_deger_kutu.png', 'Resolution', 200);

%% Yeni sütunlar
T.Yil     = year(T.Date);
T.Ay      = month(T.Date);
T.HaftaNo = week(T.Date);    % yılın kaçıncı haftası

head(T)
size(T)    % 6435 x 11 olmalı

%% Temiz veriyi kaydet
T.Date.Format = 'yyyy-MM-dd';
writetable(T, 'temiz_veri.csv');