% --- main_mpc_1mg.m ---
clear; clc; close all;
cd(fileparts(mfilename('fullpath')));
fprintf('--- INICIANDO SIMULACIÓN DE 1-MG MPC ---\n');

%% ==================== FASE 1: CONFIGURACIÓN ====================
addpath('models', 'utils');
mg = configuracion_sistema(); 
fprintf('Parámetros del sistema (1-MG) cargados.\n');

TRAIN_RATIO = 0.6; 
VAL_RATIO   = 0.2; 
[P_dem_sim, P_gen_sim, Q_dem_sim, ~, ~, ~, P_dem_val, P_gen_val, Q_dem_val, ~, ~, ~] = cargar_y_preparar_datos(7, 30, TRAIN_RATIO, VAL_RATIO);
fprintf('Datos de simulación (3-MG) cargados.\n');

load('models/modelos_prediccion_AR.mat');
fprintf('Modelos predictivos AR cargados.\n');

mg.modelos = struct();
mg.modelos.mg1_P_dem_ar = modelos.mg1_P_dem_ar;
mg.modelos.mg1_P_gen_ar = modelos.mg1_P_gen_ar;
mg.modelos.mg1_Q_dem_ar = modelos.mg1_Q_dem_ar;

fprintf('Preparando historial de arranque con %d pasos (MG 1).\n', mg.max_lags_mpc);
hist_arranque.P_dem = P_dem_val(end - mg.max_lags_mpc + 1:end, 1);
hist_arranque.P_gen = P_gen_val(end - mg.max_lags_mpc + 1:end, 1);
hist_arranque.Q_dem = Q_dem_val(end - mg.max_lags_mpc + 1:end, 1);

fprintf('--- Exportando perfiles de simulación para LIME ---\n');
if ~exist('utils', 'dir'), mkdir('utils'); end
save('utils/full_profiles_for_sim.mat', 'P_dem_sim', 'P_gen_sim', 'Q_dem_sim');
save('utils/hist_arranque_1mg.mat', 'hist_arranque');
fprintf('Datos para el explicador guardados.\n\n');

%% ==================== FASE 2: SIMULACIÓN CON MPC (1-MG) ====================
fprintf('Iniciando simulación con MPC para 1 micro-red...\n');

% --- LLAMADA ACTUALIZADA: Capturando P_batt ---
[SoC, V_tank, P_grid, Q_p, Q_DNO, P_pump, V_aq, h_p, Q_t, E_mg, Q_Tank_safe, P_batt] = ...
    sim_microrred_mpc(mg, P_dem_sim, P_gen_sim, Q_dem_sim, hist_arranque);

fprintf('Simulación con MPC (1-MG) completada.\n');

%% ================= FASE 3: GUARDADO Y VISUALIZACIÓN (1-MG) =================
if ~exist('results_mpc_1mg', 'dir'), mkdir('results_mpc_1mg'); end

% --- GUARDADO ACTUALIZADO: Incluyendo P_batt ---
save('results_mpc_1mg/resultados_mpc_1mg_7dias.mat', ...
     'SoC', 'V_tank', 'P_grid', 'Q_p', 'Q_DNO', 'P_pump' ,'V_aq', ...
     'h_p', 'Q_t', 'E_mg', 'Q_Tank_safe', 'P_batt', 'mg');

fprintf('Resultados guardados en results_mpc_1mg/resultados_mpc_1mg_7dias.mat\n');

plot_resultados_mpc(mg, SoC, V_tank, P_grid, Q_p, Q_DNO, P_pump, V_aq, Q_t, h_p);
fprintf('Gráficos (1-MG) generados y guardados en la carpeta results_mpc.\n');