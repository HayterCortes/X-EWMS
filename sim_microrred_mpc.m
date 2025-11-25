% --- sim_microrred_mpc.m (Versión Final: E_mg, Q_Tank_safe, P_batt) ---
function [SoC, V_tank, P_grid, Q_p, Q_DNO, P_pump, V_aq, h_p, Q_t, E_mg, Q_Tank_safe, P_batt] = sim_microrred_mpc(mg, P_dem, P_gen, Q_dem, hist_arranque)
    
    %% --- 1. Extracción de Parámetros y Preparación ---
    Ts_mpc = mg.Ts_mpc; Ts_sim = mg.Ts_sim;
    Nt_sim = size(P_dem, 1);
    paso_mpc_en_sim = Ts_mpc / Ts_sim;
    
    % Inicialización de vectores de registro
    SoC = zeros(Nt_sim, 1); 
    V_tank = zeros(Nt_sim, 1);
    P_grid = zeros(Nt_sim, 1); 
    Q_p = zeros(Nt_sim, 1);
    Q_DNO = zeros(Nt_sim, 1); 
    P_pump = zeros(Nt_sim, 1);
    Q_t = zeros(Nt_sim, 1); 
    V_aq = zeros(Nt_sim, 1); 
    h_p = zeros(Nt_sim, 1);
    
    % Variables de estado interno/control local (EXPLICIT LOGGING)
    E_mg = zeros(Nt_sim, 1);        % Error eléctrico
    Q_Tank_safe = zeros(Nt_sim, 1); % Salida segura agua
    P_batt = zeros(Nt_sim, 1);      % Salida potencia batería (NUEVO)
    
    % Condiciones iniciales
    SoC(1) = 0.5; 
    V_tank(1) = 20000;
    V_aq(1) = mg.V_aq_0; 
    h_p(1) = mg.h_p0;
    
    % Variables del MPC
    P_mgref_k = 0; 
    Q_p_k = 0; 
    Q_buy_k = 0; 
    Q_t_k = 0; 
    s_pozo_k = 0; 
    
    Q_p_hist_mpc = zeros(ceil(Nt_sim / paso_mpc_en_sim), 1);
    
    %% --- 2. Lazo Principal de Simulación ---
    for k = 1:Nt_sim - 1
        
        % --- Ejecución del MPC Supervisor (cada 30 min) ---
        if mod(k - 1, paso_mpc_en_sim) == 0
            k_mpc = (k - 1) / paso_mpc_en_sim + 1;
            fprintf('Ejecutando MPC Supervisor en t = %.1f horas... (k_mpc = %d)\n', (k-1)*Ts_sim/3600, k_mpc);
            
            datos_sim_sub.P_dem = submuestreo_max(P_dem(1:k, 1), paso_mpc_en_sim);
            datos_sim_sub.P_gen = submuestreo_max(P_gen(1:k, 1), paso_mpc_en_sim);
            datos_sim_sub.Q_dem = submuestreo_max(Q_dem(1:k, 1), paso_mpc_en_sim);
            
            hist_completo.P_dem = [hist_arranque.P_dem(:, 1); datos_sim_sub.P_dem];
            hist_completo.P_gen = [hist_arranque.P_gen(:, 1); datos_sim_sub.P_gen];
            hist_completo.Q_dem = [hist_arranque.Q_dem(:, 1); datos_sim_sub.Q_dem];
            
            hist_data.P_dem = hist_completo.P_dem(end - mg.max_lags_mpc + 1:end);
            hist_data.P_gen = hist_completo.P_gen(end - mg.max_lags_mpc + 1:end);
            hist_data.Q_dem = hist_completo.Q_dem(end - mg.max_lags_mpc + 1:end);
            
            [P_dem_pred, P_gen_pred, Q_dem_pred] = generar_predicciones_AR(hist_data, mg.N);
            
            if k_mpc == 1
                q_p_hist_0 = 0;
                p_mgref_hist_0 = 0;
            else
                q_p_hist_0 = Q_p_hist_mpc(k_mpc - 1);
                p_mgref_hist_0 = P_mgref_k;
            end
            
            [u_mpc] = controlador_mpc(SoC(k), V_tank(k), V_aq(k), ...
                P_dem_pred, P_gen_pred, Q_dem_pred, q_p_hist_0, p_mgref_hist_0, k_mpc, Q_p_hist_mpc);
            
            if ~isempty(u_mpc)
                P_mgref_k = u_mpc.P_mgref; 
                Q_p_k = u_mpc.Q_p;
                Q_buy_k = u_mpc.Q_buy; 
                Q_t_k = u_mpc.Q_t;
                s_pozo_k = u_mpc.s_pozo;
                Q_p_hist_mpc(k_mpc) = Q_p_k;
            else
                if k_mpc > 1, Q_p_hist_mpc(k_mpc) = Q_p_hist_mpc(k_mpc-1); end
            end
        end
        
        % --- DINÁMICA RÁPIDA (Controladores Locales) ---
        
        % 1. Capa Eléctrica
        P_pump_k_actual = (mg.Mp * 9800 * Q_p_k * (mg.h_ptub + mg.h_Tank_max)) / 1e6;
        P_pump(k) = P_pump_k_actual;
        
        P_net_k = P_dem(k, 1) + P_pump(k) - P_gen(k, 1);
        e_mg_k = P_mgref_k - P_net_k;
        E_mg(k) = e_mg_k; 
        
        P_B_actual = sim_energia_local_tesis(mg, e_mg_k, SoC(k), Ts_sim);
        
        % --- NUEVO: REGISTRO EXPLÍCITO DE POTENCIA BATERÍA ---
        P_batt(k) = P_B_actual;
        
        SoC(k+1) = SoC(k) - (P_B_actual * Ts_sim / 3600) / mg.E_batt_max;
        SoC(k+1) = min(max(SoC(k+1), mg.SoC_min + 1e-5), mg.SoC_max - 1e-5);
        P_grid(k) = P_net_k - P_B_actual;
        
        % 2. Capa Hídrica
        Q_Tank_final = sim_agua_local_tesis(mg, V_tank(k), Q_p_k, Q_buy_k, Q_t_k, Q_dem(k, 1));
        Q_Tank_safe(k) = Q_Tank_final;
        
        V_tank(k+1) = V_tank(k) + Q_Tank_final * Ts_sim;
        V_tank(k+1) = min(max(V_tank(k+1), 0), mg.V_max);
        
        % Registro acciones
        Q_p(k) = Q_p_k; 
        Q_DNO(k) = Q_buy_k; 
        Q_t(k) = Q_t_k;
        
        % Acuífero
        V_aq(k+1) = max(V_aq(k) + (mg.Rp * Ts_sim / 60) - Q_p_k * Ts_sim, 0);
        h_p(k+1) = mg.h_p0 + s_pozo_k;
    end
end