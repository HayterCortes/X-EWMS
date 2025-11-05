% --- plot_paper_simulation_results.m ---
%
% Genera la Figura 2 del paper (Versión Final)
%
% ** MODIFICACIONES (Solicitud del Usuario):
%   1. Títulos: Nombre completo + Notación LaTeX (ej. V_Tank).
%   2. Unidades: Volúmenes convertidos de [L] a [m^3].
%   3. Y-Labels: Solo notación LaTeX + unidades (ej. $V_{Tank} \ [m^3]$).
%   4. X-Axis: Unidad cambiada a [Days] y etiqueta añadida a todos.
%   5. Layout: Gráfico de Q_p (salida LIME) movido al final y centrado.
%   6. Exportación: Añadida exportación a EPS.
%   7. Highlighting: Añadidos círculos de colores en los instantes k1 y k2.
%
%--------------------------------------------------------------------------
clear; clc; close all;
fprintf('Generando Figura 2 del Paper (Formato Final Publicación)...\n');

% --- Cargar Datos ---
try
    results = load('results_mpc_1mg/resultados_mpc_1mg_7dias.mat');
    mg = results.mg;
catch
    error('No se pudo cargar "results_mpc_1mg/resultados_mpc_1mg_7dias.mat". Ejecute main_mpc_1mg.m primero.');
end
try
    profiles = load('utils/full_profiles_for_sim.mat');
    hist_arranque = load('utils/hist_arranque_1mg.mat').hist_arranque;
catch
    error('No se pudieron cargar los datos de perfiles/historial desde "utils/".');
end
try
    load('models/modelos_prediccion_AR.mat');
catch
    error('No se pudieron cargar los modelos AR.');
end

% --- Parámetros de Simulación ---
Ts_sim_seg = mg.Ts_sim;         % 60s
Ts_mpc_seg = mg.Ts_mpc;         % 1800s
paso_mpc_en_sim = Ts_mpc_seg / Ts_sim_seg; % 30
N_horizon = mg.N;           % 48
Nt_sim = length(results.SoC); % 10080
Nt_mpc = ceil(Nt_sim / paso_mpc_en_sim); % 336

% --- Vectores de Tiempo (en Días) ---
t_sim_hrs = (0:Nt_sim-1) * Ts_sim_seg / 3600;
t_mpc_hrs = (0:Nt_mpc-1) * Ts_mpc_seg / 3600;

% --- REQUISITO 4: Convertir ejes de tiempo a Días ---
t_sim_days = t_sim_hrs / 24;
t_mpc_days = t_mpc_hrs / 24;

% --- Reconstruir los Pronósticos (k=1) ---
P_dem_pred_k1_ts = zeros(Nt_mpc, 1);
P_gen_pred_k1_ts = zeros(Nt_mpc, 1);
Q_dem_pred_k1_ts = zeros(Nt_mpc, 1);

fprintf('Reconstruyendo pronósticos (k=1) para cada paso del MPC...\n');
for k_mpc = 1:Nt_mpc
    k_global = (k_mpc - 1) * paso_mpc_en_sim + 1;
    
    datos_sim_sub.P_dem = submuestreo_max(profiles.P_dem_sim(1:k_global, 1), paso_mpc_en_sim);
    datos_sim_sub.P_gen = submuestreo_max(profiles.P_gen_sim(1:k_global, 1), paso_mpc_en_sim);
    datos_sim_sub.Q_dem = submuestreo_max(profiles.Q_dem_sim(1:k_global, 1), paso_mpc_en_sim);
    
    hist_completo.P_dem = [hist_arranque.P_dem; datos_sim_sub.P_dem];
    hist_completo.P_gen = [hist_arranque.P_gen; datos_sim_sub.P_gen];
    hist_completo.Q_dem = [hist_arranque.Q_dem; datos_sim_sub.Q_dem];
            
    hist_data.P_dem = hist_completo.P_dem(end - mg.max_lags_mpc + 1:end);
    hist_data.P_gen = hist_completo.P_gen(end - mg.max_lags_mpc + 1:end);
    hist_data.Q_dem = hist_completo.Q_dem(end - mg.max_lags_mpc + 1:end);
            
    [P_dem_pred, P_gen_pred, Q_dem_pred] = ...
        generar_predicciones_AR(hist_data, N_horizon);
    
    P_dem_pred_k1_ts(k_mpc) = P_dem_pred(1);
    P_gen_pred_k1_ts(k_mpc) = P_gen_pred(1);
    Q_dem_pred_k1_ts(k_mpc) = Q_dem_pred(1);
