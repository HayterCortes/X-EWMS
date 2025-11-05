%% --- Archivo: explain_instance_lime.m ---
%
% Implementación de LIME (Local Interpretable Model-agnostic Explanations)
% desde cero para un modelo de regresión.
%
% ** NOTA: Este archivo es genérico y se REUTILIZA del Sistema 1 sin cambios. **
%
% ** CORRECCIÓN (del S1): Reemplazado pdist2 (Toolbox) por bsxfun y sum (Base). **
% ** ACTUALIZACIÓN (del S1): Perturbación por Pareto (Bacevicius et al., 2025) **
%--------------------------------------------------------------------------
function [feature_weights] = explain_instance_lime(X_original_std, predict_fn_handle, num_samples, kernel_width, alpha)
    
    % X_original_std: La instancia (fila) a explicar, ya estandarizada.
    % predict_fn_handle: Handle a la función que toma (N_samples, N_features)
    %                    y devuelve (N_samples, 1) de predicciones.
    % num_samples: Nro de perturbaciones a generar (LIME 'num_samples').
    % kernel_width: Ancho del kernel exponencial.
    % alpha: Parámetro de forma de la distribución de Pareto.
    
    N_features = length(X_original_std);
    % --- INICIO DE ACTUALIZACIÓN (Estrategia de Perturbación) ---
    % La literatura (Bacevicius et al., 2025) sugiere que las 
    % perturbaciones de cola pesada (Pareto) son superiores a las 
    % Gaussianas (`randn`) para datos no lineales, mejorando la 
    % fidelidad y estabilidad.
    
    % --- PASO 1: Generar Perturbaciones (PARETO, no Gaussiano) ---
    
    % Usamos (1/U)^1/a para la distribución de Pareto
    pareto_noise = rand(num_samples, N_features).^(-1/alpha);
    
    % Ruido bidireccional
    signs = sign(rand(num_samples, N_features) - 0.5);
    X_perturbed_std = pareto_noise .* signs; 
    % --- FIN DE ACTUALIZACIÓN ---
    
    % --- PASO 2: Obtener Predicciones de la Caja Negra (MPC) ---
    fprintf('    LIME: Evaluando %d muestras perturbadas (Pareto) con el controlador MPC...\n', num_samples);
    Y_perturbed = feval(predict_fn_handle, X_perturbed_std); % (N_samples x 1)
    
    % --- PASO 3: Calcular Distancias y Pesos (Kernel) ---
    
    % --- INICIO DE CORRECCIÓN (Reemplazo de pdist2) ---
    % 1. Restar X_original (1xN) de cada fila de X_perturbed (MxN)
    diffs = bsxfun(@minus, X_perturbed_std, X_original_std);
    
    % 2. Elevar al cuadrado las diferencias
    diffs_sq = diffs.^2;
    
    % 3. Sumar las filas (dim 2) para obtener distancias cuadradas
    distances_sq = sum(diffs_sq, 2); % (Mx1)
    
    % 4. Raíz cuadrada para obtener la distancia euclidiana
    distances = sqrt(distances_sq); % (Mx1)
    % --- FIN DE CORRECCIÓN ---
    
    
    % Kernel exponencial (usado por LIME)
    kernel_sigma = kernel_width;
    
    weights = sqrt(exp(-(distances.^2) / (kernel_sigma^2))); 
    
    % --- PASO 4: Resolver Regresión Lineal Ponderada (WLS) ---
    
    % Queremos encontrar 'beta' en la ecuación: Y = X_aug * beta
    % X_aug incluye el término de intercepto (columna de unos)
    X_aug = [ones(num_samples, 1), X_perturbed_std]; 
    
    % lscov(A, b, w) resuelve el sistema A*x = b usando WLS con pesos 'w'.
    beta = lscov(X_aug, Y_perturbed, weights);
    
    % beta(1) es el intercepto (predicción local de LIME)
    % beta(2:end) son los pesos (importancia) de cada característica
    feature_weights = beta(2:end);
    
    fprintf('    LIME: Regresión lineal ponderada resuelta.\n');
end