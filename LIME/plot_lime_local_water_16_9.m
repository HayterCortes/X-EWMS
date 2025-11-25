%% --- Archivo: plot_lime_local_water_16_9.m ---
%
% Genera la Figura LIME (Control Local Hídrico - Extremos)
% Formato: 16:9, Times New Roman, Etiquetas Numéricas.
%
%--------------------------------------------------------------------------
clear; clc; close all;
fprintf('Generando Gráfico LIME Local Agua (Extremos)...\n');

% --- 1. Configuración de Archivos ---
% Nombres generados por el nuevo main_lime_local_agua.m
file_A = 'figures/lime_local_agua_Max_Flow_Filling.mat';
file_B = 'figures/lime_local_agua_Min_Flow_Emptying.mat';

% Cargar datos
if exist(file_A, 'file') && exist(file_B, 'file')
    data_A = load(file_A);
    data_B = load(file_B);
    names = data_A.feature_names_latex;
    weights_A = data_A.weights_matrix;
    weights_B = data_B.weights_matrix;
    
    % Extraer info del escenario para el título
    title_A_part2 = data_A.scn.title; % Contiene "Day X, Q=..."
    title_B_part2 = data_B.scn.title;
else
    warning('Archivos no encontrados. Usando dummy.');
    names = {'$V_{Tank}$', '$Q_{p}^{MPC}$', '$Q_{buy}$', '$Q_{L}$'};
    weights_A = randn(4, 30); weights_B = randn(4, 30);
    title_A_part2 = 'Max Filling (Dummy)';
    title_B_part2 = 'Max Emptying (Dummy)';
end

% --- 2. Procesamiento ---
avg_A = mean(weights_A, 2); std_A = std(weights_A, 0, 2);
avg_B = mean(weights_B, 2); std_B = std(weights_B, 0, 2);

% --- 3. Configuración Figura ---
width_in = 16; height_in = 9;
fig = figure('Name', 'LIME Water Extremos', 'Units', 'inches', ...
             'Position', [1, 1, width_in, height_in], 'Color', 'w');
font_name = 'Times New Roman';

% --- 4. Ploteo ---

% Panel A: Llenado Máximo
% Título compuesto
t1 = {'(a) Stress Test: Max Filling Event', title_A_part2};
do_subplot(avg_A, std_A, names, t1, 1, font_name);

% Panel B: Vaciado Máximo
t2 = {'(b) Stress Test: Max Emptying Event', title_B_part2};
do_subplot(avg_B, std_B, names, t2, 2, font_name);

% --- 5. Exportación ---
set(fig, 'PaperUnits', 'inches', 'PaperSize', [width_in height_in], 'PaperPosition', [0 0 width_in height_in]);
if ~exist('figures_presentation', 'dir'), mkdir('figures_presentation'); end
print(fig, 'figures_presentation/lime_local_water_16_9.pdf', '-dpdf', '-r300');
fprintf('Gráfico Hídrico Extremos exportado.\n');

%% --- FUNCIONES LOCALES ---
function do_subplot(avg, std_dev, names, title_txt, idx, font)
    subplot(1, 2, idx);
    [~, sort_i] = sort(abs(avg), 'descend');
    s_avg = avg(sort_i); s_std = std_dev(sort_i); s_names = names(sort_i);
    y = 1:length(avg);
    
    hold on;
    for j = 1:length(avg)
        val = s_avg(j);
        if val >= 0, color = [0 0.5 0]; align = 'left'; 
        else, color = [0.7 0 0]; align = 'right'; end
        barh(y(j), val, 'FaceColor', color);
        
        offset = max(abs(avg))*0.15 + 0.01; 
        if val >= 0, x_pos = val + s_std(j) + offset*0.2;
        else, x_pos = val - s_std(j) - offset*0.2; end
        
        text(x_pos, y(j), sprintf('%.2f', val), 'FontName', font, 'FontSize', 14, ...
             'HorizontalAlignment', align, 'VerticalAlignment', 'middle');
    end
    errorbar(s_avg, y, s_std, 'horizontal', 'LineStyle', 'none', 'Color', 'k', 'CapSize', 8, 'LineWidth', 1.2);
    hold off;
    
    set(gca, 'YTick', y, 'YTickLabel', s_names, 'YDir', 'reverse', 'TickLabelInterpreter', 'latex', 'FontName', font, 'FontSize', 16);
    xlabel('Average Influence (Standardized)', 'FontSize', 16, 'FontName', font);
    title(title_txt, 'FontSize', 20, 'FontName', font, 'Interpreter', 'latex');
    grid on; box on; xline(0, 'k', 'LineWidth', 1.5);
    mx = max(abs(s_avg) + s_std); if mx < 0.1, mx=0.1; end
    xlim([-mx*1.6, mx*1.6]);
end