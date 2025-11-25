%% --- Archivo: plot_QTank_correlations.m (Fixed Orientation) ---
%
% Genera gráficos de dispersión (scatter plots) para analizar Q_Tank.
% Formato: Horizontal 16:9 (Presentación).
% Fuente: Times New Roman.
%
% Corrección: Fuerza la orientación Landscape para el PDF.
%--------------------------------------------------------------------------
clear; clc; close all;
fprintf('Generando gráficos de correlación Q_Tank (16:9 Landscape Forced)...\n');

%% 1. Cargar Datos
try
    res = load('results_mpc_1mg/resultados_mpc_1mg_7dias.mat');
    mg = res.mg;
    
    if ~isfield(res, 'Q_Tank_safe')
        error('Falta Q_Tank_safe. Ejecuta main_mpc_1mg.m actualizado.');
    end
    
    prof = load('utils/full_profiles_for_sim.mat');
    Q_dem_real = prof.Q_dem_sim(:, 1); 
    
    Q_tank = res.Q_Tank_safe;
    Q_p    = res.Q_p;
    Q_buy  = res.Q_DNO;
    V_tank = res.V_tank;
    
catch
    error('No se pudieron cargar los archivos de resultados.');
end

%% 2. Configuración de la Figura (16:9)
width_in = 16; 
height_in = 9;

fig = figure('Name', 'Correlaciones Q_Tank 16:9', 'Units', 'inches', ...
             'Position', [1, 1, width_in, height_in], 'Color', 'w');

% Estilos Consistentes
font_name = 'Times New Roman';
marker_size = 30; % Aumentado para mejor visibilidad en 16:9
marker_alpha = 0.5; 
color_scatter = [0, 0.4470, 0.7410]; 
fs_ax = 16; 
fs_tit = 18;

%% 3. Generación de Subplots (2x2)

% --- (a) Q_Tank vs Q_p (Bombeo) ---
subplot(2, 2, 1);
scatter(Q_p, Q_tank, marker_size, color_scatter, 'filled', 'MarkerFaceAlpha', marker_alpha);
hold on; 
yline(0, 'k--'); xline(0, 'k--'); 
plot([0, max(Q_p)], [0, max(Q_p)], 'r:', 'LineWidth', 2);
hold off;
xlabel('$Q_{p}$ [L/s]', 'Interpreter', 'latex', 'FontSize', fs_ax, 'FontName', font_name);
ylabel('$Q_{Tank}$ [L/s]', 'Interpreter', 'latex', 'FontSize', fs_ax, 'FontName', font_name);
title('\textbf{(a) Net Flow vs. Pumping}', 'Interpreter', 'latex', 'FontSize', fs_tit, 'FontName', font_name);
grid on; box on; 
set(gca, 'FontName', font_name, 'FontSize', fs_ax);

% --- (b) Q_Tank vs Q_buy (Compra) ---
subplot(2, 2, 2);
scatter(Q_buy, Q_tank, marker_size, [0.4660 0.6740 0.1880], 'filled', 'MarkerFaceAlpha', marker_alpha);
hold on; 
yline(0, 'k--'); xline(0, 'k--');
hold off;
xlabel('$Q_{buy}$ [L/s]', 'Interpreter', 'latex', 'FontSize', fs_ax, 'FontName', font_name);
ylabel('$Q_{Tank}$ [L/s]', 'Interpreter', 'latex', 'FontSize', fs_ax, 'FontName', font_name);
title('\textbf{(b) Net Flow vs. Purchase}', 'Interpreter', 'latex', 'FontSize', fs_tit, 'FontName', font_name);
grid on; box on;
set(gca, 'FontName', font_name, 'FontSize', fs_ax);

% --- (c) Q_Tank vs Q_L (Demanda) ---
subplot(2, 2, 3);
scatter(Q_dem_real, Q_tank, marker_size, [0.6350 0.0780 0.1840], 'filled', 'MarkerFaceAlpha', marker_alpha);
hold on; 
yline(0, 'k--'); xline(0, 'k--');
hold off;
xlabel('$Q_{L}$ [L/s]', 'Interpreter', 'latex', 'FontSize', fs_ax, 'FontName', font_name);
ylabel('$Q_{Tank}$ [L/s]', 'Interpreter', 'latex', 'FontSize', fs_ax, 'FontName', font_name);
title('\textbf{(c) Net Flow vs. Demand}', 'Interpreter', 'latex', 'FontSize', fs_tit, 'FontName', font_name);
grid on; box on;
set(gca, 'FontName', font_name, 'FontSize', fs_ax);

% --- (d) Q_Tank vs V_Tank (Estado) ---
subplot(2, 2, 4);
scatter(V_tank/1000, Q_tank, marker_size, [0.9290 0.6940 0.1250], 'filled', 'MarkerFaceAlpha', marker_alpha);
hold on; 
yline(0, 'k--'); 
xline(0, 'r--', 'LineWidth', 1.5); 
xline(mg.V_max/1000, 'r--', 'LineWidth', 1.5); 
hold off;
xlabel('$V_{Tank}$ [m$^3$]', 'Interpreter', 'latex', 'FontSize', fs_ax, 'FontName', font_name);
ylabel('$Q_{Tank}$ [L/s]', 'Interpreter', 'latex', 'FontSize', fs_ax, 'FontName', font_name);
title('\textbf{(d) Net Flow vs. Tank Volume}', 'Interpreter', 'latex', 'FontSize', fs_tit, 'FontName', font_name);
grid on; box on;
xlim([-1, (mg.V_max/1000)+1]);
set(gca, 'FontName', font_name, 'FontSize', fs_ax);

%% 4. Exportación PDF Horizontal (16:9)
% Configuración crucial para que el PDF salga horizontal
set(fig, 'PaperUnits', 'inches');
set(fig, 'PaperPosition', [0 0 width_in height_in]);
set(fig, 'PaperSize', [width_in height_in]); % Importante: Tamaño del "papel virtual"

if ~exist('figures_presentation', 'dir'), mkdir('figures_presentation'); end
filename = 'figures_presentation/correlations_QTank_16_9';

% Usamos -fillpage para asegurar que llene el tamaño definido
print(fig, [filename '.pdf'], '-dpdf', '-r300', '-fillpage');
fprintf('Gráfico 16:9 exportado en: %s.pdf\n', filename);