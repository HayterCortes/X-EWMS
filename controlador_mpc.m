% --- controlador_mpc.m (Versión 1-MG - CORREGIDA 5) ---
%
% ** CORRECCIÓN: Modificada la restricción de P_mgref (Línea 126)
%   para permitir la venta de energía (P_mgref < 0), 
%   evitando la infactibilidad por exceso de generación.
%
function [u_opt] = controlador_mpc(soC_0, v_tank_0, v_aq_0, p_dem_pred, p_gen_pred, q_dem_pred, q_p_hist_0, p_mgref_hist_0, k_mpc_actual, Q_p_hist_mpc)
    
    % Cargar la configuración del sistema (1-MG)
    mg = configuracion_sistema();
    
    %% --- 1. Parámetros ---
    N = mg.N; Ts = mg.Ts_mpc;
    
    % Costos
    C_p = 110; C_q = 644; lambda_P = 1e-1; lambda_Q = 1e-1;
    costo_shed_P = 1e9; costo_shed_Q = 1e9; costo_slack_EAW = 1e9;
    costo_slack_s_pozo = 1e9; 
    
    % Parámetros del acuífero
    S = mg.S_aq;      
    T = mg.T_aq;      
    r_p = mg.r_p;     
    s_max = mg.s_max;
    H_hist = 48;
    
    %% --- 2. Variables de Optimización ---
    P_mgref = sdpvar(N, 1, 'full'); 
    Q_p     = sdpvar(N, 1, 'full');
    Q_buy   = sdpvar(N, 1, 'full'); 
    P_B     = sdpvar(N, 1, 'full'); 
    P_p     = sdpvar(N, 1, 'full');
    
    SoC     = sdpvar(N+1, 1, 'full'); 
    V_tank  = sdpvar(N+1, 1, 'full');
    EAW     = sdpvar(N+1, 1, 'full');
    s_pozo  = sdpvar(N, 1, 'full'); 
    
    % Variables Slack
    slack_EAW = sdpvar(1, 1, 'full'); 
    P_shed = sdpvar(N, 1, 'full'); 
    Q_shed = sdpvar(N, 1, 'full');
    slack_s_pozo = sdpvar(N, 1, 'full');
    
    %% --- 3. Restricciones y Objetivo ---
    constraints = []; 
    objective = 0;
    
    constraints = [constraints, SoC(1) == soC_0, V_tank(1) == v_tank_0, EAW(1) == v_aq_0];
    constraints = [constraints, slack_EAW >= 0, P_shed >= 0, Q_shed >= 0, slack_s_pozo >= 0];
    
    delta_Q_p_futuro = sdpvar(N, 1, 'full');
    constraints = [constraints, delta_Q_p_futuro(1) == Q_p(1) - q_p_hist_0];
    for k = 2:N
        constraints = [constraints, delta_Q_p_futuro(k) == Q_p(k) - Q_p(k-1)];
    end
    
    % Bucle principal de restricciones (k = 1...N)
    for k = 1:N 
        
        % --- Modelo de Descenso del Pozo (Theis) ---
        descenso_sum = 0; 
        
        if k_mpc_actual > 1
            if isrow(Q_p_hist_mpc), Q_p_hist_mpc = Q_p_hist_mpc'; end
            
            l_start = max(1, k_mpc_actual - H_hist); 
            
            for l = l_start:(k_mpc_actual - 1)
                if l == 1
                    delta_Q_l = Q_p_hist_mpc(l);
                else
                    delta_Q_l = Q_p_hist_mpc(l) - Q_p_hist_mpc(l-1);
                end
                
                tiempo_pasos = (k_mpc_actual - l) + k;
                u_hist = (S * r_p^2) / (4 * T * tiempo_pasos * Ts);
                descenso_sum = descenso_sum + (delta_Q_l / 1000) * well_function(u_hist);
            end
        end
        
        % Cálculo del futuro (planificado)
        for l = 1:k
             u_futuro = (S * r_p^2) / (4 * T * (k - l + 1) * Ts);
             descenso_sum = descenso_sum + (delta_Q_p_futuro(l)/1000) * well_function(u_futuro);
        end
            
        constraints = [constraints, s_pozo(k) == (1 / (4*pi*T)) * descenso_sum];
        constraints = [constraints, s_pozo(k) <= s_max + slack_s_pozo(k)]; 
        
        % --- Restricciones de la MG (sin bucle 'i') ---
        
        constraints = [constraints, P_mgref(k) == (p_dem_pred(k) - P_shed(k)) - p_gen_pred(k) + P_p(k) - P_B(k)];
            
        demanda_real_agua = q_dem_pred(k) - Q_shed(k);
        Q_tank_net = Q_p(k) + Q_buy(k) - demanda_real_agua;
        constraints = [constraints, V_tank(k+1) == V_tank(k) + Q_tank_net * Ts];
            
        constraints = [constraints, P_p(k) == mg.Mp * 9800 * Q_p(k) * (mg.h_ptub + mg.h_Tank_max) / 1e6];
        
        constraints = [constraints, mg.E_batt_max * SoC(k+1) == mg.E_batt_max * SoC(k) - P_B(k) * (Ts/3600)];
        constraints = [constraints, mg.SoC_min <= SoC(k+1) <= mg.SoC_max];
        P_chg_max = mg.alpha_C * mg.P_batt_max * (1 - SoC(k));
        P_dis_max = mg.alpha_D * mg.P_batt_max * SoC(k);
        constraints = [constraints, -P_chg_max <= P_B(k) <= P_dis_max];
            
        constraints = [constraints, 0 <= V_tank(k+1) <= mg.V_max];
        constraints = [constraints, 0 <= Q_p(k) <= mg.Mp * mg.Q_pump_max_unit];
        constraints = [constraints, 0 <= Q_buy(k)];
        
        % --- INICIO DE CORRECCIÓN ---
        constraints = [constraints, -mg.P_grid_max <= P_mgref(k) <= mg.P_grid_max];
        % --- FIN DE CORRECCIÓN ---
        constraints = [constraints, 0 <= Q_buy(k) <= mg.Q_DNO_max];
        
        % --- Costos ---
        P_DNO_k = P_mgref(k); 
        Q_DNO_k = Q_buy(k);
        
        costo_energia = C_p * P_DNO_k * (Ts/3600); 
        costo_agua = C_q * (Q_DNO_k * Ts / 1000);
        
        if k == 1
            delta_P = P_mgref(k) - p_mgref_hist_0;
            delta_Q = Q_p(k) - q_p_hist_0; 
        else
            delta_P = P_mgref(k) - P_mgref(k-1); 
            delta_Q = Q_p(k) - Q_p(k-1); 
        end
        costo_suavizado = lambda_P * (delta_P^2) + lambda_Q * (delta_Q^2);
        
        costo_penalizacion_P = costo_shed_P * P_shed(k) * (Ts/3600);
        costo_penalizacion_Q = costo_shed_Q * Q_shed(k) * Ts / 1000;
        
        objective = objective + costo_energia + costo_agua + costo_suavizado + costo_penalizacion_P + costo_penalizacion_Q;
    end
    
    % --- Restricciones Acuífero (global) ---
    recarga_por_paso = (mg.Rp * (Ts / 60)); 
    recarga_vector = recarga_por_paso * ones(N, 1);
    bombeo_vector = Q_p * Ts; 
    
    constraints = [constraints, EAW(2:N+1) == EAW(1:N) + recarga_vector - bombeo_vector];
    constraints = [constraints, EAW(N+1) >= mg.V_aq_0 - slack_EAW];
    
    % --- Costos Slack Globales ---
    objective = objective + costo_slack_EAW * slack_EAW + costo_slack_s_pozo * sum(slack_s_pozo);
    
    %% --- 4. Resolución ---
    options = sdpsettings('verbose', 0, 'solver', 'gurobi'); 
    sol = optimize(constraints, objective, options);
    
    %% --- 5. Salida ---
    if sol.problem == 0
        u_opt.P_mgref = value(P_mgref(1)); 
        u_opt.Q_p = value(Q_p(1));
        u_opt.Q_buy = value(Q_buy(1));
        u_opt.Q_t = 0; 
        u_opt.s_pozo = value(s_pozo(1));
    else
        u_opt = [];
        fprintf('Error en YALMIP (controlador_mpc): %s (GUROBI)\n', sol.info);
    end
end