end
fprintf('Pronósticos reconstruidos.\n');

% --- Instantes de Explicación (en Días y valor Y) ---
k1_idx = 3601;
k2_idx = 8641;
k1_days = (k1_idx - 1) * Ts_sim_seg / (3600 * 24);
k2_days = (k2_idx - 1) * Ts_sim_seg / (3600 * 24);
q_p_k1 = results.Q_p(k1_idx);
q_p_k2 = results.Q_p(k2_idx);

% --- Generar Gráfico (Nuevo Layout) ---
fig = figure('Name', 'Resultados Simulación X-EWMS (Fig 2)', 'Position', [100 100 900 1000], 'Visible', 'off');
lw = 1.5; % LineWidth
ax_fontsize = 10;
title_fontsize = 12;
color_line = [0, 0.4470, 0.7410];
color_lim = [0.8500, 0.3250, 0.0980];
color_dot_1 = [0.8500, 0.3250, 0.0980]; % Naranja (k1)
color_dot_2 = [0.9290, 0.6940, 0.1250]; % Amarillo (k2)

% --- Fila 1 ---
% 1. SoC
subplot(4, 2, 1);
plot(t_sim_days, results.SoC * 100, 'Color', color_line, 'LineWidth', lw);
hold on;
yline(mg.SoC_max * 100, '--', 'Color', color_lim, 'LineWidth', lw);
yline(mg.SoC_min * 100, '--', 'Color', color_lim, 'LineWidth', lw);
xline(k1_days, 'k:'); xline(k2_days, 'k:');
hold off;
title('(a) Battery State of Charge ($SoC$)', 'FontSize', title_fontsize, 'Interpreter', 'latex');
ylabel('$SoC \ [\%]$', 'Interpreter', 'latex');
grid on; xlim([0 t_sim_days(end)]); set(gca, 'FontSize', ax_fontsize, 'TickLabelInterpreter', 'latex');

% 2. V_tank
subplot(4, 2, 2);
plot(t_sim_days, results.V_tank / 1000, 'Color', color_line, 'LineWidth', lw); % REQ 2: L a m^3
hold on;
yline(mg.V_max / 1000, '--', 'Color', color_lim, 'LineWidth', lw);
xline(k1_days, 'k:'); xline(k2_days, 'k:');
hold off;
title('(b) Tank Volume ($V_{Tank}$)', 'FontSize', title_fontsize, 'Interpreter', 'latex');
ylabel('$V_{Tank} \ [m^3]$', 'Interpreter', 'latex'); % REQ 2 & 3
grid on; xlim([0 t_sim_days(end)]); set(gca, 'FontSize', ax_fontsize, 'TickLabelInterpreter', 'latex');

% --- Fila 2 ---
% 3. V_aq
subplot(4, 2, 3);
plot(t_sim_days, results.V_aq / 1000, 'Color', color_line, 'LineWidth', lw); % REQ 2: L a m^3
hold on;
xline(k1_days, 'k:'); xline(k2_days, 'k:');
hold off;
title('(c) Aquifer Volume ($EAW$)', 'FontSize', title_fontsize, 'Interpreter', 'latex');
ylabel('$EAW \ [m^3]$', 'Interpreter', 'latex'); % REQ 2 & 3
grid on; xlim([0 t_sim_days(end)]); set(gca, 'FontSize', ax_fontsize, 'TickLabelInterpreter', 'latex');

