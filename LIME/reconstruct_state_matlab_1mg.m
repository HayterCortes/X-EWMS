%% --- Archivo: reconstruct_state_matlab_1mg.m ---
%
% Carga los resultados de la simulación 1-MG y reconstruye el estado 
% y las constantes necesarias para LIME en el instante K_GLOBAL_TARGET.
%
%--------------------------------------------------------------------------
function [estado, params] = reconstruct_state_matlab_1mg(K_GLOBAL_TARGET)
    
    % --- 1. Cargar Datos ---
    try
        results = load('results_mpc_1mg/resultados_mpc_1mg_7dias.mat');
        mg = results.mg;
    catch
        error('No se pudo cargar "results_mpc_1mg/resultados_mpc_1mg_7dias.mat". ¿Se ejecutó main_mpc_1mg.m?');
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
    
    % --- 2. Extraer Parámetros ---
    Ts_sim = mg.Ts_sim;         % 60s
    Ts_mpc = mg.Ts_mpc;         % 1800s
    paso_mpc_en_sim = Ts_mpc / Ts_sim; % 30
    N_horizon = mg.N;           % 48
    H_hist_theis = 48;          % Historial Theis (debe coincidir con el controller)
    
    if mod(K_GLOBAL_TARGET - 1, paso_mpc_en_sim) ~= 0
        error('K_GLOBAL_TARGET (%d) debe coincidir con un paso de decisión del MPC (ej. 1, 31, 61...).', K_GLOBAL_TARGET);
    end
    
    % --- 3. Calcular Índices ---
    % k_global_idx: Índice 1-based para los resultados (60s)
    k_global_idx = K_GLOBAL_TARGET;
    
    % k_mpc_idx: Índice 1-based para el MPC (30min)
    k_mpc_idx = (k_global_idx - 1) / paso_mpc_en_sim + 1;
    
    % --- 4. Reconstruir ESTADO (las 6 Features para LIME) ---
    
    % Estados Físicos (al inicio de k_global_idx)
    SoC_0_real = results.SoC(k_global_idx);
    V_t_0_real = results.V_tank(k_global_idx);
    V_aq_0_real = results.V_aq(k_global_idx);
    
    % Pronósticos (los que el MPC usó en k_global_idx)
    % Necesitamos regenerar el pronóstico exacto que vio el MPC
    
    % 4a. Reconstruir el historial de datos (en 30min) que vio el MPC
    datos_sim_sub.P_dem = submuestreo_max(profiles.P_dem_sim(1:k_global_idx, 1), paso_mpc_en_sim);
    datos_sim_sub.P_gen = submuestreo_max(profiles.P_gen_sim(1:k_global_idx, 1), paso_mpc_en_sim);
    datos_sim_sub.Q_dem = submuestreo_max(profiles.Q_dem_sim(1:k_global_idx, 1), paso_mpc_en_sim);
    
    hist_completo.P_dem = [hist_arranque.P_dem; datos_sim_sub.P_dem];
    hist_completo.P_gen = [hist_arranque.P_gen; datos_sim_sub.P_gen];
    hist_completo.Q_dem = [hist_arranque.Q_dem; datos_sim_sub.Q_dem];
            
    hist_data.P_dem = hist_completo.P_dem(end - mg.max_lags_mpc + 1:end);
    hist_data.P_gen = hist_completo.P_gen(end - mg.max_lags_mpc + 1:end);
    hist_data.Q_dem = hist_completo.Q_dem(end - mg.max_lags_mpc + 1:end);
            
    % 4b. Llamar al generador de predicciones
    [P_dem_pred_real, P_gen_pred_real, Q_dem_pred_real] = ...
        generar_predicciones_AR(hist_data, N_horizon);
    
    % 4c. Extraer las features (el primer valor del pronóstico)
    P_dem_k1_real = P_dem_pred_real(1);
    P_gen_k1_real = P_gen_pred_real(1);
    Q_dem_k1_real = Q_dem_pred_real(1);
    
    % --- Empaquetar 6 Features (X_original) ---
    estado.X_original = [
        SoC_0_real, ...
        V_t_0_real, ...
        V_aq_0_real, ...
        P_dem_k1_real, ...
        P_gen_k1_real, ...
        Q_dem_k1_real
    ];
    
    estado.feature_names = {
        'SoC Batería [0-1]', 
        'Volumen Estanque [L]', 
        'Volumen Acuífero [L]', 
        'Pronóstico P_dem [kW]',
        'Pronóstico P_gen [kW]',
        'Pronóstico Q_dem [L/s]'
    };

    % --- 5. Reconstruir CONSTANTES (Inputs fijos para el MPC) ---
    
    % Acciones previas (setpoints de la decisión k_mpc_idx - 1)
    if k_mpc_idx == 1
        q_p_hist_0_real = 0.0;
        p_mgref_hist_0_real = 0.0;
    else
        % Índice del resultado (60s) donde se aplicó la acción anterior
        k_prev_action_idx = (k_mpc_idx - 2) * paso_mpc_en_sim + 1;
        q_p_hist_0_real = results.Q_p(k_prev_action_idx);
        p_mgref_hist_0_real = results.P_grid(k_prev_action_idx); % P_grid es el P_mgref
    end
    
    % Historial de bombeo (Q_p_hist_mpc) para Theis
    % Necesitamos los H_hist_theis valores ANTERIORES
    Q_p_hist_mpc_real = zeros(H_hist_theis, 1);
    
    if k_mpc_idx > 1
        % Índice de inicio en los resultados (30min)
        start_idx = max(1, k_mpc_idx - H_hist_theis);
        end_idx = k_mpc_idx - 1;
        
        % Reconstruir el historial de 30min desde los resultados de 60s
        % (Tomamos el valor al inicio de cada ventana de 30min)
        Q_p_hist_mpc_steps = results.Q_p(1:paso_mpc_en_sim:end);
        
        hist_data_vec = Q_p_hist_mpc_steps(start_idx:end_idx);
        
        % Rellenar el vector (los más recientes al final)
        Q_p_hist_mpc_real(end - length(hist_data_vec) + 1 : end) = hist_data_vec;
    end
    
    % Empaquetar constantes
    estado.constants.p_dem_pred_full = P_dem_pred_real;
    estado.constants.p_gen_pred_full = P_gen_pred_real;
    estado.constants.q_dem_pred_full = Q_dem_pred_real;
    
    estado.constants.q_p_hist_0 = q_p_hist_0_real;
    estado.constants.p_mgref_hist_0 = p_mgref_hist_0_real;
    estado.constants.k_mpc_actual = k_mpc_idx;
    estado.constants.Q_p_hist_mpc = Q_p_hist_mpc_real;
    
    % Guardar la decisión real para validación
    estado.Q_p_real = results.Q_p(k_global_idx);
    
    % Guardar parámetros generales
    params.mg = mg;
    
end