%% --- Archivo: plot_PB_correlations.m ---
%
% Genera gráficos de dispersión (scatter plots) para analizar P_batt.
% Formato: Horizontal 16:9 (Presentación).
% Fuente: Times New Roman.
%
% Relaciones:
%   (a) P_batt vs e_mg (Validación de Ley de Control)
%   (b) P_batt vs SoC  (Validación de Restricciones de Capacidad)
%
%--------------------------------------------------------------------------
clear; clc; close all;
fprintf('Generando gráficos de correlación P_batt (16:9 Landscape)...\n');

%% 1. Cargar Datos
try
    res = load('results_mpc_1mg/resultados_mpc_1mg_7dias.mat');
    mg = res.mg;
    
    % Verificar variables explícitas (guardadas en la última versión)
    if ~isfield(res, 'P_batt') || ~isfield(res, 'E_mg')
        error('Faltan variables P_batt o E_mg. Ejecuta main_mpc_1mg.m actualizado.');
    end
    
    P_batt = res.P_batt;
    E_mg   = res.E_mg;
    SoC    = res.SoC * 100; % Convertir a porcentaje
    
catch
    error('No se pudieron cargar los archivos de resultados.');
end

%% 2. Configuración de la Figura (16:9)
width_in = 16; 
height_in = 9;

fig = figure('Name', 'Correlaciones P_batt 16:9', 'Units', 'inches', ...
             'Position', [1, 1, width_in, height_in], 'Color', 'w');

% Estilos
font_name = 'Times New Roman';
marker_size = 30; 
marker_alpha = 0.5; 
color_scatter = [0.4660 0.6740 0.1880]; % Verde (Energía)
fs_ax = 16; 
fs_tit = 18;

%% 3. Generación de Subplots (1x2)

% --- (a) P_batt vs e_mg (La Ley de Control) ---
subplot(1, 2, 1);
scatter(E_mg, P_batt, marker_size, color_scatter, 'filled', 'MarkerFaceAlpha', marker_alpha);
hold on; 
yline(0, 'k--'); xline(0, 'k--'); 

% Línea Teórica de Control: P_batt = -e_mg
% El controlador intenta compensar el error exactamente.
min_e = min(E_mg); max_e = max(E_mg);
plot([min_e, max_e], [-min_e, -max_e], 'r--', 'LineWidth', 2); 

hold off;
xlabel('Power Error $e_{mg}$ [kW]', 'Interpreter', 'latex', 'FontSize', fs_ax, 'FontName', font_name);
ylabel('Battery Power $P_{B}$ [kW]', 'Interpreter', 'latex', 'FontSize', fs_ax, 'FontName', font_name);
title('\textbf{(a) Control Law: Battery vs. Error}', 'Interpreter', 'latex', 'FontSize', fs_tit, 'FontName', font_name);
grid on; box on; 
set(gca, 'FontName', font_name, 'FontSize', fs_ax);

% Añadir texto explicativo en el gráfico
text(0.7*max_e, -0.7*max_e, '$P_B \approx -e_{mg}$', 'Interpreter', 'latex', ...
     'FontSize', 16, 'Color', 'r', 'FontName', font_name, 'FontWeight', 'bold');


% --- (b) P_batt vs SoC (Las Restricciones) ---
subplot(1, 2, 2);
scatter(SoC, P_batt, marker_size, [0.6350 0.0780 0.1840], 'filled', 'MarkerFaceAlpha', marker_alpha);
hold on; 
yline(0, 'k--'); 
xline(mg.SoC_min*100, 'r--', 'LineWidth', 1.5); 
xline(mg.SoC_max*100, 'r--', 'LineWidth', 1.5); 

% Límites de Potencia (Opcional: visualizar P_max carga/descarga)
yline(mg.P_batt_max, 'b:', 'LineWidth', 1.5);
yline(-mg.P_batt_max, 'b:', 'LineWidth', 1.5);

hold off;
xlabel('State of Charge $SoC$ [\%]', 'Interpreter', 'latex', 'FontSize', fs_ax, 'FontName', font_name);
ylabel('Battery Power $P_{B}$ [kW]', 'Interpreter', 'latex', 'FontSize', fs_ax, 'FontName', font_name);
title('\textbf{(b) Saturation: Power vs. SoC}', 'Interpreter', 'latex', 'FontSize', fs_tit, 'FontName', font_name);
grid on; box on;
xlim([0, 100]); % Ver todo el rango 0-100%
set(gca, 'FontName', font_name, 'FontSize', fs_ax);

%% 4. Exportación PDF Horizontal
set(fig, 'PaperUnits', 'inches');
set(fig, 'PaperPosition', [0 0 width_in height_in]);
set(fig, 'PaperSize', [width_in height_in]); 

if ~exist('figures_presentation', 'dir'), mkdir('figures_presentation'); end
filename = 'figures_presentation/correlations_PBatt_16_9';

print(fig, [filename '.pdf'], '-dpdf', '-r300', '-fillpage');
fprintf('Gráfico 16:9 exportado en: %s.pdf\n', filename);