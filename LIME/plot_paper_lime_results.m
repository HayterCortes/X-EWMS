% --- plot_paper_lime_results.m (Versión Corregida) ---
%
% Genera la Figura comparativa LIME MPC optimizada para diapositivas.
% Formato: 16:9, Times New Roman, Etiquetas seguras.
%
% CORRECCIÓN: La función local 'plot_bars_safe' se ha movido al final.
%--------------------------------------------------------------------------
clear; clc; close all;
fprintf('Generando Gráfico LIME MPC (Estilo Presentación 16:9, Fixed)...\n');

% --- Nombres de archivos ---
file_k1 = 'lime_results_k3601_30runs.mat';
file_k2 = 'lime_results_k8641_30runs.mat';

%% --- 1. Cargar y Procesar Datos ---
try, data_k1 = load(file_k1); catch, error('Falta %s', file_k1); end
try, data_k2 = load(file_k2); catch, error('Falta %s', file_k2); end

% Procesar K1
N_k1 = length(data_k1.feature_names); weights_k1 = zeros(N_k1, data_k1.NUM_EXECUTIONS);
for i=1:data_k1.NUM_EXECUTIONS
    map = containers.Map(data_k1.all_explanations{i}(:,1), data_k1.all_explanations{i}(:,2));
    for j=1:N_k1, weights_k1(j,i) = map(data_k1.feature_names{j}); end
end
avg_k1 = mean(weights_k1,2); std_k1 = std(weights_k1,0,2);

% Procesar K2
N_k2 = length(data_k2.feature_names); weights_k2 = zeros(N_k2, data_k2.NUM_EXECUTIONS);
for i=1:data_k2.NUM_EXECUTIONS
    map = containers.Map(data_k2.all_explanations{i}(:,1), data_k2.all_explanations{i}(:,2));
    for j=1:N_k2, weights_k2(j,i) = map(data_k2.feature_names{j}); end
end
avg_k2 = mean(weights_k2,2); std_k2 = std(weights_k2,0,2);

%% --- 2. Configuración Gráfica ---
width_in = 16; height_in = 9;
fig = figure('Name','LIME MPC Presentation','Units','inches','Position',[1,1,width_in,height_in],'Color','w');

main_font = 'Times New Roman';
ax_fontsize = 16; title_fontsize = 20; label_fontsize = 14;

% Mapa LaTeX
map_names = containers.Map();
map_names('SoC Batería [0-1]') = '$SoC$';
map_names('Volumen Estanque [L]') = '$V_{Tank}$';
map_names('Volumen Acuífero [L]') = '$EAW$';
map_names('Pronóstico P_dem [kW]') = '$\hat{P}_L$';
map_names('Pronóstico P_gen [kW]') = '$\hat{P}_G$';
map_names('Pronóstico Q_dem [L/s]') = '$\hat{Q}_L$';

% Configuración de fuentes para pasar a la función
fcfg.name = main_font; fcfg.ax_size = ax_fontsize; 
fcfg.tit_size = title_fontsize; fcfg.lbl_size = label_fontsize;

%% --- 3. Ploteo ---

% --- PANEL 1 ---
subplot(1,2,1);
t1 = sprintf('(a) Day 3, 12:00 ($Q_p \\approx 0.00$ L/s)');
plot_bars_safe(avg_k1, std_k1, data_k1.feature_names, map_names, t1, fcfg);

% --- PANEL 2 ---
subplot(1,2,2);
t2 = sprintf('(b) Day 7, 00:00 ($Q_p \\approx 1.21$ L/s)');
plot_bars_safe(avg_k2, std_k2, data_k2.feature_names, map_names, t2, fcfg);

%% --- 4. Exportación ---
set(fig,'PaperUnits','inches','PaperSize',[width_in height_in],'PaperPosition',[0 0 width_in height_in]);
if ~exist('figures_presentation','dir'), mkdir('figures_presentation'); end
filename = 'figures_presentation/lime_explanations_mpc_16_9';

print(fig, [filename '.pdf'], '-dpdf', '-r300');
fprintf('Gráfico exportado en: %s.pdf\n', filename);


%% --- FUNCIONES LOCALES (Deben ir al final) ---

function plot_bars_safe(avg, std_dev, names, map_names, title_str, font_cfg)
    [~, idx] = sort(abs(avg), 'descend');
    s_avg = avg(idx); s_std = std_dev(idx);
    s_names = values(map_names, names(idx));
    y = 1:length(avg);
    
    hold on;
    for j = 1:length(avg)
        val = s_avg(j); err = s_std(j);
        if val >= 0, barh(y(j), val, 'FaceColor', [0 0.5 0]); else, barh(y(j), val, 'FaceColor', [0.7 0 0]); end
        
        % Posición Texto: Barra + Error + Margen
        margin = max(abs(avg)) * 0.15; % 15% del máximo para dar aire
        if val >= 0
            x_txt = val + err + 0.02; % Pequeño offset fijo
            align = 'left';
        else
            x_txt = val - err - 0.02;
            align = 'right';
        end
        text(x_txt, y(j), sprintf('%.3f', val), 'FontName', font_cfg.name, ...
             'FontSize', font_cfg.lbl_size, 'HorizontalAlignment', align, 'VerticalAlignment', 'middle');
    end
    
    errorbar(s_avg, y, s_std, 'horizontal', 'LineStyle', 'none', 'Color', 'k', 'CapSize', 8, 'LineWidth', 1.2);
    
    set(gca, 'YTick', y, 'YTickLabel', s_names, 'YDir', 'reverse', ...
        'TickLabelInterpreter', 'latex', 'FontName', font_cfg.name, 'FontSize', font_cfg.ax_size);
    xlabel('Average Influence', 'FontSize', font_cfg.ax_size, 'FontName', font_cfg.name);
    title(title_str, 'FontSize', font_cfg.tit_size, 'FontName', font_cfg.name, 'Interpreter', 'latex');
    grid on; box on; xline(0, 'k', 'LineWidth', 1.5);
    
    % Ajuste dinámico de límites X para que quepa todo
    max_extent = max(abs(s_avg) + s_std);
    if max_extent < 1e-6, max_extent = 1.0; end
    xlim([-max_extent*1.4, max_extent*1.4]); 
end