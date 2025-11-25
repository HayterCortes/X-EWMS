%% --- Archivo: predict_fn_local_agua.m ---
%
% Wrapper (puente) entre LIME y el Controlador Local Hídrico.
% Versión Actualizada: Ignora Q_t (Cooperación) para el análisis.
%
% Mapeo de Características (Features) en 'muestras_std' (4 columnas):
%   Col 1: V_Tank_actual [L]
%   Col 2: Q_p_mpc       [L/s]
%   Col 3: Q_buy_mpc     [L/s]
%   Col 4: Q_L_medido    [L/s]
%
% Salida (Y):
%   Q_Tank_final [L/s]: Caudal neto resultante.
%
%--------------------------------------------------------------------------
function [decisiones_local] = predict_fn_local_agua(muestras_std, mu, sigma, mg_params, min_bounds, max_bounds)
    
    N_samples = size(muestras_std, 1);
    decisiones_local = zeros(N_samples, 1);
    
    % 1. Invertir la Estandarización
    muestras_originales = bsxfun(@plus, bsxfun(@times, muestras_std, sigma), mu);
    
    % 2. Clipping (Límites Físicos)
    muestras_originales = bsxfun(@min, muestras_originales, max_bounds);
    muestras_originales = bsxfun(@max, muestras_originales, min_bounds);
    
    % 3. Bucle de Evaluación
    for i = 1:N_samples
        % Extraer características (Sin Q_t)
        V_Tank_p    = muestras_originales(i, 1);
        Q_p_mpc_p   = muestras_originales(i, 2);
        Q_buy_mpc_p = muestras_originales(i, 3);
        Q_L_p       = muestras_originales(i, 4);
        
        % Variable eliminada del análisis (Q_t = 0 siempre)
        Q_t_fijo = 0; 
        
        try
            % Llamada al simulador físico (que espera 5 argumentos de flujo)
            Q_final = sim_agua_local_tesis(...
                mg_params, ...
                V_Tank_p, ...
                Q_p_mpc_p, ...
                Q_buy_mpc_p, ...
                Q_t_fijo, ...    % <-- Pasamos 0 duro
                Q_L_p ...
            );
            decisiones_local(i) = Q_final;
        catch
            decisiones_local(i) = 0;
        end
    end
end