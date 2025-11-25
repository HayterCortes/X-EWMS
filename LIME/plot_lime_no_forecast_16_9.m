% --- plot_lime_no_forecast_16_9.m (Versión Corregida) ---
%
% Genera la Figura LIME (Sin Predicciones) optimizada para diapositivas.
% CORRECCIÓN: La función local 'do_subplot' se movió al final del archivo.
%--------------------------------------------------------------------------
clear; clc; close all;
fprintf('Generando Gráfico LIME No-Forecast (16:9 Fixed)...\n');

% --- 1. Carga de Datos ---
file_k1 = 'figures_ablation/lime_mpc_CaseA_NoForecast.mat';
file_k2 = 'figures_ablation/lime_mpc_CaseB_NoForecast.mat';

if ~exist(file_k1, 'file'), error('Falta archivo %s', file_k1); end
if ~exist(file_k2, 'file'), error('Falta archivo %s', file_k2); end

data_k1 = load(file_k1);
data_k2 = load(file_k2);

% --- 2. Procesamiento ---
avg_k1 = mean(data_k1.weights_matrix, 2); std_k1 = std(data_k1.weights_matrix, 0, 2);
avg_k2 = mean(data_k2.weights_matrix, 2); std_k2 = std(data_k2.weights_matrix, 0, 2);

% --- 3. Configuración Gráfica ---
width_in = 16; height_in = 9;
fig = figure('Name', 'LIME No-Forecast 16:9', 'Units', 'inches', 'Position', [1, 1, width_in, height_in], 'Color', 'w');

font_name = 'Times New Roman';

% --- 4. Llamadas de Ploteo (Ejecución Principal) ---

% Panel 1: Caso A
t1 = {'(a) Day 3, 12:00 (No Forecast)', 'Decision: No Pump ($Q_p \approx 0$)'};
do_subplot(avg_k1, std_k1, data_k1.feature_names_latex, t1, 1, font_name);

% Panel 2: Caso B
t2 = {'(b) Day 7, 00:00 (No Forecast)', 'Decision: Pump ($Q_p \approx 1.2$)'};
do_subplot(avg_k2, std_k2, data_k2.feature_names_latex, t2, 2, font_name);

% --- 5. Exportación ---
set(fig, 'PaperUnits', 'inches', 'PaperSize', [width_in height_in], 'PaperPosition', [0 0 width_in height_in]);
if ~exist('figures_presentation', 'dir'), mkdir('figures_presentation'); end
filename_base = 'figures_presentation/lime_no_forecast_16_9';

print(fig, [filename_base '.pdf'], '-dpdf', '-r300');
fprintf('Gráfico exportado: %s.pdf\n', filename_base);


%% --- FUNCIONES LOCALES (Deben ir al final) ---

function do_subplot(avg, std_dev, names, title_lines, pos_idx, font_name)
    subplot(1, 2, pos_idx);
    [~, idx] = sort(abs(avg), 'descend');
    s_avg = avg(idx); s_std = std_dev(idx); s_names = names(idx);
    y = 1:length(avg);
    
    hold on;
    for j = 1:length(avg)
        val = s_avg(j); err = s_std(j);
        if val >= 0, barh(y(j), val, 'FaceColor', [0 0.5 0]); else, barh(y(j), val, 'FaceColor', [0.7 0 0]); end
        
        % Margen inteligente
        margin = max(abs(avg) + std_dev) * 0.2; 
        if val >= 0
            x_txt = val + err + margin*0.1; align = 'left';
        else
            x_txt = val - err - margin*0.1; align = 'right';
        end
        
        % Formato numérico
        if max(abs(avg)) < 0.01
            txt_str = sprintf('%.1e', val); % Científica para valores ~0
        else
            txt_str = sprintf('%.3f', val);
        end
        
        text(x_txt, y(j), txt_str, 'FontName', font_name, 'FontSize', 14, ...
             'HorizontalAlignment', align, 'VerticalAlignment', 'middle');
    end
    errorbar(s_avg, y, s_std, 'horizontal', 'LineStyle', 'none', 'Color', 'k', 'CapSize', 8, 'LineWidth', 1.5);
    
    set(gca, 'YTick', y, 'YTickLabel', s_names, 'YDir', 'reverse', 'TickLabelInterpreter', 'latex', ...
        'FontName', font_name, 'FontSize', 16);
    
    xlabel('Average Influence', 'FontSize', 16, 'FontName', font_name);
    title(title_lines, 'FontSize', 20, 'FontName', font_name, 'Interpreter', 'latex');
    grid on; box on; xline(0, 'k', 'LineWidth', 1.5);
    
    % Límites dinámicos
    max_lim = max(abs(s_avg) + s_std);
    if max_lim < 1e-6, max_lim = 1e-3; end
    xlim([-max_lim*1.6, max_lim*1.6]); 
end