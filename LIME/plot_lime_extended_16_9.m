%% --- Archivo: plot_lime_extended_16_9.m ---
%
% Genera Gráficos LIME Extendidos (RealOnly vs Augmented).
% Formato: 16:9, Times New Roman, Etiquetas Numéricas.
%
% MEJORA: Define los nombres de variables INTERNAMENTE para evitar
% tener que volver a correr la simulación LIME si solo se cambia la notación.
%
%--------------------------------------------------------------------------
clear; clc; close all;
fprintf('Generando Gráficos LIME Extendidos (16:9 Fixed Labels)...\n');

% Configuración
folder = 'figures_extended';
modes = {'RealOnly', 'Augmented'};
k_vals = [3601, 8641];

% Configuración Figura
width_in = 16; height_in = 9;
font_name = 'Times New Roman';

for m = 1:length(modes)
    mode_name = modes{m};
    
    % --- DEFINICIÓN MANUAL DE ETIQUETAS (Override) ---
    % Esto evita tener que re-ejecutar main_lime_mpc_extended.m
    if strcmp(mode_name, 'RealOnly')
        % Caso 6 Features (Mediciones Reales reemplazan Pronósticos)
        current_names = {'$SoC$', '$V_{Tank}$', '$EAW$', ...
                         '$P_{L}$', '$P_{G}$', '$Q_{L}$'}; % Notación limpia
    else
        % Caso 9 Features (Augmented: Pronósticos + Mediciones)
        current_names = {'$SoC$', '$V_{Tank}$', '$EAW$', ...
                         '$\hat{P}_{L}$', '$\hat{P}_{G}$', '$\hat{Q}_{L}$', ... % Sombrero para pronóstico
                         '$P_{L}$', '$P_{G}$', '$Q_{L}$'}; % Limpio para medición
    end
    
    % Crear una figura por MODO
    fig = figure('Name', ['LIME ' mode_name], 'Units', 'inches', ...
                 'Position', [1, 1, width_in, height_in], 'Color', 'w');
    
    for k_idx = 1:2
        k_t = k_vals(k_idx);
        fname = fullfile(folder, sprintf('lime_ext_%s_k%d.mat', mode_name, k_t));
        
        if ~exist(fname, 'file')
            warning('Archivo no encontrado: %s', fname);
            continue; 
        end
        data = load(fname);
        
        % Procesar
        avg = mean(data.weights_matrix, 2);
        std_dev = std(data.weights_matrix, 0, 2);
        
        % Usamos nuestros nombres manuales en lugar de data.feature_names_latex
        names = current_names;
        
        % Subplot (Izquierda o Derecha)
        do_single_plot(avg, std_dev, names, data.scenario_title, font_name, k_idx);
    end
    
    % Configuración de Papel para PDF 16:9
    set(fig, 'PaperUnits', 'inches');
    set(fig, 'PaperSize', [width_in height_in]);
    set(fig, 'PaperPosition', [0 0 width_in height_in]);
    set(fig, 'PaperPositionMode', 'manual');
    
    % Exportar
    if ~exist('figures_presentation','dir'), mkdir('figures_presentation'); end
    out_name = fullfile('figures_presentation', ['lime_extended_' mode_name]);
    
    print(fig, [out_name '.pdf'], '-dpdf', '-bestfit');
    saveas(fig, [out_name '.png']);
    
    fprintf('Guardado: %s.pdf\n', out_name);
    close(fig);
end

%% --- FUNCIÓN LOCAL DE PLOTEO ---
function do_single_plot(avg, std_dev, names, title_str, font, pos_idx)
    subplot(1, 2, pos_idx);
    [~, idx] = sort(abs(avg), 'descend');
    s_avg = avg(idx); s_std = std_dev(idx); s_names = names(idx);
    N = length(avg);
    y = 1:N;
    
    hold on;
    for j = 1:N
        val = s_avg(j);
        if val >= 0, col = [0 0.5 0]; al = 'left'; 
        else, col = [0.7 0 0]; al = 'right'; end
        
        barh(y(j), val, 'FaceColor', col);
        
        % Etiqueta numérica con margen inteligente
        offset = max(abs(avg))*0.05 + 0.005;
        if val >= 0
            xp = val + s_std(j) + offset;
        else
            xp = val - s_std(j) - offset;
        end
        
        % Ajuste de fuente si hay muchas barras
        fsize = 14; 
        if N > 6, fsize = 12; end 
        
        if abs(val) < 0.001
            txt_val = sprintf('%.1e', val);
        else
            txt_val = sprintf('%.3f', val);
        end
        
        text(xp, y(j), txt_val, 'FontName', font, 'FontSize', fsize, ...
             'HorizontalAlignment', al, 'VerticalAlignment', 'middle');
    end
    
    errorbar(s_avg, y, s_std, 'horizontal', 'LineStyle', 'none', ...
             'Color', 'k', 'CapSize', 6, 'LineWidth', 1.2);
    hold off;
    
    % Ejes y Etiquetas
    ax_size = 16; if N > 6, ax_size = 14; end
    
    set(gca, 'YTick', y, 'YTickLabel', s_names, 'YDir', 'reverse', ...
        'TickLabelInterpreter', 'latex', 'FontName', font, 'FontSize', ax_size);
    
    xlabel('Average Influence (Standardized)', 'FontSize', 16, 'FontName', font);
    title(title_str, 'FontSize', 18, 'FontName', font, 'Interpreter', 'latex');
    grid on; box on; xline(0, 'k', 'LineWidth', 1.5);
    
    % Límites X Expandidos
    mx = max(abs(s_avg) + s_std);
    if mx < 0.01, mx = 0.01; end
    xlim([-mx*1.8, mx*1.8]); 
end