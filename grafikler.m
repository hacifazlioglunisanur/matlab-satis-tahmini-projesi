% grafikler.m - Satış verisinin grafiklerle incelenmesi
% Girdi: temiz_veri.csv   Çıktı: grafikler/ klasöründeki PNG dosyaları
clear; clc; close all;

%% Hazırlık
T = readtable('temiz_veri.csv');
T.Store = categorical(T.Store);   % mağaza numarası bir etiket, büyüklük değil

klasor = 'grafikler';
if ~isfolder(klasor)
    mkdir(klasor);
end

% Bütün grafiklerde aynı renkler kullanılır
mavi    = [42 120 214] / 255;    % satış
turuncu = [235 104 52] / 255;    % tatil haftası

%% Grafik 1: Zaman içinde toplam satış
% Her hafta için 45 mağazanın satışlarını topla.
% Holiday_Flag bir haftada bütün mağazalarda aynı olduğundan gruba eklenebilir.
haftalik = groupsummary(T, {'Date','Holiday_Flag'}, 'sum', 'Weekly_Sales');
toplam   = haftalik.sum_Weekly_Sales / 1e6;   % milyon dolar
tatil    = haftalik.Holiday_Flag == 1;

f1 = figure('Color', 'w', 'Position', [100 100 1100 480], 'Theme', 'light');
plot(haftalik.Date, toplam, 'Color', mavi, 'LineWidth', 1.5);
hold on;
scatter(haftalik.Date(tatil), toplam(tatil), 55, turuncu, 'filled', ...
    'MarkerEdgeColor', 'w');
hold off;

title('Haftalık toplam satış (45 mağaza)');
ylabel('Satış (milyon $)');
xtickformat('MM.yyyy');   % ay adları İngilizce çıkmasın diye sayı kullan
legend({'Toplam satış', 'Tatil haftası'}, 'Location', 'northeast', 'Box', 'off');
grid on; box off;
ylim([35 85]);   % eksen sıfırdan başlamıyor, haftalık değişim görünsün diye

exportgraphics(f1, fullfile(klasor, '1_zaman_icinde_satis.png'), 'Resolution', 200);

% Yorumda kullanılacak sayılar: en yüksek ve en düşük 5 hafta
sirali = sortrows(haftalik, 'sum_Weekly_Sales', 'descend');
disp('En yüksek 5 hafta:');  disp(head(sirali, 5));
disp('En düşük 5 hafta:');   disp(tail(sirali, 5));
fprintf('Ortalama hafta: %.1f milyon $\n', mean(toplam));

%% Grafik 2: Mağaza karşılaştırması
% Her mağazanın ortalama haftalık satışı ve haftadan haftaya oynaklığı
magaza = groupsummary(T, 'Store', {'mean','std'}, 'Weekly_Sales');
magaza = sortrows(magaza, 'mean_Weekly_Sales', 'descend');
ortalama = magaza.mean_Weekly_Sales / 1e6;   % milyon dolar

f2 = figure('Color', 'w', 'Position', [100 100 1100 480], 'Theme', 'light');
bar(ortalama, 0.75, 'FaceColor', mavi, 'EdgeColor', 'none');
genelOrt = mean(ortalama);
yline(genelOrt, '--', sprintf('Genel ortalama: %.2f', genelOrt), ...
    'Color', [0.3 0.3 0.3], 'LineWidth', 1);

% Çubuklar satışa göre sıralı, altlarında mağaza numarası yazıyor
xticks(1:height(magaza));
xticklabels(string(magaza.Store));
xtickangle(0);
set(gca, 'FontSize', 9, 'XGrid', 'off', 'YGrid', 'on', 'TickLength', [0 0]);
box off;
title('Mağazaların ortalama haftalık satışı', 'FontSize', 12);
xlabel('Mağaza numarası (satışa göre sıralı)', 'FontSize', 11);
ylabel('Ortalama haftalık satış (milyon $)', 'FontSize', 11);

