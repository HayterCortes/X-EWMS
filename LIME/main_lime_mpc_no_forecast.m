%% --- Archivo: main_lime_mpc_no_forecast.m ---
%
% ORQUESTADOR LIME PARA MPC - ESTUDIO DE ABLACIÓN (SIN PREDICCIONES)
%
% Objetivo:
%   Analizar la explicabilidad del MPC considerando ÚNICAMENTE las variables
%   de estado (SoC, V_tank, EAW), asumiendo que los pronósticos son
%   parámetros fijos del escenario.
%
% Metodología:
%   1. Reconstrucción de estados para k=3601 y k=8641.
%   2. LIME sobre 3 Features (SoC, V_tank, EAW).
%   3. Forecasts fijos (No perturbados).
%   4. Estandarización Z-score completa (X e Y).
%   5. Perturbación Pareto (Alpha=3.0).
%   6. Guardado de resultados para ploteo posterior.
%
%--------------------------------------------------------------------------
clear; clc; close all;
fprintf('--- INICIANDO ANÁLISIS LIME MPC (SIN FORECAST) ---\n');

%% 1. Cargar Configuración y Controladores
addpath(genpath(pwd)); % Asegurar acceso a utils y models

% Instantes de Estudio (Mismos del Paper)
TARGET_INSTANTS = [3601, 8641]; 
SCENARIO_NAMES = {'Day 3, 12:00 ($k=3601$)', 'Day 7, 00:00 ($k=8641$)'};
FILE_SUFFIXES = {'CaseA_NoForecast', 'CaseB_NoForecast'};

% Parámetros LIME Ajustados
N_features_reduced = 3; % Solo SoC, V_tank, EAW
KERNEL_WIDTH = 0.75 * sqrt(N_features_reduced); % Ajuste dinámico
NUM_EXECUTIONS = 30;
NUM_SAMPLES = 1000;
ALPHA = 3.0;

% Definir Nombres para Gráficos (Solo 3)
feature_names_latex = {'$SoC$', '$V_{Tank}$', '$EAW$'};

fprintf('Parámetros: N_feat=%d, Kernel=%.4f, Runs=%d\n', N_features_reduced, KERNEL_WIDTH, NUM_EXECUTIONS);

% Crear carpeta de salida si no existe
if ~exist('figures_ablation', 'dir'), mkdir('figures_ablation'); end

