%% --- Archivo: calculate_lime_stability.m (Versión 1-MG, Y-Estandarizada) ---
%
% Ejecuta el explainer LIME múltiples veces para el MPC de 1-MG.
%
% ** MODIFICACIÓN: Añadida la lógica para estandarizar (z-score) 
%   la variable de salida (Y, la decisión Q_p) además de las entradas (X).
%
%--------------------------------------------------------------------------
function [all_explanations, feature_names] = calculate_lime_stability(estado, controller_obj, params, NUM_EXECUTIONS)
    % Extraer estado original y nombres
    X_original = estado.X_original;
    feature_names = estado.feature_names;
    N_features = length(X_original); % N_features será 6
    
    % --- Límites de 6 características 1-MG ---
    min_bounds = [params.mg.SoC_min, 0.0, 0.0, 0.0, 0.0, 0.0];
    max_bounds = [params.mg.SoC_max, params.mg.V_max, inf, inf, inf, inf];
    
    % Parámetros de LIME
    alpha = 3.0;
    strength = 0.2;
    num_synthetic_samples = 1000; % Muestras para 'entrenar' los scalers X e Y
    num_explanation_samples = 1000; % Muestras para 'entrenar' el modelo LIME
    
    kernel_width = 0.75 * sqrt(N_features); 
    
    all_explanations = cell(NUM_EXECUTIONS, 1);
    
    fprintf('Iniciando %d ejecuciones de LIME (X e Y Estandarizados, N_features = %d)...\n', NUM_EXECUTIONS, N_features);
    
    for i = 1:NUM_EXECUTIONS
        run_start_time = tic;
        fprintf('  Iniciando ejecución %d/%d...\n', i, NUM_EXECUTIONS);
        
        % --- 1. Generar datos sintéticos para el Scaler ---
        pareto_noise = rand(num_synthetic_samples, N_features).^(-1/alpha);
        signs = sign(rand(num_synthetic_samples, N_features) - 0.5);
        bidirectional_noise = pareto_noise .* signs;
        
        X_original_row = X_original(:)'; % (1x6)
        scaled_noise_no_strength = bsxfun(@times, bidirectional_noise, X_original_row);
        scaled_noise = strength .* scaled_noise_no_strength;
        
        X_train_lime = bsxfun(@plus, X_original_row, scaled_noise);
        
        % --- 2. Clipping (Asegurar validez física) ---
        X_train_lime = max(min(X_train_lime, max_bounds), min_bounds);
        
        % --- 3. "Entrenar" el Scaler (z-score) para X (Entradas) ---
        mu_X = mean(X_train_lime, 1);
        sigma_X = std(X_train_lime, 0, 1);
        sigma_X(sigma_X < 1e-10) = 1.0;
        
        X_train_lime_std = bsxfun(@rdivide, ...
                             bsxfun(@minus, X_train_lime, mu_X), ...
                             sigma_X);
        
        X_original_std = (X_original_row - mu_X) ./ sigma_X; 
        
        % --- 4. Crear el Wrapper de Predicción "RAW" (Sin estandarizar Y) ---
        % Este es un wrapper intermedio para generar los datos Y para el scaler
        predict_fn_raw = @(X_std) predict_fn_mpc_wrapper_1mg( ...
            X_std, mu_X, sigma_X, estado.constants, controller_obj, ...
            min_bounds, max_bounds ...
        );
    
        % --- 5. "Entrenar" el Scaler (z-score) para Y (Salida) ---
        % ¡NUEVO PASO!
        % Esto es costoso: requiere llamar al MPC num_synthetic_samples veces
        fprintf('    LIME: Entrenando Y-Scaler (costo: %d llamadas al MPC)...\n', num_synthetic_samples);
        Y_train_lime = feval(predict_fn_raw, X_train_lime_std);
        
        % Calcular la media y std dev de las decisiones de salida
        mu_Y = mean(Y_train_lime, 1);
        sigma_Y = std(Y_train_lime, 0, 1);
        
        % Manejar el caso de una salida constante (ej. siempre 0)
        if sigma_Y < 1e-10
            sigma_Y = 1.0; 
        end
        fprintf('    LIME: Y-Scaler entrenado (mu_Y=%.2e, sigma_Y=%.2e).\n', mu_Y, sigma_Y);

        % --- 6. Crear el 'predict_fn' FINAL (Estandarizado) ---
        % Este es el wrapper que LIME usará. Llama al wrapper "RAW"
        % y luego aplica el Y-Scaler (mu_Y, sigma_Y) al resultado.
        predict_fn_std = @(X_std) ( ...
            feval(predict_fn_raw, X_std) - mu_Y ...
        ) / sigma_Y;
    
        % --- 7. Ejecutar el explainer LIME (desde cero) ---
        % Pasamos el wrapper Y-Estandarizado
        [feature_weights] = explain_instance_lime( ...
            X_original_std, ...
            predict_fn_std, ... % <-- Pasamos el wrapper final
            num_explanation_samples, ...
            kernel_width, ...
            alpha ...
        );
        
        % --- 8. Guardar los resultados ---
        % (Los pesos ahora son adimensionales: std_dev_Y / std_dev_X)
        explanation_list = cell(N_features, 2);
        for f = 1:N_features
            explanation_list{f, 1} = feature_names{f};
            explanation_list{f, 2} = feature_weights(f);
        end
        all_explanations{i} = explanation_list;
        
        run_time = toc(run_start_time);
        fprintf('  Ejecución %d completada en %.2f segundos.\n', i, run_time);
    end
end