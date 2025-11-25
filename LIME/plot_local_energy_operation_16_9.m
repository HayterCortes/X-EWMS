%% --- Archivo: plot_local_energy_operation_16_9.m ---
%
% Genera gráfico de OPERACIÓN (Series de Tiempo 7 Días).
% Destaca los puntos de Extremo Potencia (Max Carga / Max Descarga).
%
%--------------------------------------------------------------------------
clear; clc; close all;
fprintf('Generando gráfico de Operación Eléctrica (Curvas 7 Días)...\n');

%% 1. Cargar Datos
try
    res = load('results_mpc_1mg/resultados_mpc_1mg_7dias.mat');
    mg = res.mg;
    if ~isfield(res, 'P_batt'), error('Falta P_batt.'); end
catch
    error('Faltan archivos de resultados.');
end

%% 2. Identificar Instantes
[val_dis, k_A] = max(res.P_batt); % Max Descarga (Positivo)
[val_chg, k_B] = min(res.P_batt); % Max Carga (Negativo)

Ts_hrs = mg.Ts_sim / 3600;
t_days = ((0:length(res.SoC)-1) * Ts_hrs) / 24 + 1;
t_A = t_days(k_A);
t_B = t_days(k_B);

%% 3. Configuración Figura
width_in = 16; height_in = 6;
fig = figure('Name', 'Operación Eléctrica Extremos', 'Units', 'inches', ...
             'Position', [1, 1, width_in, height_in], 'Color', 'w');

lw = 1.5; 
col_soc = [0, 0.4470, 0.7410];
col_pow = [0.4660 0.6740 0.1880];
marker_A = [0.9 0.6 0]; % Naranja (Descarga)
marker_B = [0.6 0 0.8]; % Violeta (Carga)

%% 4. Ploteo (1x3)

% (a) SoC
subplot(1,3,1);
plot(t_days, res.SoC*100, 'Color', col_soc, 'LineWidth', lw); hold on;
yline(mg.SoC_max*100, 'k--'); yline(mg.SoC_min*100, 'k--');
plot(t_A, res.SoC(k_A)*100, 'o', 'MarkerFaceColor', marker_A, 'MarkerEdgeColor', 'k', 'MarkerSize', 8);
plot(t_B, res.SoC(k_B)*100, 'o', 'MarkerFaceColor', marker_B, 'MarkerEdgeColor', 'k', 'MarkerSize', 8);
ylabel('$SoC [\%]$', 'Interpreter','latex'); title('\textbf{(a) State: SoC}', 'Interpreter','latex');
grid on; xlim([1 8]); ylim([0 100]); xlabel('Time [Days]');

% (b) Error e_mg
subplot(1,3,2);
plot(t_days, res.E_mg, 'r', 'LineWidth', lw); hold on;
yline(0, 'k-');
plot(t_A, res.E_mg(k_A), 'o', 'MarkerFaceColor', marker_A, 'MarkerEdgeColor', 'k', 'MarkerSize', 8);
plot(t_B, res.E_mg(k_B), 'o', 'MarkerFaceColor', marker_B, 'MarkerEdgeColor', 'k', 'MarkerSize', 8);
ylabel('$e_{mg} [kW]$', 'Interpreter','latex'); title('\textbf{(b) Input: Power Error}', 'Interpreter','latex');
grid on; xlim([1 8]); xlabel('Time [Days]');

% (c) P_batt (Salida Real)
subplot(1,3,3);
plot(t_days, res.P_batt, 'Color', col_pow, 'LineWidth', lw); hold on;
yline(0, 'k-');
plot(t_A, res.P_batt(k_A), 'o', 'MarkerFaceColor', marker_A, 'MarkerEdgeColor', 'k', 'MarkerSize', 10);
plot(t_B, res.P_batt(k_B), 'o', 'MarkerFaceColor', marker_B, 'MarkerEdgeColor', 'k', 'MarkerSize', 10);
ylabel('$P_{batt} [kW]$', 'Interpreter','latex'); title('\textbf{(c) Output: Battery Power}', 'Interpreter','latex');
grid on; xlim([1 8]); xlabel('Time [Days]');

% Leyenda flotante
legend({'Signal', 'Limit/Zero', 'Max Discharge', 'Max Charge'}, ...
       'Location', 'southoutside', 'Orientation', 'horizontal', 'Interpreter', 'latex');

%% 5. Exportar
set(fig, 'PaperUnits', 'inches', 'PaperPosition', [0 0 width_in height_in], 'PaperSize', [width_in height_in]);
print(fig, 'figures_presentation/local_energy_operation_16_9.pdf', '-dpdf', '-r300');
fprintf('Gráfico Operación Eléctrica guardado.\n');