%% 2. Bucle Principal de Análisis (Por Escenario)
for s = 1:length(TARGET_INSTANTS)
    k_target = TARGET_INSTANTS(s);
    scn_name = SCENARIO_NAMES{s};
    file_suffix = FILE_SUFFIXES{s};
    
    fprintf('\n=== PROCESANDO %s ===\n', scn_name);
    
    % --- A. Reconstruir Estado Completo ---
    [estado, params] = reconstruct_state_matlab_1mg(k_target);
    
    % Compilar controlador (si es la primera iteración)
    if s == 1
        controller_obj = get_compiled_mpc_controller_1mg(params.mg);
    end
    
    % --- B. Separar Variables: Activas (Estado) vs Fijas (Forecast) ---
    X_full_original = estado.X_original;
    X_active_original = X_full_original(1:3); % [SoC, V_tank, EAW]
    X_fixed_forecast = X_full_original(4:6);  % [P_L, P_G, Q_L]
    
    fprintf('  Estado Activo: SoC=%.2f, V_tank=%.0f, EAW=%.0f\n', ...
        X_active_original(1), X_active_original(2), X_active_original(3));
    
    % --- C. Configurar Scaler para X (Solo Activas) ---
    min_bounds_active = [params.mg.SoC_min, 0, 0];
    max_bounds_active = [params.mg.SoC_max, params.mg.V_max, inf];
    
    mu_X_active = X_active_original;
    sigma_X_active = [0.2, params.mg.V_max/5, 10000]; 
    
    % --- D. Entrenamiento del Scaler Y (Salida) ---
    fprintf('  Calculando estadísticas de salida (Y)...\n');
    
    pareto_noise = rand(NUM_SAMPLES, N_features_reduced).^(-1/ALPHA);
    signs = sign(rand(NUM_SAMPLES, N_features_reduced) - 0.5);
    bidirectional_noise = pareto_noise .* signs;
    
    X_act_row = X_active_original(:)';
    scaled_noise = bsxfun(@times, bidirectional_noise, 0.2 * X_act_row);
    
    X_train_active_raw = bsxfun(@plus, X_act_row, scaled_noise);
    X_train_active_raw = bsxfun(@min, X_train_active_raw, max_bounds_active);
    X_train_active_raw = bsxfun(@max, X_train_active_raw, min_bounds_active);
    
    X_train_active_std = bsxfun(@rdivide, bsxfun(@minus, X_train_active_raw, mu_X_active), sigma_X_active);
    
    Y_train_raw = evaluate_mpc_reduced(X_train_active_std, mu_X_active, sigma_X_active, ...
                                       X_fixed_forecast, estado.constants, controller_obj, ...
                                       min_bounds_active, max_bounds_active);
                                   
    mu_Y = mean(Y_train_raw);
    sigma_Y = std(Y_train_raw);
    if sigma_Y < 1e-10, sigma_Y = 1.0; end
    fprintf('  Estadísticas Y: mu=%.4f, sigma=%.4f\n', mu_Y, sigma_Y);
    
    % --- E. Wrapper Final para LIME ---
    predict_handle = @(X_std_3d) (...
        evaluate_mpc_reduced(X_std_3d, mu_X_active, sigma_X_active, ...
                             X_fixed_forecast, estado.constants, controller_obj, ...
                             min_bounds_active, max_bounds_active) - mu_Y ...
    ) / sigma_Y;

    % --- F. Ejecución LIME (Estabilidad) ---
    fprintf('  Ejecutando LIME %d veces...\n', NUM_EXECUTIONS);
    weights_matrix = zeros(N_features_reduced, NUM_EXECUTIONS);
    
    tic;
    for run = 1:NUM_EXECUTIONS
        X_center_std = zeros(1, N_features_reduced);
        [weights] = explain_instance_lime(X_center_std, predict_handle, NUM_SAMPLES, KERNEL_WIDTH, ALPHA);
        weights_matrix(:, run) = weights;
    end
    fprintf('  LIME completado en %.2f s.\n', toc);
    
    % --- G. GUARDAR RESULTADOS PARA PLOTEO ---
    % Empaquetar datos
    data_to_save = struct();
    data_to_save.weights_matrix = weights_matrix;
    data_to_save.feature_names_latex = feature_names_latex;
    data_to_save.k_target = k_target;
    data_to_save.scenario_name = scn_name;
    
    % Nombre de archivo dinámico
    filename_out = fullfile('figures_ablation', ['lime_mpc_' file_suffix '.mat']);
    save(filename_out, '-struct', 'data_to_save');
    
    fprintf('  Resultados guardados en: %s\n', filename_out);

end

fprintf('\n--- ANÁLISIS SIN FORECAST COMPLETADO ---\n');

%% --- FUNCIÓN AUXILIAR LOCAL ---
function decisiones_bombeo = evaluate_mpc_reduced(X_active_std, mu_act, sigma_act, X_fixed, constants, controller, min_b, max_b)
    N_samples = size(X_active_std, 1);
    decisiones_bombeo = zeros(N_samples, 1);
    
    X_active_real = bsxfun(@plus, bsxfun(@times, X_active_std, sigma_act), mu_act);
    X_active_real = bsxfun(@min, X_active_real, max_b);
    X_active_real = bsxfun(@max, X_active_real, min_b);
    
    q_p_hist_0     = constants.q_p_hist_0;
    p_mgref_hist_0 = constants.p_mgref_hist_0;
    k_mpc          = constants.k_mpc_actual;
    Q_p_hist       = constants.Q_p_hist_mpc;
    
    p_dem_base = constants.p_dem_pred_full;
    p_gen_base = constants.p_gen_pred_full;
    q_dem_base = constants.q_dem_pred_full;
    
    parfor i = 1:N_samples
        soe_p  = X_active_real(i, 1);
        vt_p   = X_active_real(i, 2);
        aq_p   = X_active_real(i, 3);
        
        Inputs_k = {
            soe_p, vt_p, aq_p, ...
            p_dem_base, p_gen_base, q_dem_base, ...
            q_p_hist_0, p_mgref_hist_0, k_mpc, Q_p_hist
        };
        
        try
            [sol_out, status] = controller(Inputs_k);
            if status == 0
                q_res = sol_out{1};
                decisiones_bombeo(i) = q_res(1);
            else
                decisiones_bombeo(i) = 0;
            end
        catch
            decisiones_bombeo(i) = 0;
        end
    end
end