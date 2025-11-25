%% --- Archivo: main_lime_mpc_extended.m ---
%
% ORQUESTADOR LIME EXTENDIDO (Mediciones Reales vs Pronósticos)
%
% Casos de Estudio:
%   1. "RealOnly": Features = [Estados, Mediciones_Reales] (6 Features)
%   2. "Augmented": Features = [Estados, Pronósticos, Mediciones_Reales] (9 Features)
%
%--------------------------------------------------------------------------
clear; clc; close all;
fprintf('--- INICIANDO ANÁLISIS LIME EXTENDIDO ---\n');

%% 1. Cargar Configuración y Datos
addpath(genpath(pwd)); 

% Instantes de Estudio
k_targets = [3601, 8641]; % Día 3 (Mediodía) y Día 7 (Noche)
names_k = {'Day 3, 12:00', 'Day 7, 00:00'};

% Parámetros LIME
NUM_EXECUTIONS = 30;
NUM_SAMPLES = 1000;
ALPHA = 3.0;

% Crear carpeta
if ~exist('figures_extended', 'dir'), mkdir('figures_extended'); end

%% 2. Bucle Principal (Por Instante de Tiempo)
for k_idx = 1:2
    k_t = k_targets(k_idx);
    str_k = names_k{k_idx};
    
    fprintf('\n=== PROCESANDO INSTANTE %s (k=%d) ===\n', str_k, k_t);
    
    % --- A. Reconstruir Estado Base y Datos Reales ---
    [estado, params] = reconstruct_state_matlab_1mg(k_t);
    
    % Cargar perfiles reales para obtener P_L, P_G, Q_L medidos
    profs = load('utils/full_profiles_for_sim.mat');
    P_dem_real = profs.P_dem_sim(k_t, 1);
    P_gen_real = profs.P_gen_sim(k_t, 1);
    Q_dem_real = profs.Q_dem_sim(k_t, 1);
    
    % Estados Físicos (Comunes)
    X_states = estado.X_original(1:3); % [SoC, V_tank, EAW]
    
    % Pronósticos Base (Originales del MPC)
    X_forecasts = estado.X_original(4:6); % [P_L_hat, P_G_hat, Q_L_hat]
    
    % Mediciones Reales
    X_measurements = [P_dem_real, P_gen_real, Q_dem_real];
    
    % Compilar controlador (solo una vez)
    if k_idx == 1
        controller_obj = get_compiled_mpc_controller_1mg(params.mg);
    end
    
    %% --- CASO 1: REAL MEASUREMENTS ONLY (6 Features) ---
    fprintf('  >> Ejecutando Caso 1: Mediciones Reales (Sustituyen Pronósticos)...\n');
    
    % Vector X: [SoC, V, EAW, P_L_real, P_G_real, Q_L_real]
    X_case1 = [X_states, X_measurements];
    feat_names_1 = {'$SoC$', '$V_{Tank}$', '$EAW$', '$P_{L}^{meas}$', '$P_{G}^{meas}$', '$Q_{L}^{meas}$'};
    
    % Configuración Wrapper
    mode_1 = 'RealOnly';
    
    % Ejecutar LIME
    weights_1 = run_lime_stability(X_case1, mode_1, controller_obj, estado, params, NUM_EXECUTIONS, NUM_SAMPLES, ALPHA);
    
    % Guardar
    save_data(weights_1, feat_names_1, k_t, 'RealOnly', str_k);
    
    %% --- CASO 2: AUGMENTED (9 Features) ---
    fprintf('  >> Ejecutando Caso 2: Aumentado (9 Features: Estados + Pron + Real)...\n');
    
    % Vector X: [States(3), Forecasts(3), Measurements(3)]
    X_case2 = [X_states, X_forecasts, X_measurements];
    feat_names_2 = {'$SoC$', '$V_{Tank}$', '$EAW$', ...
                    '$\hat{P}_{L}$', '$\hat{P}_{G}$', '$\hat{Q}_{L}$', ...
                    '$P_{L}^{meas}$', '$P_{G}^{meas}$', '$Q_{L}^{meas}$'};
    
    % Configuración Wrapper
    mode_2 = 'Augmented';
    
    % Ejecutar LIME
    weights_2 = run_lime_stability(X_case2, mode_2, controller_obj, estado, params, NUM_EXECUTIONS, NUM_SAMPLES, ALPHA);
    
    % Guardar
    save_data(weights_2, feat_names_2, k_t, 'Augmented', str_k);
    
end
fprintf('\n--- ANÁLISIS EXTENDIDO COMPLETADO ---\n');


%% --- FUNCIONES AUXILIARES ---

function weights_mat = run_lime_stability(X_orig, mode, ctrl, est, par, N_exec, N_samp, alpha)
    N_feat = length(X_orig);
    kernel_w = 0.75 * sqrt(N_feat);
    
    % Scalers
    mu_X = X_orig;
    sigma_X = max(abs(X_orig) * 0.2, 0.01); % Heurística simple 20%
    
    % Límites (Simplificados para brevedad, idealmente específicos por variable)
    % Expandimos según N_feat
    min_b = -inf(1, N_feat); min_b(1) = par.mg.SoC_min; min_b(2:3) = 0;
    max_b = inf(1, N_feat);  max_b(1) = par.mg.SoC_max; max_b(2) = par.mg.V_max;
    
    % Entrenar Y Scaler
    [mu_Y, sigma_Y] = train_y_scaler(X_orig, mu_X, sigma_X, mode, ctrl, est, min_b, max_b, N_samp, alpha);
    
    % Wrapper Final
    predict_fn = @(X_std) (wrapper_mpc_extended(X_std, mu_X, sigma_X, mode, ctrl, est, min_b, max_b) - mu_Y) / sigma_Y;
    
    % Bucle Estabilidad
    weights_mat = zeros(N_feat, N_exec);
    parfor run = 1:N_exec
        X_center = zeros(1, N_feat);
        weights_mat(:, run) = explain_instance_lime(X_center, predict_fn, N_samp, kernel_w, alpha);
    end
end

function [mu_Y, sigma_Y] = train_y_scaler(X_orig, mu_X, sigma_X, mode, ctrl, est, min_b, max_b, N_samp, alpha)
    pareto = rand(N_samp, length(X_orig)).^(-1/alpha);
    signs = sign(rand(N_samp, length(X_orig)) - 0.5);
    noise = pareto .* signs;
    
    X_raw = bsxfun(@plus, X_orig, bsxfun(@times, noise, 0.2 * X_orig));
    X_raw = max(min(X_raw, max_b), min_b);
    X_std = (X_raw - mu_X) ./ sigma_X;
    
    Y_raw = wrapper_mpc_extended(X_std, mu_X, sigma_X, mode, ctrl, est, min_b, max_b);
    mu_Y = mean(Y_raw);
    sigma_Y = std(Y_raw);
    if sigma_Y < 1e-10, sigma_Y = 1.0; end
end

function save_data(w, names, k, mode, scen_name)
    data.weights_matrix = w;
    data.feature_names_latex = names;
    data.k_target = k;
    data.mode = mode;
    data.scenario_title = scen_name;
    filename = sprintf('figures_extended/lime_ext_%s_k%d.mat', mode, k);
    save(filename, '-struct', 'data');
end