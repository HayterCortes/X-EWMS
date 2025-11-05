% --- plot_paper_lime_results.m (Método 2 - Formato Paper) ---
%
% Genera la Figura 3 del paper con formato LaTeX y exportación EPS.
%
% ** CORRECCIÓN: Eliminada la opción '-bestfit' del comando 'print' 
%   para EPS ('-depsc'), ya que no es compatible.
%
%--------------------------------------------------------------------------
clear; clc; close all;
fprintf('Generando Figura 3 del Paper (Formato LaTeX/EPS)...\n');

% --- Nombres de archivos a cargar ---
file_k1 = 'lime_results_k3601_30runs.mat';
file_k2 = 'lime_results_k8641_30runs.mat';

%% --- 1. Cargar y Procesar Datos de k=3601 ---
fprintf('Cargando y procesando %s...\n', file_k1);
try
    data_k1 = load(file_k1);
catch
    error('No se encontró el archivo %s. Asegúrese de correr la versión actualizada de lime_analysis_main_1mg.m para k=3601.', file_k1);
end

% Procesar los datos
N_features_k1 = length(data_k1.feature_names);
weights_matrix_k1 = zeros(N_features_k1, data_k1.NUM_EXECUTIONS);
for i = 1:data_k1.NUM_EXECUTIONS
    exec_run = data_k1.all_explanations{i};
    exec_map = containers.Map({exec_run{:,1}}, {exec_run{:,2}});
    for j = 1:N_features_k1
        weights_matrix_k1(j, i) = exec_map(data_k1.feature_names{j});
    end
end
avg_weights_k1 = mean(weights_matrix_k1, 2);
std_weights_k1 = std(weights_matrix_k1, 0, 2);

%% --- 2. Cargar y Procesar Datos de k=8641 ---
fprintf('Cargando y procesando %s...\n', file_k2);
try
    data_k2 = load(file_k2);
catch
    error('No se encontró el archivo %s. Asegúrese de correr la versión actualizada de lime_analysis_main_1mg.m para k=8641.', file_k2);
end

% Procesar los datos
N_features_k2 = length(data_k2.feature_names);
weights_matrix_k2 = zeros(N_features_k2, data_k2.NUM_EXECUTIONS);
for i = 1:data_k2.NUM_EXECUTIONS
    exec_run = data_k2.all_explanations{i};
    exec_map = containers.Map({exec_run{:,1}}, {exec_run{:,2}});
    for j = 1:N_features_k2
        weights_matrix_k2(j, i) = exec_map(data_k2.feature_names{j});
    end
end
avg_weights_k2 = mean(weights_matrix_k2, 2);
std_weights_k2 = std(weights_matrix_k2, 0, 2);

%% --- 3. Generar Gráfico (Estilo Paper S1, Fig 3) ---
fig = figure('Name', 'Resultados LIME X-EWMS (Fig 3)', 'Position', [100 100 1000 500], 'Visible', 'off');
ax_fontsize = 12;
title_fontsize = 14;

% Mapa de traducción a notación LaTeX
feature_names_map = containers.Map();
feature_names_map('SoC Batería [0-1]') = '$SoC$';
feature_names_map('Volumen Estanque [L]') = '$V_{Tank}$';
feature_names_map('Volumen Acuífero [L]') = '$EAW$';
feature_names_map('Pronóstico P_dem [kW]') = '$\hat{P}_L$';
feature_names_map('Pronóstico P_gen [kW]') = '$\hat{P}_G$';
feature_names_map('Pronóstico Q_dem [L/s]') = '$\hat{Q}_L$';

% --- Panel (a): k=3601 (Decisión = 0.0) ---
subplot(1, 2, 1);
[~, sort_idx_k1] = sort(abs(avg_weights_k1), 'descend');
sorted_avg_signed_k1 = avg_weights_k1(sort_idx_k1);
sorted_std_k1 = std_weights_k1(sort_idx_k1);
sorted_names_k1_orig = data_k1.feature_names(sort_idx_k1);
sorted_names_k1 = values(feature_names_map, sorted_names_k1_orig); % Traducir a LaTeX

y_pos_k1 = 1:N_features_k1;
hold on;
for j = 1:N_features_k1
    if sorted_avg_signed_k1(j) >= 0
        barh(y_pos_k1(j), sorted_avg_signed_k1(j), 'FaceColor', [0 0.5 0]); % Verde
    else
        barh(y_pos_k1(j), sorted_avg_signed_k1(j), 'FaceColor', [0.7 0 0]); % Rojo
    end