exportgraphics(f2, fullfile(klasor, '2_magaza_karsilastirmasi.png'), 'Resolution', 200);

% Yorumda kullanılacak sayılar
disp('En yüksek 5 mağaza:');  disp(head(magaza, 5));
disp('En düşük 5 mağaza:');   disp(tail(magaza, 5));
fprintf('En yüksek / en düşük: %.1f kat\n', ortalama(1) / ortalama(end));
fprintf('İlk 10 mağazanın toplam satıştaki payı: %%%.1f\n', ...
    100 * sum(ortalama(1:10)) / sum(ortalama));

%% Grafik 3: Tatil etkisi
% Tatiller aylarından ayırt edilir: 2 Super Bowl, 9 İşçi Bayramı,
% 11 Şükran Günü, 12 Noel. Grafik 1'deki haftalık toplamlar kullanılır.
ay = month(haftalik.Date);

% Noel'den önceki hafta tatil işaretli değil ama satışın en yüksek olduğu hafta
noelOncesi = ismember(haftalik.Date, haftalik.Date(tatil & ay == 12) - 7);

grupAdi = {'Tatilsiz haftalar', 'Super Bowl', 'İşçi Bayramı', ...
           'Şükran Günü', 'Noel öncesi hafta', 'Noel (işaretli hafta)'};
grupOrt = [mean(toplam(~tatil)), ...
           mean(toplam(tatil & ay == 2)), ...
           mean(toplam(tatil & ay == 9)), ...
           mean(toplam(tatil & ay == 11)), ...
           mean(toplam(noelOncesi)), ...
           mean(toplam(tatil & ay == 12))];
fark = 100 * (grupOrt / grupOrt(1) - 1);   % tatilsiz haftalara göre % fark

f3 = figure('Color', 'w', 'Position', [100 100 1100 480], 'Theme', 'light');
isaretli = [2 3 4 6];    % Holiday_Flag = 1 olan gruplar
isaretsiz = [1 5];       % Holiday_Flag = 0 olan gruplar
% Genişlik çubuk aralığına oranlanır: 1 ile 5 arası 4 birim, 0.15 x 4 = 0.6
bar(isaretsiz, grupOrt(isaretsiz), 0.15, 'FaceColor', mavi, 'EdgeColor', 'none');
hold on;
bar(isaretli, grupOrt(isaretli), 0.6, 'FaceColor', turuncu, 'EdgeColor', 'none');
yline(grupOrt(1), '--', 'Color', [0.3 0.3 0.3], 'LineWidth', 1, ...
    'Layer', 'bottom');   % çizgi çubukların ve yazıların arkasında kalsın
hold off;

% Çubukların üstüne ortalama ve yüzde farkı yaz
etiket = compose('%.1f (%+.1f%%)', grupOrt', fark');
etiket{1} = sprintf('%.1f', grupOrt(1));
text(1:6, grupOrt + 1, etiket, 'HorizontalAlignment', 'center', ...
    'VerticalAlignment', 'bottom', 'FontSize', 11, ...
    'BackgroundColor', 'w', 'Margin', 1);   % beyaz zemin: kesikli çizgi yazıyı kesmesin

xticks(1:6);
xticklabels(grupAdi);
xtickangle(0);
xlim([0.4 6.6]);
ylim([0 95]);
set(gca, 'XGrid', 'off', 'YGrid', 'on', 'TickLength', [0 0]);
box off;
title('Tatil haftalarında ortalama toplam satış');
ylabel('Haftalık toplam satış (milyon $)');
legend({'Holiday\_Flag = 0', 'Holiday\_Flag = 1'}, 'Location', 'northwest', 'Box', 'off');

exportgraphics(f3, fullfile(klasor, '3_tatil_etkisi.png'), 'Resolution', 200);

