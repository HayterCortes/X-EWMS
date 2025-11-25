%% --- Archivo: main_lime_local_energia.m ---
%
% ORQUESTADOR LIME LOCAL ELÉCTRICO (Análisis de Extremos)
%
% Objetivo:
%   Explicar el comportamiento en los picos de CARGA y DESCARGA.
%
%--------------------------------------------------------------------------
clear; clc; close all;
fprintf('--- INICIANDO ANÁLISIS LIME EXTREMOS (Local Energía) ---\n');

%% 1. Cargar y Buscar
try
    load('results_mpc_1mg/resultados_mpc_1mg_7dias.mat', 'SoC', 'E_mg', 'P_batt', 'mg'); 
    
    [val_max, k_max] = max(P_batt); % Max Descarga (Positivo)
    [val_min, k_min] = min(P_batt); % Max Carga (Negativo)
    
    fprintf('Puntos Críticos Eléctricos:\n');
    fprintf('  -> Max Discharge: k=%d, P=%.2f kW\n', k_max, val_max);
    fprintf('  -> Max Charge:    k=%d, P=%.2f kW\n', k_min, val_min);
catch
    error('Faltan archivos. Ejecute main_mpc_1mg.m.');
end

feature_names_latex = {'$SoC$', '$e_{mg}$'};
N_features = 2;
KERNEL_WIDTH = 0.75 * sqrt(N_features); 
NUM_EXECUTIONS = 30; NUM_SAMPLES = 1000; ALPHA = 3.0;
min_bounds = [mg.SoC_min, -500]; max_bounds = [mg.SoC_max, 500];

if ~exist('figures', 'dir'), mkdir('figures'); end

%% 2. Definición Escenarios
scenarios = struct();

% CASO 1: MAX DISCHARGE
scenarios(1).name = 'Max_Discharge';
scenarios(1).X_val = [SoC(k_max), E_mg(k_max)];
scenarios(1).sigma = [0.2, 20.0]; 

% CASO 2: MAX CHARGE
scenarios(2).name = 'Max_Charge';
scenarios(2).X_val = [SoC(k_min), E_mg(k_min)];
scenarios(2).sigma = [0.2, 20.0];

%% 3. Bucle Principal
for s = 1:length(scenarios)
    scn = scenarios(s);
    fprintf('\n=== PROCESANDO: %s ===\n', scn.name);
    
    X_original = scn.X_val;
    mu_X = X_original; sigma_X = scn.sigma;
    
    % Scaler Y
    pareto = rand(NUM_SAMPLES, N_features).^(-1/ALPHA);
    signs = sign(rand(NUM_SAMPLES, N_features) - 0.5);
    X_raw = bsxfun(@plus, X_original, bsxfun(@times, pareto.*signs, 0.2 * X_original));
    X_raw = max(min(X_raw, max_bounds), min_bounds);
    X_std = (X_raw - mu_X) ./ sigma_X;
    
    Y_raw = predict_fn_local_energia(X_std, mu_X, sigma_X, mg, mg.Ts_sim, min_bounds, max_bounds);
    mu_Y = mean(Y_raw); sigma_Y = std(Y_raw); if sigma_Y < 1e-10, sigma_Y=1.0; end
    
    % LIME
    predict_fn = @(X) (predict_fn_local_energia(X, mu_X, sigma_X, mg, mg.Ts_sim, min_bounds, max_bounds) - mu_Y)/sigma_Y;
    
    w_mat = zeros(N_features, NUM_EXECUTIONS);
    parfor r=1:NUM_EXECUTIONS
        w_mat(:, r) = explain_instance_lime(zeros(1,2), predict_fn, NUM_SAMPLES, KERNEL_WIDTH, ALPHA);
    end
    
    weights_matrix = w_mat;
    save(fullfile('figures', ['lime_local_energia_' scn.name '.mat']), 'weights_matrix', 'feature_names_latex', 'scn');
end
fprintf('\n--- ANÁLISIS LOCAL ENERGÍA COMPLETADO ---\n');