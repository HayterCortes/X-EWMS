% --- main_mpc_1mg.m ---
%
% Orquestador principal para la simulación del "Sistema 3" (1-MG MPC).
%
clear; clc; close all;
% Establecer ruta de trabajo
cd(fileparts(mfilename('fullpath')));
fprintf('--- INICIANDO SIMULACIÓN DE 1-MG MPC ---\n');

%% ==================== FASE 1: CONFIGURACIÓN ====================
addpath('models', 'utils');

% Carga la configuración de 1-MG (del archivo 'configuracion_sistema.m' modificado)
mg = configuracion_sistema(); 
fprintf('Parámetros del sistema (1-MG) cargados.\n');

% --- Carga y preprocesamiento de datos ---
% (Aún cargamos todos, pero solo usaremos la primera columna)
TRAIN_RATIO = 0.6; % 60% para entrenamiento
VAL_RATIO   = 0.2; % 20% para validación
[P_dem_sim, P_gen_sim, Q_dem_sim, ~, ~, ~, P_dem_val, P_gen_val, Q_dem_val, ~, ~, ~] = cargar_y_preparar_datos(7, 30, TRAIN_RATIO, VAL_RATIO);
fprintf('Datos de simulación (3-MG) cargados.\n');

% --- Cargar modelos predictivos ---
load('models/modelos_prediccion_AR.mat');
fprintf('Modelos predictivos AR cargados.\n');

% Asignar solo el modelo de la MG 1
mg.modelos = struct();
mg.modelos.mg1_P_dem_ar = modelos.mg1_P_dem_ar;
mg.modelos.mg1_P_gen_ar = modelos.mg1_P_gen_ar;
mg.modelos.mg1_Q_dem_ar = modelos.mg1_Q_dem_ar;
fprintf('Modelos de MG 1 asignados al sistema.\n');

% --- Preparar historial de arranque (SOLO MG 1) ---
fprintf('Preparando historial de arranque con %d pasos (MG 1).\n', mg.max_lags_mpc);
hist_arranque.P_dem = P_dem_val(end - mg.max_lags_mpc + 1:end, 1);
hist_arranque.P_gen = P_gen_val(end - mg.max_lags_mpc + 1:end, 1);
hist_arranque.Q_dem = Q_dem_val(end - mg.max_lags_mpc + 1:end, 1);

% --- Guardar datos para el explicador de Python ---
% (Guardamos los perfiles completos por consistencia)
fprintf('--- Exportando perfiles de simulación para Python LIME ---\n');
if ~exist('utils', 'dir'), mkdir('utils'); end
% Guardamos los datos de simulación (que contienen 3 MGs)
save('utils/full_profiles_for_sim.mat', 'P_dem_sim', 'P_gen_sim', 'Q_dem_sim');
% Y el historial de arranque (que ahora es de 1 MG)
save('utils/hist_arranque_1mg.mat', 'hist_arranque');
fprintf('Datos para el explicador guardados.\n\n');

%% ==================== FASE 2: SIMULACIÓN CON MPC (1-MG) ====================
fprintf('Iniciando simulación con MPC para 1 micro-red...\n');

% Llamamos a la versión MODIFICADA de 'sim_microrred_mpc'
% Esta función ahora espera datos de entrada de (N_sim, 3) pero solo usa (:, 1)
[SoC, V_tank, P_grid, Q_p, Q_DNO, P_pump, V_aq, h_p, Q_t] = ...
    sim_microrred_mpc(mg, P_dem_sim, P_gen_sim, Q_dem_sim, hist_arranque);
fprintf('Simulación con MPC (1-MG) completada.\n');

%% ================= FASE 3: GUARDADO Y VISUALIZACIÓN (1-MG) =================
if ~exist('results_mpc_1mg', 'dir'), mkdir('results_mpc_1mg'); end

% Guardamos los resultados con un nombre nuevo
save('results_mpc_1mg/resultados_mpc_1mg_7dias.mat', ...
     'SoC', 'V_tank', 'P_grid', 'Q_p', 'Q_DNO', 'P_pump' ,'V_aq', 'h_p', 'Q_t', 'mg');
fprintf('Resultados guardados en results_mpc_1mg/resultados_mpc_1mg_7dias.mat\n');

% Llamamos a la versión MODIFICADA de 'plot_resultados_mpc'
plot_resultados_mpc(mg, SoC, V_tank, P_grid, Q_p, Q_DNO, P_pump, V_aq, Q_t, h_p);
fprintf('Gráficos (1-MG) generados y guardados en la carpeta results_mpc.\n');