% 4. P_dem_forecast
subplot(4, 2, 4);
stairs(t_mpc_days, P_dem_pred_k1_ts, 'Color', color_line, 'LineWidth', lw);
hold on;
xline(k1_days, 'k:'); xline(k2_days, 'k:');
hold off;
title('(d) Electrical Demand Forecast ($\hat{P}_L$)', 'FontSize', title_fontsize, 'Interpreter', 'latex');
ylabel('$\hat{P}_L \ [kW]$', 'Interpreter', 'latex');
grid on; xlim([0 t_sim_days(end)]); set(gca, 'FontSize', ax_fontsize, 'TickLabelInterpreter', 'latex');

% --- Fila 3 ---
% 5. P_gen_forecast
subplot(4, 2, 5);
stairs(t_mpc_days, P_gen_pred_k1_ts, 'Color', color_line, 'LineWidth', lw);
hold on;
xline(k1_days, 'k:'); xline(k2_days, 'k:');
hold off;
title('(e) Electrical Generation Forecast ($\hat{P}_G$)', 'FontSize', title_fontsize, 'Interpreter', 'latex');
ylabel('$\hat{P}_G \ [kW]$', 'Interpreter', 'latex');
xlabel('Time [Days]', 'Interpreter', 'latex'); % REQ 4
grid on; xlim([0 t_sim_days(end)]); set(gca, 'FontSize', ax_fontsize, 'TickLabelInterpreter', 'latex');

% 6. Q_dem_forecast
subplot(4, 2, 6);
stairs(t_mpc_days, Q_dem_pred_k1_ts, 'Color', color_line, 'LineWidth', lw);
hold on;
xline(k1_days, 'k:'); xline(k2_days, 'k:');
hold off;
title('(f) Hydric Demand Forecast ($\hat{Q}_L$)', 'FontSize', title_fontsize, 'Interpreter', 'latex');
ylabel('$\hat{Q}_L \ [L/s]$', 'Interpreter', 'latex');
xlabel('Time [Days]', 'Interpreter', 'latex'); % REQ 4
grid on; xlim([0 t_sim_days(end)]); set(gca, 'FontSize', ax_fontsize, 'TickLabelInterpreter', 'latex');

% --- Fila 4 (Centrada) ---
% 7. Q_p (Salida)
subplot(4, 2, [7, 8]); % REQ 5: Ocupa las posiciones 7 y 8
plot(t_sim_days, results.Q_p, 'Color', 'k', 'LineWidth', lw); % Salida en negro
hold on;

% --- REQUISITO 7: Añadir círculos en los instantes ---
plot(k1_days, q_p_k1, 'o', 'MarkerFaceColor', color_dot_1, 'MarkerEdgeColor', 'k', 'MarkerSize', 8, 'HandleVisibility', 'off');
plot(k2_days, q_p_k2, 'o', 'MarkerFaceColor', color_dot_2, 'MarkerEdgeColor', 'k', 'MarkerSize', 8, 'HandleVisibility', 'off');
xline(k1_days, 'k:'); xline(k2_days, 'k:');
hold off;

title('(g) Water Pumping ($Q_p$)', 'FontSize', title_fontsize, 'Interpreter', 'latex');
ylabel('$Q_p \ [L/s]$', 'Interpreter', 'latex');
xlabel('Time [Days]', 'Interpreter', 'latex'); % REQ 4
grid on; xlim([0 t_sim_days(end)]); set(gca, 'FontSize', ax_fontsize, 'TickLabelInterpreter', 'latex');


% --- Guardar Figura ---
save_path = fullfile(pwd, 'figures');
if ~exist(save_path, 'dir'), mkdir(save_path); end

filename_base = fullfile(save_path, 'simulation_results_1mg');
filename_pdf = [filename_base '.pdf'];
filename_eps = [filename_base '.eps']; % REQ 6

% Guardar como PDF
print(fig, filename_pdf, '-dpdf', '-bestfit');
fprintf('Figura 2 (PDF) guardada en: %s\n', filename_pdf);

% Guardar como EPS
print(fig, filename_eps, '-depsc'); % REQ 6
fprintf('Figura 2 (EPS) guardada en: %s\n', filename_eps);

close(fig);