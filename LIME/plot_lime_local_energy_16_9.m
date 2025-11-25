%% --- Archivo: plot_lime_local_energy_16_9.m ---
%
% Genera la Figura LIME (Control Local Eléctrico - Extremos)
% Formato: 16:9, Times New Roman, Etiquetas Numéricas.
%
%--------------------------------------------------------------------------
clear; clc; close all;
fprintf('Generando Gráfico LIME Local Energía (Extremos)...\n');

% --- 1. Configuración de Archivos ---
file_A = 'figures/lime_local_energia_Max_Discharge.mat';
file_B = 'figures/lime_local_energia_Max_Charge.mat';

if exist(file_A, 'file') && exist(file_B, 'file')
    data_A = load(file_A);
    data_B = load(file_B);
    names = data_A.feature_names_latex;
    weights_A = data_A.weights_matrix;
    weights_B = data_B.weights_matrix;
    
    % Recuperamos los datos reales de k para el título detallado
    % (Opcional, si se guardó en el struct 'scn')
    % En el código main_lime_local_energia guardamos 'scn' dentro del .mat
    % Así que podemos usar data_A.scn.X_val(2) para sacar el error e_mg exacto si quisiéramos
else
    warning('Archivos no encontrados. Usando dummy.');
    names = {'$SoC$', '$e_{mg}$'};
    weights_A = randn(2, 30); weights_B = randn(2, 30);
end

% --- 2. Procesamiento ---
avg_A = mean(weights_A, 2); std_A = std(weights_A, 0, 2);
avg_B = mean(weights_B, 2); std_B = std(weights_B, 0, 2);

% --- 3. Configuración Figura ---
width_in = 16; height_in = 9;
fig = figure('Name', 'LIME Energy Extremos', 'Units', 'inches', ...
             'Position', [1, 1, width_in, height_in], 'Color', 'w');
font_name = 'Times New Roman';

% --- 4. Ploteo ---

% Panel A: Máxima Descarga
% Intentamos recuperar el valor P_batt si está disponible, si no, título genérico
title_A = {'(a) Peak Discharge Event', 'Max Power Delivery'};
if exist('data_A','var') && isfield(data_A, 'scn')
    % data_A.scn.X_val = [SoC, E_mg]. Sabemos P_batt approx -E_mg
    p_val = -data_A.scn.X_val(2); 
    title_A{2} = sprintf('Decision: Discharge ($P_B \\approx %.2f$ kW)', p_val);
end
do_subplot(avg_A, std_A, names, title_A, 1, font_name);

% Panel B: Máxima Carga
title_B = {'(b) Peak Charge Event', 'Max Power Absorption'};
if exist('data_B','var') && isfield(data_B, 'scn')
    p_val = -data_B.scn.X_val(2);
    title_B{2} = sprintf('Decision: Charge ($P_B \\approx %.2f$ kW)', p_val);
end
do_subplot(avg_B, std_B, names, title_B, 2, font_name);

% --- 5. Exportación ---
set(fig, 'PaperUnits', 'inches', 'PaperSize', [width_in height_in], 'PaperPosition', [0 0 width_in height_in]);
if ~exist('figures_presentation', 'dir'), mkdir('figures_presentation'); end
print(fig, 'figures_presentation/lime_local_energy_16_9.pdf', '-dpdf', '-r300');
fprintf('Gráfico Eléctrico Extremos exportado.\n');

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
        
        offset = max(abs(avg))*0.15 + 0.1;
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
    mx = max(abs(s_avg) + s_std); xlim([-mx*1.6, mx*1.6]);
end