%% --- Archivo: plot_stability_results.m (Versión Método 2) ---
%
% SCRIPT DE ANÁLISIS INTERNO
% Carga un archivo .mat de resultados de LIME y genera los 3 gráficos
% de análisis (Estabilidad vs k, Evolución de Pesos, y Ranking Promedio).
%
% ** CORRECCIÓN: Eliminado el 'end' erróneo (línea 180) que
%   estaba al final del cuerpo principal del script.
%
%--------------------------------------------------------------------------
clear; clc; close all;

% --- CONFIGURACIÓN ---
% (Cambie este nombre para analizar el otro instante)
filename_to_load = 'lime_results_k8641_30runs.mat';
%filename_to_load = 'lime_results_k3601_30runs.mat';
% ---------------------

fprintf('Generando gráficos de análisis interno para: %s\n', filename_to_load);

% --- Cargar Datos ---
try
    % Cargamos las variables guardadas del archivo .mat
    load(filename_to_load, 'all_explanations', 'feature_names', 'NUM_EXECUTIONS', 'K_GLOBAL_TARGET');
catch
    error('No se encontró el archivo %s. Asegúrese de haber corrido lime_analysis_main_1mg.m', filename_to_load);
end

% --- Parámetros de Ploteo ---
N_features = length(feature_names);
k_target_str = num2str(K_GLOBAL_TARGET);
save_suffix = sprintf('_k%s_%druns', k_target_str, NUM_EXECUTIONS);

save_foldername = 'Graficos_LIME';
save_path = fullfile(pwd, save_foldername); 
if ~exist(save_path, 'dir')
    fprintf('Creando carpeta de destino: %s\n', save_path);
    mkdir(save_path); 
end

% Mapa de traducción a notación LaTeX
feature_names_map = containers.Map();
feature_names_map('SoC Batería [0-1]') = '$SoC$';
feature_names_map('Volumen Estanque [L]') = '$V_{Tank}$';
feature_names_map('Volumen Acuífero [L]') = '$EAW$';
feature_names_map('Pronóstico P_dem [kW]') = '$\hat{P}_L$';
feature_names_map('Pronóstico P_gen [kW]') = '$\hat{P}_G$';
feature_names_map('Pronóstico Q_dem [L/s]') = '$\hat{Q}_L$';

current_feature_names = values(feature_names_map, feature_names);

%% --- 1. Calcular Estabilidad (S) vs. Top k Features ---
k_values = 1:N_features;
stability_scores = zeros(1, N_features);
for k = k_values
    stability_scores(k) = calculate_jaccard_stability(all_explanations, k);
end

% --- FIGURE 1: Stability (S) vs. Top k Features ---
fig1 = figure('Name', ['Estabilidad vs. k (k=' k_target_str ')'], 'Position', [100, 100, 800, 500], 'Visible', 'off');
plot(k_values, stability_scores, 'b-o', 'LineWidth', 2, 'MarkerFaceColor', 'b');
title(sprintf('Explanation Stability (S) vs. k (k=%d)', K_GLOBAL_TARGET), 'FontSize', 16);
xlabel('Top k Features Considered', 'FontSize', 14);
ylabel('Stability Score (S)', 'FontSize', 14);
xticks(k_values);
grid on;
box on;
ylim([0, 1.05]);
ax = gca;
ax.FontSize = 12;

filename_pdf = fullfile(save_path, ['figure1_stability_vs_k' save_suffix '.pdf']);
filename_eps = fullfile(save_path, ['figure1_stability_vs_k' save_suffix '.eps']);
print(fig1, filename_pdf, '-dpdf', '-bestfit');
print(fig1, filename_eps, '-depsc');
fprintf('Figure 1 (Stability vs. k) guardada en %s.\n', save_foldername);
close(fig1); 

%% --- 2. Extraer Evolución de Pesos ---
weights_matrix = zeros(N_features, NUM_EXECUTIONS);
for i = 1:NUM_EXECUTIONS
    exec_run = all_explanations{i};
    exec_map = containers.Map({exec_run{:,1}}, {exec_run{:,2}});
    for j = 1:N_features
        weights_matrix(j, i) = exec_map(feature_names{j});
    end
end

% --- FIGURE 2: Evolution of Feature Weights ---
fig2 = figure('Name', ['Evolución de Pesos (k=' k_target_str ')'], 'Position', [100, 100, 1000, 600], 'Visible', 'off');
hold on;
execution_indices = 1:NUM_EXECUTIONS;
colors = lines(N_features);
for j = 1:N_features
    plot(execution_indices, weights_matrix(j, :), '.-', ...
         'LineWidth', 1.5, 'MarkerSize', 15, 'Color', colors(j,:), ...
         'DisplayName', current_feature_names{j});
end
hold off;
title(sprintf('Evolution of Feature Weights (k=%d)', K_GLOBAL_TARGET), 'FontSize', 16);
xlabel('Execution Run', 'FontSize', 14);
ylabel('Coefficient Value (Influence)', 'FontSize', 14);
xticks(execution_indices);
if NUM_EXECUTIONS <= 10, xlim([0.5, NUM_EXECUTIONS + 0.5]); end
grid on;
box on;
line(xlim, [0, 0], 'Color', 'k', 'LineWidth', 1.5, 'LineStyle', '--');
lgd = legend('show', 'Location', 'best');
title(lgd, 'Feature');
ax = gca;
ax.FontSize = 12;
ax.TickLabelInterpreter = 'latex'; % Activar LaTeX para la leyenda
lgd.Interpreter = 'latex';

