% --- configuracion_sistema.m (Versión 1-MG) ---
function mg = configuracion_sistema()
    % Esta función configura los parámetros para UNA micro-red (mg)
    % y los devuelve en una única struct.
    
    %% ==================== PARÁMETROS COMUNES ====================
    % Parámetros del acuífero (desde la tesis, Tabla 5.6)
    V_aq_0 = 1e6;             % Volumen inicial total del acuífero [L]
    S_aq   = 0.1906;          % Coef. de almacenamiento
    T_aq   = 35.1062 / 86400; % Transmisividad [m²/s]
    
    r_p    = 0.2;             % Radio del pozo [m] (antes era 'rp')
    
    h_p0   = 2;               % Profundidad inicial del pozo [m]
    
    % Recarga natural del acuífero
    Rp = 10000 / (24 * 60);   % Tasa de recarga total [L/min]
    
    %% ==================== MICRO-RED ÚNICA ====================
    % (Basada en la MG 1: 30 Viviendas)
    mg.nombre = 'Micro-red Unica (30 Viviendas)';
    mg.E_batt_max = 136; 
    mg.P_batt_max = 70.9565;
    mg.alpha_C = 1; 
    mg.alpha_D = 1;
    mg.SoC_min = 0.2; 
    mg.SoC_max = 0.8;
    mg.V_max = 40000; 
    mg.Mp = 30; 
    mg.Q_pump_max_unit = 30;
    
    %% =========== ASIGNAR PARÁMETROS GLOBALES Y DE CONTROL ===========
    % No se necesita bucle, se asigna directamente a la struct 'mg'
    
    mg.N = 48;
    mg.Ts_mpc = 30 * 60;
    mg.Ts_sim = 60;
    mg.max_lags_mpc = 48;
    
    % Parámetros del acuífero y pozo
    mg.V_aq_0 = V_aq_0;
    mg.S_aq = S_aq; 
    mg.T_aq = T_aq;
    mg.r_p = r_p; 
    mg.h_p0 = h_p0;
    mg.Rp = Rp;
    mg.s_max = 8;
    
    % Límites de la red
    mg.P_grid_max = 500; 
    mg.Q_DNO_max  = 1e6;
    
    % Parámetros físicos
    mg.h_ptub = 10; 
    mg.h_Tank_max = 3.6508;
    
    % Cooperación (se mantiene por consistencia de variables, pero no se usará)
    mg.Q_t_min = -100; 
    mg.Q_t_max = 100;
end