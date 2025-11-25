%% --- Archivo: predict_fn_local_energia.m ---
%
% Wrapper (puente) entre LIME y el Controlador Local Eléctrico.
% Objetivo: Explicar la gestión de la Batería (Reglas de Carga/Descarga).
%
% Mapeo de Características (Features) en 'muestras_std' (2 columnas):
%   Col 1: SoC   [0-1] (Estado de Carga)
%   Col 2: e_mg  [kW]  (Error de Potencia: Pref - Pnet)
%                      (Positivo = Falta potencia -> Descargar)
%                      (Negativo = Sobra potencia -> Cargar)
%
% Salida (Y):
%   P_B_actual [kW]: Potencia final de la batería (Pos=Descarga, Neg=Carga).
%
%--------------------------------------------------------------------------
function [decisiones_local] = predict_fn_local_energia(muestras_std, mu, sigma, mg_params, Ts_sim, min_bounds, max_bounds)
    
    N_samples = size(muestras_std, 1);
    decisiones_local = zeros(N_samples, 1);
    
    % 1. Invertir la Estandarización
    muestras_originales = bsxfun(@plus, bsxfun(@times, muestras_std, sigma), mu);
    
    % 2. Clipping (Límites Físicos)
    muestras_originales = bsxfun(@min, muestras_originales, max_bounds);
    muestras_originales = bsxfun(@max, muestras_originales, min_bounds);
    
    % 3. Bucle de Evaluación
    for i = 1:N_samples
        % Extraer características
        SoC_p  = muestras_originales(i, 1);
        e_mg_p = muestras_originales(i, 2);
        
        try
            % Llamada al simulador físico eléctrico
            % sim_energia_local_tesis(mg, e_mg, SoC, Ts)
            P_B_out = sim_energia_local_tesis(mg_params, e_mg_p, SoC_p, Ts_sim);
            
            decisiones_local(i) = P_B_out;
        catch
            decisiones_local(i) = 0;
        end
    end
end