filename_pdf = fullfile(save_path, ['figure2_weights_evolution' save_suffix '.pdf']);
filename_eps = fullfile(save_path, ['figure2_weights_evolution' save_suffix '.eps']);
print(fig2, filename_pdf, '-dpdf', '-bestfit');
print(fig2, filename_eps, '-depsc');
fprintf('Figure 2 (Weights Evolution) guardada en %s.\n', save_foldername);
close(fig2); 

%% --- 3. Ranking de Influencia Promedio (Consola y Gráfico) ---
avg_weights = mean(weights_matrix, 2);
std_weights = std(weights_matrix, 0, 2);
[~, sort_idx] = sort(abs(avg_weights), 'descend');
sorted_avg = avg_weights(sort_idx);
sorted_std = std_weights(sort_idx);
sorted_names = current_feature_names(sort_idx);
colors_bar = zeros(N_features, 3);
colors_bar(sorted_avg < 0, :) = repmat([0.7, 0, 0], sum(sorted_avg < 0), 1); % Rojo
colors_bar(sorted_avg >= 0, :) = repmat([0, 0.5, 0], sum(sorted_avg >= 0), 1); % Verde

fprintf('\n--- RANKING DE INFLUENCIA PROMEDIO (k=%d, %d Runs) ---\n', K_GLOBAL_TARGET, NUM_EXECUTIONS);
fprintf('%-20s | %-25s | %-25s | %s\n', 'Característica', 'Coeficiente Promedio (Peso)', 'Std. Dev.', 'Efecto');
fprintf('%s\n', repmat('-', 1, 90));
for j = 1:N_features
    nombre = sorted_names{j};
    peso_avg = sorted_avg(j);
    peso_std = sorted_std(j);
    if peso_avg > 0.0001
        efecto = 'AUMENTA bombeo';
    elseif peso_avg < -0.0001
        efecto = 'REDUCE bombeo';
    else
        efecto = 'NEUTRO';
    end
    fprintf('%-20s | %-25.4e | %-25.4e | %s\n', nombre, peso_avg, peso_std, efecto);
end
fprintf('%s\n\n', repmat('-', 1, 90));

% --- FIGURE 3: Average Feature Influence and Ranking ---
fig3 = figure('Name', ['Ranking de Influencia (k=' k_target_str ')'], 'Position', [100, 100, 1000, 600], 'Visible', 'off');
y_pos = 1:N_features;
for j = 1:N_features
    barh(y_pos(j), sorted_avg(j), 'FaceColor', colors_bar(j,:));
    hold on;
end
errorbar(sorted_avg, y_pos, sorted_std, 'horizontal', ...
         'LineStyle', 'none', 'Color', 'k', 'CapSize', 5, 'LineWidth', 1);
hold off;
set(gca, 'YTick', y_pos, 'YTickLabel', sorted_names);
set(gca, 'YDir', 'reverse');
set(gca, 'TickLabelInterpreter', 'latex'); % Activar LaTeX
xlabel('Average Influence', 'FontSize', 14);
title(sprintf('Feature Influence Ranking (k=%d, Average of %d Runs)', K_GLOBAL_TARGET, NUM_EXECUTIONS), 'FontSize', 16);
grid on;
box on;
line([0, 0], ylim, 'Color', 'k', 'LineWidth', 1.5);
ax = gca;
ax.FontSize = 12;

filename_pdf = fullfile(save_path, ['figure3_influence_ranking' save_suffix '.pdf']);
filename_eps = fullfile(save_path, ['figure3_influence_ranking' save_suffix '.eps']);
print(fig3, filename_pdf, '-dpdf', '-bestfit');
print(fig3, filename_eps, '-depsc');
fprintf('Figure 3 (Influence Ranking) guardada en %s.\n', save_foldername);
close(fig3);

fprintf('\n--- Análisis de ploteo para k=%d completado. ---\n', K_GLOBAL_TARGET);
% --- INICIO DE CORRECCIÓN ---
% La línea 'end' errónea que estaba aquí (línea 180) ha sido eliminada.
% --- FIN DE CORRECCIÓN ---

%% --- Sub-función: calculate_jaccard_stability.m ---
% (Incluida en el mismo archivo, reutilizada del Sistema 1)
function [S] = calculate_jaccard_stability(all_explanations, k)
    num_runs = length(all_explanations);
    if num_runs < 2
        S = NaN; % Devolver NaN si no se puede calcular
        if num_runs == 1
            S = 1.0; % Estabilidad perfecta con 1 ejecución
        end
        return;
    end
    top_k_sets = cell(num_runs, 1);
    for i = 1:num_runs
        exec_run = all_explanations{i};
        weights = cell2mat({exec_run{:,2}});
        features = {exec_run{:,1}};
        [~, sort_idx] = sort(abs(weights), 'descend');
        top_k_sets{i} = string(features(sort_idx(1:k)));
    end
    jaccard_scores = [];
    combinations = nchoosek(1:num_runs, 2);
    for c_idx = 1:size(combinations, 1)
        pair = combinations(c_idx, :);
        set_a = top_k_sets{pair(1)};
        set_b = top_k_sets{pair(2)};
        intersection_size = length(intersect(set_a, set_b));
        union_size = length(union(set_a, set_b));
        if union_size == 0
            similarity = 1.0;
        else
            similarity = intersection_size / union_size;
        end
        jaccard_scores(end+1) = similarity; %#ok<AGROW>
    end
    S = mean(jaccard_scores);
end