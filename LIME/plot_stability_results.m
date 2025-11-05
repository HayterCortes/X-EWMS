%% --- Archivo: plot_stability_results.m (Versión 1-MG, Corregida) ---
%
% Genera los 3 gráficos del análisis de estabilidad y los guarda como PDF en
% la subcarpeta 'Graficos_LIME'.
%
% ** CORRECCIÓN: Reemplazado 'saveas' con 'print -bestfit' para 
%   eliminar el warning "figure is too large for the page".
%
%--------------------------------------------------------------------------
function plot_stability_results(all_explanations, feature_names, NUM_EXECUTIONS)
    N_features = length(feature_names); % N_features será 6
    
    % --- Definir y crear carpeta de guardado ---
    save_foldername = 'Graficos_LIME';
    save_path = fullfile(pwd, save_foldername); 
    if ~exist(save_path, 'dir')
        fprintf('Creando carpeta de destino: %s\n', save_path);
        mkdir(save_path); 
    end
    
    % --- Map de 6 features (Nombres para los gráficos) ---
    feature_name_map = containers.Map();
    english_names = {
        'Battery SoC [0-1]',
        'Tank Volume [L]',
        'Aquifer Volume [L]',
        'P_dem Forecast [kW]',
        'P_gen Forecast [kW]',
        'Q_dem Forecast [L/s]'
    };
    if length(english_names) ~= N_features
        warning('El número de nombres en inglés (%d) no coincide con N_features (%d)!', length(english_names), N_features);
    end
    for k_map = 1:N_features
        feature_name_map(feature_names{k_map}) = english_names{k_map};
    end
    current_feature_names = values(feature_name_map, feature_names);
    % --- Fin del Map ---

    %% --- 1. Calcular Estabilidad (S) vs. Top k Features ---
    k_values = 1:N_features;
    stability_scores = zeros(1, N_features);
    for k = k_values
        stability_scores(k) = calculate_jaccard_stability(all_explanations, k);
    end
    
    % --- FIGURE 1: Stability (S) vs. Top k Features ---
    fig1 = figure('Name', 'Estabilidad vs. k', 'Position', [100, 100, 800, 500], 'Visible', 'off');
    plot(k_values, stability_scores, 'b-o', 'LineWidth', 2, 'MarkerFaceColor', 'b');
    title('Explanation Stability (S) vs. Number of Features (k)');
    xlabel('Top k Features Considered');
    ylabel('Stability Score (S)');
    xticks(k_values);
    grid on;
    box on;
    ylim([0, 1.05]);
    ax = gca;
    ax.FontSize = 12;
    ax.Title.FontSize = 16;
    ax.XLabel.FontSize = 14;
    ax.YLabel.FontSize = 14;
    
    % --- INICIO DE CORRECCIÓN ---
    filename1 = fullfile(save_path, 'figure1_stability_vs_k_1mg.pdf');
    print(fig1, filename1, '-dpdf', '-bestfit');
    % --- FIN DE CORRECCIÓN ---
    
    fprintf('Figure 1 (Stability vs. k) guardado como PDF en %s.\n', save_foldername);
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
    fig2 = figure('Name', 'Evolución de Pesos', 'Position', [100, 100, 1000, 600], 'Visible', 'off');
    hold on;
    execution_indices = 1:NUM_EXECUTIONS;
    colors = lines(N_features);
    for j = 1:N_features
        plot(execution_indices, weights_matrix(j, :), '.-', ...
             'LineWidth', 1.5, 'MarkerSize', 15, 'Color', colors(j,:), ...
             'DisplayName', current_feature_names{j});
    end
    hold off;
    title('Evolution of Feature Weights Across Executions');
    xlabel('Execution Run');
    ylabel('Coefficient Value (Weight)');
    xticks(execution_indices);
    if NUM_EXECUTIONS <= 10, xlim([0.5, NUM_EXECUTIONS + 0.5]); end
    grid on;
    box on;
    line(xlim, [0, 0], 'Color', 'k', 'LineWidth', 1.5, 'LineStyle', '--');
    lgd = legend('show', 'Location', 'best');
    title(lgd, 'Feature');
    ax = gca;
    ax.FontSize = 12;
    ax.Title.FontSize = 16;
    ax.XLabel.FontSize = 14;
    ax.YLabel.FontSize = 14;
    
    % --- INICIO DE CORRECCIÓN ---
    filename2 = fullfile(save_path, 'figure2_weights_evolution_1mg.pdf');
    print(fig2, filename2, '-dpdf', '-bestfit');
    % --- FIN DE CORRECCIÓN ---
    
    fprintf('Figure 2 (Weights Evolution) guardado como PDF en %s.\n', save_foldername);
    close(fig2); 
    
    %% --- 3. Ranking de Influencia Promedio ---
    avg_weights = mean(weights_matrix, 2);
    std_weights = std(weights_matrix, 0, 2);
    [~, sort_idx] = sort(abs(avg_weights), 'descend');
    sorted_avg = avg_weights(sort_idx);
    sorted_std = std_weights(sort_idx);
    sorted_names = current_feature_names(sort_idx);
    colors_bar = zeros(N_features, 3);
    colors_bar(sorted_avg < 0, :) = repmat([0.7, 0, 0], sum(sorted_avg < 0), 1); % Rojo
    colors_bar(sorted_avg >= 0, :) = repmat([0, 0.5, 0], sum(sorted_avg >= 0), 1); % Verde
    
    fprintf('\n--- RANKING DE INFLUENCIA PROMEDIO (Average of %d Runs) ---\n', NUM_EXECUTIONS);
    fprintf('%-30s | %-25s | %-25s | %s\n', 'Característica', 'Coeficiente Promedio (Peso)', 'Std. Dev.', 'Efecto');
    fprintf('%s\n', repmat('-', 1, 100));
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
        fprintf('%-30s | %-25.4e | %-25.4e | %s\n', nombre, peso_avg, peso_std, efecto);
    end
    fprintf('%s\n\n', repmat('-', 1, 100));
    
    % --- FIGURE 3: Average Feature Influence and Ranking ---
    fig3 = figure('Name', 'Ranking de Influencia', 'Position', [100, 100, 1000, 600], 'Visible', 'off');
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
    xlabel('Average Coefficient Value (Influence)');
    title(sprintf('Feature Influence Ranking (Average of %d Runs)', NUM_EXECUTIONS));
    grid on;
    box on;
    line([0, 0], ylim, 'Color', 'k', 'LineWidth', 1.5);
    ax = gca;
    ax.FontSize = 12;
    ax.Title.FontSize = 16;
    ax.XLabel.FontSize = 14;
    
    % --- INICIO DE CORRECCIÓN ---
    filename3 = fullfile(save_path, 'figure3_influence_ranking_1mg.pdf');
    print(fig3, filename3, '-dpdf', '-bestfit');
    % --- FIN DE CORRECCIÓN ---
    
    fprintf('Figure 3 (Influence Ranking) guardado como PDF en %s.\n', save_foldername);
    close(fig3);
end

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