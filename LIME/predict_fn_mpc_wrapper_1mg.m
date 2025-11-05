%% --- Archivo: predict_fn_mpc_wrapper_1mg.m ---
%
% Wrapper (puente) entre LIME y el controlador MPC (1-MG) compilado.
% Esta es la 'predict_fn' que LIME utiliza.
%
%--------------------------------------------------------------------------
function [decisiones_bombeo] = predict_fn_mpc_wrapper_1mg(muestras_std, mu, sigma, constants, controller_obj, min_bounds, max_bounds)
    % muestras_std: (N_samples, 6) datos perturbados por LIME
    % mu, sigma: Parámetros del scaler (z-score)
    % constants: Struct con datos fijos (vectores de pronóstico, historial, etc.)
    % controller_obj: El 'optimizer' de YALMIP compilado
    % min_bounds, max_bounds: Vectores fila de límites físicos
    
    N_samples = size(muestras_std, 1);
    decisiones_bombeo = zeros(N_samples, 1);
    
    % --- 1. Invertir la Estandarización ---
    muestras_originales = bsxfun(@plus, bsxfun(@times, muestras_std, sigma), mu);
    
    % --- 2. Aplicar Clipping (Asegurar validez física) ---
    muestras_originales = bsxfun(@min, muestras_originales, max_bounds);
    muestras_originales = bsxfun(@max, muestras_originales, min_bounds);
    
    % --- 3. Extraer Constantes Fijas (para legibilidad) ---
    % (Estas no son perturbadas)
    q_p_hist_0_const     = constants.q_p_hist_0;
    p_mgref_hist_0_const = constants.p_mgref_hist_0;
    k_mpc_actual_const   = constants.k_mpc_actual;
    Q_p_hist_mpc_const   = constants.Q_p_hist_mpc;
    
    % Vectores de pronóstico base (para escalar)
    p_dem_pred_base_full = constants.p_dem_pred_full;
    p_gen_pred_base_full = constants.p_gen_pred_full;
    q_dem_pred_base_full = constants.q_dem_pred_full;
    
    % Valores base k=1 (para calcular el escalado)
    P_dem_k1_base = p_dem_pred_base_full(1);
    P_gen_k1_base = p_gen_pred_base_full(1);
    Q_dem_k1_base = q_dem_pred_base_full(1);
    
    % --- 4. Loop: Evaluar cada muestra perturbada ---
    parfor i = 1:N_samples
        x_p = muestras_originales(i, :);
        
        % --- 4a. Decodificar 6 características perturbadas ---
        soe_p       = x_p(1); % Estado
        v_tank_p    = x_p(2); % Estado
        v_aq_p      = x_p(3); % Estado
        p_dem_k1_p  = x_p(4); % Feature de pronóstico (k=1)
        p_gen_k1_p  = x_p(5); % Feature de pronóstico (k=1)
        q_dem_k1_p  = x_p(6); % Feature de pronóstico (k=1)
        
        % --- 4b. Reconstruir Vectores de Pronóstico (Escalado) ---
        % (Sigue la lógica del Sistema 1)
        
        % P_dem
        if abs(P_dem_k1_base) > 1e-6
            scale_p_dem = p_dem_k1_p / P_dem_k1_base;
        else
            scale_p_dem = 1.0; % Evitar división por cero
        end
        p_dem_pred_p = max(p_dem_pred_base_full * scale_p_dem, 0);
        
        % P_gen
        if abs(P_gen_k1_base) > 1e-6
            scale_p_gen = p_gen_k1_p / P_gen_k1_base;
        else
            scale_p_gen = 1.0;
        end
        p_gen_pred_p = max(p_gen_pred_base_full * scale_p_gen, 0);
        
        % Q_dem
        if abs(Q_dem_k1_base) > 1e-6
            scale_q_dem = q_dem_k1_p / Q_dem_k1_base;
        else
            scale_q_dem = 1.0;
        end
        q_dem_pred_p = max(q_dem_pred_base_full * scale_q_dem, 0);
        
        % --- 4c. Llamar al Controlador MPC Compilado ---
        
        % Inputs = {soC_0_var, v_tank_0_var, v_aq_0_var, ...
        %           p_dem_pred_var, p_gen_pred_var, q_dem_pred_var, ...
        %           q_p_hist_0_var, p_mgref_hist_0_var, k_mpc_actual_var, Q_p_hist_mpc_var};
        
        Inputs_k = {
            soe_p, v_tank_p, v_aq_p, ...
            p_dem_pred_p, p_gen_pred_p, q_dem_pred_p, ...
            q_p_hist_0_const, p_mgref_hist_0_const, k_mpc_actual_const, Q_p_hist_mpc_const
        };
        
        try
            % El 'optimizer' devuelve {Outputs} y el flag de error
            [solution_outputs, problem_status] = controller_obj(Inputs_k);
            
            if problem_status == 0
                % {Q_p, P_mgref, Q_buy, s_pozo, ...}
                q_p_result = solution_outputs{1}; % Q_p es la primera salida
                decisiones_bombeo(i) = q_p_result(1); % Tomamos la primera decisión
            else
                % Si el optimizador falla (infactible), asumimos no bombear
                decisiones_bombeo(i) = 0.0;
            end
            
        catch matlab_err
            fprintf('Error al llamar al controlador de YALMIP (Muestra %d): %s\n', i, matlab_err.message);
            decisiones_bombeo(i) = 0.0;
        end
    end
end