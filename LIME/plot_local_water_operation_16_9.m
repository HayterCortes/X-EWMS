%% --- Archivo: plot_local_water_operation_16_9.m ---
%
% Genera gráfico de OPERACIÓN Hídrica (Curvas 7 Días).
% Destaca los puntos de Extremo Caudal (Max Llenado / Max Vaciado).
%
% Corrección: Se agregaron marcadores en los paneles (d) y (e).
%--------------------------------------------------------------------------
clear; clc; close all;
fprintf('Generando gráfico de Operación Hídrica (Curvas 7 Días)...\n');

%% 1. Cargar Datos
try
    res = load('results_mpc_1mg/resultados_mpc_1mg_7dias.mat');
    mg = res.mg;
    prof = load('utils/full_profiles_for_sim.mat');
    Q_dem_real = prof.Q_dem_sim(:, 1);
    
    if ~isfield(res, 'Q_Tank_safe'), error('Falta Q_Tank_safe.'); end
catch
    error('Faltan archivos de resultados.');
end

%% 2. Identificar Instantes de Interés (Extremos)
[val_max, k_A] = max(res.Q_Tank_safe); % Caso A: Máximo Llenado
[val_min, k_B] = min(res.Q_Tank_safe); % Caso B: Máximo Vaciado

% Tiempo
Ts_hrs = mg.Ts_sim / 3600;
t_days = ((0:length(res.V_tank)-1) * Ts_hrs) / 24 + 1;
t_A = t_days(k_A);
t_B = t_days(k_B);

%% 3. Configuración Figura
width_in = 16; height_in = 9;
fig = figure('Name', 'Operación Hídrica Extremos', 'Units', 'inches', ...
             'Position', [1, 1, width_in, height_in], 'Color', 'w');

lw = 1.5; fs = 12;
col_line = [0, 0.4470, 0.7410];
col_out  = [0.4660 0.6740 0.1880]; 
marker_A = [0 0.5 0];   % Verde Oscuro (Llenado)
marker_B = [0.8 0 0];   % Rojo (Vaciado)

%% 4. Ploteo (2x3)

% --- (a) V_tank ---
subplot(2,3,1); 
plot(t_days, res.V_tank/1000, 'Color', col_line, 'LineWidth', lw); hold on;
yline(mg.V_max/1000, 'r--');
plot(t_A, res.V_tank(k_A)/1000, 'o', 'MarkerFaceColor', marker_A, 'MarkerEdgeColor', 'k', 'MarkerSize', 8);
plot(t_B, res.V_tank(k_B)/1000, 'o', 'MarkerFaceColor', marker_B, 'MarkerEdgeColor', 'k', 'MarkerSize', 8);
xline(t_A, 'k:'); xline(t_B, 'k:');
ylabel('$V_{Tank} [m^3]$', 'Interpreter','latex'); title('\textbf{(a) Tank Volume}', 'Interpreter','latex');
grid on; xlim([1 8]);

% --- (b) Q_p (MPC) ---
subplot(2,3,2);
plot(t_days, res.Q_p, 'k', 'LineWidth', lw); hold on;
plot(t_A, res.Q_p(k_A), 'o', 'MarkerFaceColor', marker_A, 'MarkerEdgeColor', 'k', 'MarkerSize', 8);
plot(t_B, res.Q_p(k_B), 'o', 'MarkerFaceColor', marker_B, 'MarkerEdgeColor', 'k', 'MarkerSize', 8);
xline(t_A, 'k:'); xline(t_B, 'k:');
ylabel('$Q_{p}^{MPC} [L/s]$', 'Interpreter','latex'); title('\textbf{(b) MPC Order}', 'Interpreter','latex');
grid on; xlim([1 8]);

% --- (c) Q_Tank (SALIDA REAL) ---
subplot(2,3,3);
plot(t_days, res.Q_Tank_safe, 'Color', col_out, 'LineWidth', lw); hold on;
yline(0, 'k-', 'LineWidth', 0.5);
plot(t_A, res.Q_Tank_safe(k_A), 'o', 'MarkerFaceColor', marker_A, 'MarkerEdgeColor', 'k', 'MarkerSize', 10);
plot(t_B, res.Q_Tank_safe(k_B), 'o', 'MarkerFaceColor', marker_B, 'MarkerEdgeColor', 'k', 'MarkerSize', 10);
xline(t_A, 'k:'); xline(t_B, 'k:');
ylabel('$Q_{Tank} [L/s]$', 'Interpreter','latex'); title('\textbf{(c) Net Tank Flow}', 'Interpreter','latex');
grid on; xlim([1 8]);

% --- (d) Q_buy (CORREGIDO) ---
subplot(2,3,4);
area(t_days, res.Q_DNO, 'FaceColor', [0.5 0.5 0.5], 'FaceAlpha', 0.3); hold on;
plot(t_days, res.Q_DNO, 'Color', [0.5 0.5 0.5], 'LineWidth', 1); % Línea borde
% Marcadores añadidos
plot(t_A, res.Q_DNO(k_A), 'o', 'MarkerFaceColor', marker_A, 'MarkerEdgeColor', 'k', 'MarkerSize', 8);
plot(t_B, res.Q_DNO(k_B), 'o', 'MarkerFaceColor', marker_B, 'MarkerEdgeColor', 'k', 'MarkerSize', 8);
xline(t_A, 'k:'); xline(t_B, 'k:');
ylabel('$Q_{buy} [L/s]$', 'Interpreter','latex'); title('\textbf{(d) Purchase}', 'Interpreter','latex');
grid on; xlim([1 8]); xlabel('Time [Days]');

% --- (e) Q_L (CORREGIDO) ---
subplot(2,3,5);
plot(t_days, Q_dem_real, 'Color', [0.8 0.2 0.2], 'LineWidth', lw); hold on;
% Marcadores añadidos
plot(t_A, Q_dem_real(k_A), 'o', 'MarkerFaceColor', marker_A, 'MarkerEdgeColor', 'k', 'MarkerSize', 8);
plot(t_B, Q_dem_real(k_B), 'o', 'MarkerFaceColor', marker_B, 'MarkerEdgeColor', 'k', 'MarkerSize', 8);
xline(t_A, 'k:'); xline(t_B, 'k:');
ylabel('$Q_{L} [L/s]$', 'Interpreter','latex'); title('\textbf{(e) Demand}', 'Interpreter','latex');
grid on; xlim([1 8]); xlabel('Time [Days]');

% --- (f) Leyenda ---
subplot(2,3,6); axis off; hold on;
h1 = plot(NaN,NaN,'o','MarkerFaceColor',marker_A,'MarkerEdgeColor','k','MarkerSize',10);
h2 = plot(NaN,NaN,'o','MarkerFaceColor',marker_B,'MarkerEdgeColor','k','MarkerSize',10);
legend([h1 h2], {'Max Filling Event (Pos)', 'Max Emptying Event (Neg)'}, ...
       'Location', 'best', 'Interpreter','latex', 'FontSize', 12, 'Box', 'off');

text(0.5, 0.2, '\textbf{LIME Analysis Points}', 'HorizontalAlignment', 'center', ...
     'Interpreter', 'latex', 'FontSize', 12);

%% 5. Exportar
set(fig, 'PaperUnits', 'inches', 'PaperPosition', [0 0 width_in height_in], 'PaperSize', [width_in height_in]);
if ~exist('figures_presentation', 'dir'), mkdir('figures_presentation'); end
print(fig, 'figures_presentation/local_water_operation_16_9.pdf', '-dpdf', '-r300');
fprintf('Gráfico Operación Hídrica guardado.\n');