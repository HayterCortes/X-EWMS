%% --- Archivo: main_lime_local_agua.m ---
%
% ORQUESTADOR LIME LOCAL HÍDRICO (Análisis de Extremos)
%
% Objetivo:
%   Explicar el comportamiento del controlador en los puntos de
%   MÁXIMO LLENADO y MÁXIMO VACIADO del estanque.
%
%--------------------------------------------------------------------------
clear; clc; close all;
fprintf('--- INICIANDO ANÁLISIS LIME EXTREMOS (Local Agua) ---\n');

%% 1. Cargar Resultados y Buscar Extremos
try
    load('results_mpc_1mg/resultados_mpc_1mg_7dias.mat'); 
    load('utils/full_profiles_for_sim.mat', 'Q_dem_sim');
    
    % Búsqueda Automática de Instantes
    [val_max, k_max] = max(Q_Tank_safe); % Máximo Llenado (Flujo Positivo)
    [val_min, k_min] = min(Q_Tank_safe); % Máximo Vaciado (Flujo Negativo)
    
    fprintf('Puntos Críticos Encontrados:\n');
    fprintf('  -> Max Flow (Llenado): k=%d, Q=%.2f L/s\n', k_max, val_max);
    fprintf('  -> Min Flow (Vaciado): k=%d, Q=%.2f L/s\n', k_min, val_min);
    
catch
    error('Faltan archivos de resultados. Ejecute main_mpc_1mg.m primero.');
end

% Parámetros LIME
feature_names_latex = {'$V_{Tank}$', '$Q_{p}^{MPC}$', '$Q_{buy}$', '$Q_{L}$'};
N_features = length(feature_names_latex);
KERNEL_WIDTH = 0.75 * sqrt(N_features); 
NUM_EXECUTIONS = 30;      
NUM_SAMPLES = 1000;       
ALPHA = 3.0;              

% Límites Físicos
min_bounds = [0, 0, 0, 0];
max_bounds = [mg.V_max, mg.Mp*mg.Q_pump_max_unit, mg.Q_DNO_max, 10];

% Crear carpeta
if ~exist('figures', 'dir'), mkdir('figures'); end

%% 2. Definición de Escenarios (Dinámicos)
scenarios = struct();

% --- CASO 1: MÁXIMO CAUDAL (Llenado) ---
scenarios(1).name = 'Max_Flow_Filling';
day_max = floor(k_max * mg.Ts_sim / (3600*24)) + 1;
scenarios(1).title = sprintf('Max Filling (Day %d, $Q_{net}=%.2f$ L/s)', day_max, val_max);
scenarios(1).X_val = [V_tank(k_max), Q_p(k_max), Q_DNO(k_max), Q_dem_sim(k_max,1)];
scenarios(1).sigma = [mg.V_max/10, 1.0, 1.0, 0.5]; 

% --- CASO 2: MÍNIMO CAUDAL (Vaciado) ---
scenarios(2).name = 'Min_Flow_Emptying';
day_min = floor(k_min * mg.Ts_sim / (3600*24)) + 1;
scenarios(2).title = sprintf('Max Emptying (Day %d, $Q_{net}=%.2f$ L/s)', day_min, val_min);
scenarios(2).X_val = [V_tank(k_min), Q_p(k_min), Q_DNO(k_min), Q_dem_sim(k_min,1)];
scenarios(2).sigma = [mg.V_max/10, 1.0, 1.0, 0.5]; 

%% 3. Bucle Principal
for s = 1:length(scenarios)
    scn = scenarios(s);
    fprintf('\n=== PROCESANDO: %s ===\n', scn.name);
    
    X_original = scn.X_val;
    mu_X = X_original; 
    sigma_X = scn.sigma;
    
    % --- Entrenamiento Scaler Y ---
    pareto_noise = rand(NUM_SAMPLES, N_features).^(-1/ALPHA);
    signs = sign(rand(NUM_SAMPLES, N_features) - 0.5);
    
    X_train_raw = bsxfun(@plus, X_original(:)', bsxfun(@times, pareto_noise.*signs, 0.2 * X_original(:)'));
    X_train_raw = bsxfun(@min, bsxfun(@max, X_train_raw, min_bounds), max_bounds);
    
    X_train_std = bsxfun(@rdivide, bsxfun(@minus, X_train_raw, mu_X), sigma_X);
    Y_train_raw = predict_fn_local_agua(X_train_std, mu_X, sigma_X, mg, min_bounds, max_bounds);
    
    mu_Y = mean(Y_train_raw);
    sigma_Y = std(Y_train_raw);
    if sigma_Y < 1e-10, sigma_Y = 1.0; end
    
    % --- LIME ---
    predict_handle = @(X_std) (predict_fn_local_agua(X_std, mu_X, sigma_X, mg, min_bounds, max_bounds) - mu_Y) / sigma_Y;
    
    weights_matrix = zeros(N_features, NUM_EXECUTIONS);
    parfor run = 1:NUM_EXECUTIONS
        weights_matrix(:, run) = explain_instance_lime(zeros(1, N_features), predict_handle, NUM_SAMPLES, KERNEL_WIDTH, ALPHA);
    end
    
    % --- Guardar Resultados ---
    save_file = fullfile('figures', ['lime_local_agua_' scn.name '.mat']);
    save(save_file, 'weights_matrix', 'feature_names_latex', 'scn');
    fprintf('  Datos guardados en: %s\n', save_file);
end
fprintf('\n--- ANÁLISIS LOCAL AGUA COMPLETADO ---\n');