end
errorbar(sorted_avg_signed_k1, y_pos_k1, sorted_std_k1, 'horizontal', ...
         'LineStyle', 'none', 'Color', 'k', 'CapSize', 5, 'LineWidth', 1);
hold off;

set(gca, 'YTick', y_pos_k1, 'YTickLabel', sorted_names_k1);
set(gca, 'YDir', 'reverse');
set(gca, 'TickLabelInterpreter', 'latex'); % Activar LaTeX para etiquetas
xlabel('Average Influence', 'FontSize', ax_fontsize); 

% Cálculo de Día/Hora
total_minutes_k1 = data_k1.K_GLOBAL_TARGET - 1; 
days_k1 = floor(total_minutes_k1 / (60 * 24)) + 1; 
hours_k1 = floor(mod(total_minutes_k1, 60 * 24) / 60); 
mins_k1 = mod(total_minutes_k1, 60); 
title_k1 = sprintf('(a) Day %d, %02d:%02d (Q_p = %.2f L/s)', days_k1, hours_k1, mins_k1, data_k1.estado.Q_p_real);
title(title_k1, 'FontSize', title_fontsize);

grid on; box on;
line([0, 0], ylim, 'Color', 'k', 'LineWidth', 1.5);
set(gca, 'FontSize', ax_fontsize);


% --- Panel (b): k=8641 (Decisión = 1.21) ---
subplot(1, 2, 2);
[~, sort_idx_k2] = sort(abs(avg_weights_k2), 'descend');
sorted_avg_signed_k2 = avg_weights_k2(sort_idx_k2);
sorted_std_k2 = std_weights_k2(sort_idx_k2);
sorted_names_k2_orig = data_k2.feature_names(sort_idx_k2);
sorted_names_k2 = values(feature_names_map, sorted_names_k2_orig); % Traducir a LaTeX

y_pos_k2 = 1:N_features_k2;
hold on;
for j = 1:N_features_k2
    if sorted_avg_signed_k2(j) >= 0
        barh(y_pos_k2(j), sorted_avg_signed_k2(j), 'FaceColor', [0 0.5 0]); % Verde
    else
        barh(y_pos_k2(j), sorted_avg_signed_k2(j), 'FaceColor', [0.7 0 0]); % Rojo
    end
end
errorbar(sorted_avg_signed_k2, y_pos_k2, sorted_std_k2, 'horizontal', ...
         'LineStyle', 'none', 'Color', 'k', 'CapSize', 5, 'LineWidth', 1);
hold off;

set(gca, 'YTick', y_pos_k2, 'YTickLabel', sorted_names_k2);
set(gca, 'YDir', 'reverse');
set(gca, 'TickLabelInterpreter', 'latex'); % Activar LaTeX para etiquetas
xlabel('Average Influence', 'FontSize', ax_fontsize); 

% Cálculo de Día/Hora
total_minutes_k2 = data_k2.K_GLOBAL_TARGET - 1; 
days_k2 = floor(total_minutes_k2 / (60 * 24)) + 1; 
hours_k2 = floor(mod(total_minutes_k2, 60 * 24) / 60); 
mins_k2 = mod(total_minutes_k2, 60); 
title_k2 = sprintf('(b) Day %d, %02d:%02d (Q_p = %.2f L/s)', days_k2, hours_k2, mins_k2, data_k2.estado.Q_p_real);
title(title_k2, 'FontSize', title_fontsize);

grid on; box on;
line([0, 0], ylim, 'Color', 'k', 'LineWidth', 1.5);
set(gca, 'FontSize', ax_fontsize);
xlim([-0.4, 0.6]); % Ajuste de eje del gráfico (b)


% --- Guardar Figura ---
save_path = fullfile(pwd, 'figures');
if ~exist(save_path, 'dir'), mkdir(save_path); end

filename_base = fullfile(save_path, 'lime_explanations_1mg');
filename_pdf = [filename_base '.pdf'];
filename_eps = [filename_base '.eps'];

% Guardar como PDF (con -bestfit)
print(fig, filename_pdf, '-dpdf', '-bestfit');
fprintf('Figura 3 (PDF) guardada en: %s\n', filename_pdf);

% --- INICIO DE CORRECCIÓN ---
% Guardar como EPS (sin -bestfit)
print(fig, filename_eps, '-depsc');
fprintf('Figura 3 (EPS) guardada en: %s\n', filename_eps);
% --- FIN DE CORRECCIÓN ---

close(fig);