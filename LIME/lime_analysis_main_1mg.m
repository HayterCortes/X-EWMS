%% --- Archivo: lime_analysis_main_1mg.m ---
%
% SCRIPT DE CÓMPUTO LIME (Método 2)
%
% ** MODIFICACIÓN: Añadida 'K_GLOBAL_TARGET' al comando 'save'
%   para que el script de ploteo pueda calcular el formato de fecha/hora.
%
%--------------------------------------------------------------------------
close all; 
clear; 
clc;

% --- Configuración del Análisis ---
% (Para la primera ejecución)
K_GLOBAL_TARGET = 8641; % k=3601 es el paso 120 del MPC (30*120 + 1)
NUM_EXECUTIONS = 30;     

% (Para la segunda ejecución, comente la línea 12 y descomente la 15)
% K_GLOBAL_TARGET = 8641; % k=8641 es el paso 288 del MPC
% ----------------------------------

fprintf('--- INICIANDO ANÁLISIS DE INTERPRETABILIDAD (LIME 1-MG) ---\n');
fprintf('--- K_TARGET = %d, RUNS = %d ---\n', K_GLOBAL_TARGET, NUM_EXECUTIONS);
addpath(genpath(pwd)); 

%% --- PASO 1: Reconstruir el estado del sistema ---
fprintf('--- PASO 1: Reconstruyendo estado del sistema para K = %d ---\n', K_GLOBAL_TARGET);
[estado, params] = reconstruct_state_matlab_1mg(K_GLOBAL_TARGET);

fprintf('Estado reconstruido:\n');
fprintf('  SoC: %.2f [%%]\n', estado.X_original(1) * 100);
fprintf('  V_tank: %.0f L\n', estado.X_original(2));
fprintf('  V_aq: %.0f L\n', estado.X_original(3));
fprintf('  P_dem_forecast: %.2f kW\n', estado.X_original(4));
fprintf('  P_gen_forecast: %.2f kW\n', estado.X_original(5));
fprintf('  Q_dem_forecast: %.2f L/s\n', estado.X_original(6));
fprintf('Decisión real de bombeo (Q_p): %.4f [L/s]\n', estado.Q_p_real);

%% --- PASO 2: Compilar el Controlador MPC ---
fprintf('\n--- PASO 2: Compilando el controlador MPC (YALMIP 1-MG) ---\n');
mg = params.mg; 
controller_obj = get_compiled_mpc_controller_1mg(mg);
fprintf('Controlador 1-MG compilado y listo en memoria.\n');

%% --- PASO 3: Ejecutar el análisis de estabilidad LIME ---
fprintf('\n--- PASO 3: Ejecutando LIME %d veces para análisis de estabilidad ---\n', NUM_EXECUTIONS);
tic; % Iniciar temporizador
[all_explanations, feature_names] = calculate_lime_stability( ...
    estado, ...
    controller_obj, ...
    params, ...
    NUM_EXECUTIONS ...
);
total_time = toc;
fprintf('\nAnálisis LIME completado. Tiempo total: %.2f segundos.\n', total_time);

%% --- PASO 4: Guardar Resultados (Método 2) ---
fprintf('\n--- PASO 4: Guardando resultados en archivo .mat ---\n');
k_target_str = num2str(K_GLOBAL_TARGET);
filename_out = sprintf('lime_results_k%s_%druns.mat', k_target_str, NUM_EXECUTIONS);

% --- INICIO DE MODIFICACIÓN ---
% Añadido 'K_GLOBAL_TARGET' a la lista de guardado
save(filename_out, 'all_explanations', 'feature_names', 'NUM_EXECUTIONS', 'estado', 'params', 'K_GLOBAL_TARGET');
% --- FIN DE MODIFICACIÓN ---

fprintf('Resultados de cómputo guardados en: %s\n', filename_out);
fprintf('\n--- ANÁLISIS 1-MG (K=%d) COMPLETADO ---\n', K_GLOBAL_TARGET);