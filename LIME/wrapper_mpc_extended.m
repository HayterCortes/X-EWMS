%% --- Archivo: wrapper_mpc_extended.m ---
function Y_decisions = wrapper_mpc_extended(X_std, mu_X, sigma_X, mode, controller, estado, min_b, max_b)
    
    N_samples = size(X_std, 1);
    Y_decisions = zeros(N_samples, 1);
    
    % Des-estandarizar y Clipping
    X_real = bsxfun(@plus, bsxfun(@times, X_std, sigma_X), mu_X);
    X_real = bsxfun(@min, X_real, max_b);
    X_real = bsxfun(@max, X_real, min_b);
    
    % Constantes del estado original
    const = estado.constants;
    
    % Bases de pronóstico completas (48 pasos)
    p_dem_base = const.p_dem_pred_full;
    p_gen_base = const.p_gen_pred_full;
    q_dem_base = const.q_dem_pred_full;
    
    % Valores base para scaling
    P_L_base_val = p_dem_base(1);
    P_G_base_val = p_gen_base(1);
    Q_L_base_val = q_dem_base(1);
    
    % Inputs fijos MPC
    q_p_h0 = const.q_p_hist_0; p_mg_h0 = const.p_mgref_hist_0;
    k_mpc = const.k_mpc_actual; Q_p_h = const.Q_p_hist_mpc;
    
    parfor i = 1:N_samples
        row = X_real(i, :);
        
        % --- 1. Extraer Estados (Siempre son los primeros 3) ---
        soc = row(1); vt = row(2); eaw = row(3);
        
        % Vectores para el MPC (Inicializar con base)
        p_dem_in = p_dem_base;
        p_gen_in = p_gen_base;
        q_dem_in = q_dem_base;
        
        % --- 2. Lógica según Modo ---
        if strcmp(mode, 'RealOnly')
            % Features 4,5,6 son MEDICIONES REALES.
            % Asumimos que si la realidad cambia, todo el perfil se ajusta proporcionalmente.
            P_L_meas = row(4); P_G_meas = row(5); Q_L_meas = row(6);
            
            if abs(P_L_base_val)>1e-6, p_dem_in = p_dem_base * (P_L_meas / P_L_base_val); end
            if abs(P_G_base_val)>1e-6, p_gen_in = p_gen_base * (P_G_meas / P_G_base_val); end
            if abs(Q_L_base_val)>1e-6, q_dem_in = q_dem_base * (Q_L_meas / Q_L_base_val); end
            
        elseif strcmp(mode, 'Augmented')
            % Features 4,5,6 = PRONÓSTICOS (Tendencia Futura)
            % Features 7,8,9 = MEDICIONES REALES (Estado Actual k=1)
            
            P_L_hat = row(4); P_G_hat = row(5); Q_L_hat = row(6);
            P_L_mes = row(7); P_G_mes = row(8); Q_L_mes = row(9);
            
            % A. Aplicar Pronóstico (Escala pasos 2 a N)
            %    (O todo el vector, y luego sobrescribimos el 1)
            if abs(P_L_base_val)>1e-6, factor = P_L_hat/P_L_base_val; p_dem_in(2:end) = p_dem_base(2:end)*factor; end
            if abs(P_G_base_val)>1e-6, factor = P_G_hat/P_G_base_val; p_gen_in(2:end) = p_gen_base(2:end)*factor; end
            if abs(Q_L_base_val)>1e-6, factor = Q_L_hat/Q_L_base_val; q_dem_in(2:end) = q_dem_base(2:end)*factor; end
            
            % B. Aplicar Medición Real (Sobrescribe paso 1 estricto)
            %    Esto le dice al MPC: "Esto está pasando AHORA, aunque creas que el futuro será diferente"
            p_dem_in(1) = P_L_mes;
            p_gen_in(1) = P_G_mes;
            q_dem_in(1) = Q_L_mes;
        end
        
        % --- 3. Llamar al MPC ---
        Inputs = {soc, vt, eaw, p_dem_in, p_gen_in, q_dem_in, q_p_h0, p_mg_h0, k_mpc, Q_p_h};
        
        try
            [sol, flag] = controller(Inputs);
            if flag == 0
                q_res = sol{1}; Y_decisions(i) = q_res(1);
            else
                Y_decisions(i) = 0;
            end
        catch
            Y_decisions(i) = 0;
        end
    end
end