% Yorumda kullanılacak sayılar
haftaSayisi = [sum(~tatil), sum(tatil & ay == 2), sum(tatil & ay == 9), ...
               sum(tatil & ay == 11), sum(noelOncesi), sum(tatil & ay == 12)];
disp(table(grupAdi', haftaSayisi', grupOrt', fark', ...
    'VariableNames', {'Grup','HaftaSayisi','OrtSatis','YuzdeFark'}));
fprintf('Bütün tatil haftaları: %.1f, tatilsiz haftalar: %.1f milyon $ (%+.1f%%)\n', ...
    mean(toplam(tatil)), mean(toplam(~tatil)), ...
    100 * (mean(toplam(tatil)) / mean(toplam(~tatil)) - 1));

%% Grafik 4: Değişkenlerin satışla ilişkisi
% Üst sıra: ham değerler. Alt sıra: mağaza etkisi çıkarılmış değerler, yani
% her satırın kendi mağazasının ortalamasından ne kadar saptığı.
degisken = {'Temperature', 'Fuel_Price', 'CPI', 'Unemployment'};
ad       = {'Sıcaklık (°F)', 'Yakıt fiyatı ($)', 'CPI', 'İşsizlik (%)'};

% Satışın mağaza ortalamasından yüzde sapması
magazaNo = findgroups(T.Store);
magOrt   = splitapply(@mean, T.Weekly_Sales, magazaNo);
satisSapma = 100 * (T.Weekly_Sales ./ magOrt(magazaNo) - 1);

rHam   = zeros(4, 1);   % ham korelasyonlar
rMagaza = zeros(4, 1);  % mağaza etkisi çıkarılmış korelasyonlar

f4 = figure('Color', 'w', 'Position', [100 100 1300 680], 'Theme', 'light');
yerlesim = tiledlayout(2, 4, 'TileSpacing', 'compact', 'Padding', 'compact');
for k = 1:4
    x = T.(degisken{k});
    xOrt   = splitapply(@mean, x, magazaNo);
    xSapma = x - xOrt(magazaNo);

    rHam(k)    = corr(x, T.Weekly_Sales);
    rMagaza(k) = corr(xSapma, satisSapma);

    % Üst sıra: ham ilişki
    nexttile(k);
    iliskiCiz(x, T.Weekly_Sales / 1e6, mavi, turuncu);
    title(sprintf('r = %.2f', rHam(k)));
    xlabel(ad{k});
    if k == 1, ylabel('Haftalık satış (milyon $)'); end

    % Alt sıra: mağaza etkisi çıkarılmış ilişki
    nexttile(k + 4);
    iliskiCiz(xSapma, satisSapma, mavi, turuncu);
    title(sprintf('r = %.2f', rMagaza(k)));
    xlabel([ad{k} ' - mağaza ort. farkı']);
    if k == 1, ylabel('Satışın mağaza ort. farkı (%)'); end
end
title(yerlesim, 'Değişkenlerin satışla ilişkisi (üst: ham, alt: mağaza etkisi çıkarılmış)', ...
    'FontWeight', 'bold');

exportgraphics(f4, fullfile(klasor, '4_degisken_iliskileri.png'), 'Resolution', 200);

% Yorumda kullanılacak sayılar
disp(table(degisken', rHam, rMagaza, 'VariableNames', {'Degisken','rHam','rMagaza'}));

%% Yardımcı fonksiyon
function iliskiCiz(x, y, noktaRengi, cizgiRengi)
% Saydam noktalarla saçılım grafiği ve üzerine doğrusal eğilim çizgisi çizer
    scatter(x, y, 8, noktaRengi, 'filled', 'MarkerFaceAlpha', 0.15);
    hold on;
    p  = polyfit(x, y, 1);           % en küçük kareler doğrusu
    xx = [min(x) max(x)];
    plot(xx, polyval(p, xx), 'Color', cizgiRengi, 'LineWidth', 2);
    hold off;
    grid on; box off;
end
