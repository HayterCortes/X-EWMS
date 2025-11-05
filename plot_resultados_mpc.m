% --- plot_resultados_mpc.m (Versión 1-MG) ---
function plot_resultados_mpc(mg, SoC, V_tank, P_grid, Q_p, Q_DNO, P_pump, V_aq, Q_t, h_p)
    
    %% --- 1. Definición de Estilos y Parámetros ---
    t = (0:size(SoC, 1)-1) * mg.Ts_sim / 3600; 
    leyenda_mg = mg.nombre;
    fontSizeLabels = 12;
    lineWidth = 1.5;
    
    color_mg = [0, 0.4470, 0.7410]; % Azul
    
    if ~exist('results_mpc', 'dir'), mkdir('results_mpc'); end
    
    fprintf('Generando y exportando gráficos (1-MG) en formato PNG, EPS y FIG...\n');
    
    %% --- 2. Generación de Gráficos (Sin Subplots) ---
    
    % Gráfico 1: Estado de Carga (SoC) de Batería
    fig1 = figure('Name', 'SoC Batería (MPC)', 'Position', [100, 100, 800, 400]);
    plot(t, SoC * 100, 'LineWidth', lineWidth, 'Color', color_mg);
    hold on;
    yline(mg.SoC_min * 100, 'r--', 'LineWidth', 1);
    yline(mg.SoC_max * 100, 'r--', 'LineWidth', 1);
    hold off;
    title(['Estado de Carga de la Batería (' leyenda_mg ')']);
    ylabel('SoC [%]');
    ylim([0 100]);
    grid on;
    set(gca, 'FontSize', fontSizeLabels);
    xlim([t(1) t(end)]);
    xlabel('Tiempo [horas]');
    filename1 = 'results_mpc/SoC_bateria_mpc_1mg';
    saveas(fig1, [filename1 '.png']);
    print(fig1, filename1, '-depsc');
    savefig(fig1, [filename1 '.fig']);
    
    % Gráfico 2: Volumen en Estanque
    fig2 = figure('Name', 'Volumen Estanque (MPC)', 'Position', [100, 100, 800, 400]);
    plot(t, V_tank / 1000, 'LineWidth', lineWidth, 'Color', color_mg);
    hold on;
    yline(mg.V_max / 1000, 'r--', 'LineWidth', 1);
    hold off;
    title(['Volumen de Agua en Estanque (' leyenda_mg ')']);
    ylabel('Volumen [m^3]');
    grid on;
    set(gca, 'FontSize', fontSizeLabels);
    xlim([t(1) t(end)]);
    xlabel('Tiempo [horas]');
    filename2 = 'results_mpc/Volumen_estanque_mpc_1mg';
    saveas(fig2, [filename2 '.png']);
    print(fig2, filename2, '-depsc');
    savefig(fig2, [filename2 '.fig']);

    % Gráfico 3: Volumen del Acuífero
    fig3 = figure('Name', 'Volumen Acuífero (MPC)');
    plot(t, V_aq / 1000, 'k', 'LineWidth', lineWidth);
    title('Volumen del Acuífero Compartido');
    xlabel('Tiempo [horas]'); ylabel('Volumen [m^3]'); grid on;
    set(gca, 'FontSize', fontSizeLabels);
    filename3 = 'results_mpc/Volumen_acuifero_mpc_1mg';
    saveas(fig3, [filename3 '.png']);
    print(fig3, filename3, '-depsc');
    savefig(fig3, [filename3 '.fig']);

    % Gráfico 4: Caudal de Bombeo
    fig4 = figure('Name', 'Caudal de Bombeo (MPC)', 'Position', [100, 100, 800, 400]);
    plot(t, Q_p, 'LineWidth', lineWidth, 'Color', color_mg);
    title(['Caudal Extraído por Bomba (' leyenda_mg ')']);
    ylabel('Caudal [L/s]');
    grid on;
    set(gca, 'FontSize', fontSizeLabels);
    xlim([t(1) t(end)]);
    xlabel('Tiempo [horas]');
    filename4 = 'results_mpc/Caudal_bombeo_mpc_1mg';
    saveas(fig4, [filename4 '.png']);
    print(fig4, filename4, '-depsc');
    savefig(fig4, [filename4 '.fig']);

    % Gráfico 5: Potencia de Bombeo
    fig5 = figure('Name', 'Potencia de Bombeo (MPC)', 'Position', [100, 100, 800, 400]);
    plot(t, P_pump, 'LineWidth', lineWidth, 'Color', color_mg);
    title(['Potencia Consumida por Bomba (' leyenda_mg ')']);
    ylabel('Potencia [kW]');
    grid on;
    set(gca, 'FontSize', fontSizeLabels);
    xlim([t(1) t(end)]);
    xlabel('Tiempo [horas]');
    filename5 = 'results_mpc/Potencia_bombeo_mpc_1mg';
    saveas(fig5, [filename5 '.png']);
    print(fig5, filename5, '-depsc');
    savefig(fig5, [filename5 '.fig']);
    
    % Gráfico 6: Energía Comprada al DNO
    fig6 = figure('Name', 'Energía Comprada (MPC)', 'Position', [100, 100, 800, 400]);
    plot(t, P_grid, 'LineWidth', lineWidth, 'Color', color_mg);
    title(['Potencia Eléctrica Intercambiada con la Red (' leyenda_mg ')']);
    ylabel('Potencia [kW]');
    grid on;
    set(gca, 'FontSize', fontSizeLabels);
    xlim([t(1) t(end)]);
    xlabel('Tiempo [horas]');
    filename6 = 'results_mpc/Energia_comprada_mpc_1mg';
    saveas(fig6, [filename6 '.png']);
    print(fig6, filename6, '-depsc');
    savefig(fig6, [filename6 '.fig']);
    
    % Gráfico 7: Agua Comprada al DNO
    fig7 = figure('Name', 'Agua Comprada (MPC)', 'Position', [100, 100, 800, 400]);
    plot(t, Q_DNO, 'LineWidth', lineWidth, 'Color', color_mg);
    title(['Caudal de Agua Comprado a la Red (' leyenda_mg ')']);
    ylabel('Caudal [L/s]');
    grid on;
    set(gca, 'FontSize', fontSizeLabels);
    xlim([t(1) t(end)]);
    xlabel('Tiempo [horas]');
    filename7 = 'results_mpc/Agua_comprada_mpc_1mg';
    saveas(fig7, [filename7 '.png']);
    print(fig7, filename7, '-depsc');
    savefig(fig7, [filename7 '.fig']);
    
    % Gráfico 8: Cooperación Hídrica (Intercambio Qt)
    fig8 = figure('Name', 'Cooperación Hídrica (MPC)', 'Position', [100, 100, 800, 400]);
    plot(t, Q_t, 'LineWidth', lineWidth, 'Color', color_mg);
    hold on; yline(0, 'k--', 'LineWidth', 1); hold off;
    title(['Cooperación Hídrica (Q_t) (' leyenda_mg ')']);
    ylabel('Caudal [L/s]');
    grid on;
    set(gca, 'FontSize', fontSizeLabels);
    xlim([t(1) t(end)]);
    xlabel('Tiempo [horas]');
    filename8 = 'results_mpc/Cooperacion_hidrica_mpc_1mg';
    saveas(fig8, [filename8 '.png']);
    print(fig8, filename8, '-depsc');
    savefig(fig8, [filename8 '.fig']);
    
    % Gráfico 9: Descenso del Nivel del Pozo (Drawdown)
    fig9 = figure('Name', 'Descenso Pozo (MPC)', 'Position', [100, 100, 800, 400]);
    s_pozo = h_p - mg.h_p0; % s = h_p(t) - h_p(0)
    plot(t, s_pozo, 'LineWidth', lineWidth, 'Color', color_mg);
    hold on;
    yline(mg.s_max, 'r--', 'LineWidth', 1.5, 'DisplayName', 'Límite s_{max}');
    hold off;
    title(['Descenso del Nivel del Pozo (' leyenda_mg ')']);
    ylabel('Descenso [m]');
    grid on;
    set(gca, 'FontSize', fontSizeLabels);
    xlim([t(1) t(end)]);
    xlabel('Tiempo [horas]');
    filename9 = 'results_mpc/Descenso_pozo_mpc_1mg';
    saveas(fig9, [filename9 '.png']);
    print(fig9, filename9, '-depsc');
    savefig(fig9, [filename9 '.fig']);

    % Gráfico 10: Recursos Totales Comprados al DNO
    fig10 = figure('Name', 'Recursos Totales DNO (MPC)', 'Position', [100, 100, 800, 600]);
    sgtitle('Recursos Totales Comprados a la Red Externa (DNO)');
    
    % Subplot para Potencia Eléctrica
    subplot(2, 1, 1);
    P_DNO_total = P_grid; % Ya no es una suma
    plot(t, P_DNO_total, 'k', 'LineWidth', lineWidth);
    hold on;
    yline(mg.P_grid_max, 'r--', 'LineWidth', 1.5, 'DisplayName', 'Límite P_{grid,max}');
    hold off;
    title('Potencia Eléctrica Total');
    ylabel('Potencia [kW]');
    grid on;
    set(gca, 'FontSize', fontSizeLabels);
    xlim([t(1) t(end)]);
    
    % Subplot para Caudal de Agua
    subplot(2, 1, 2);
    Q_DNO_total = Q_DNO; % Ya no es una suma
    plot(t, Q_DNO_total, 'b', 'LineWidth', lineWidth);
    title('Caudal de Agua Total');
    ylabel('Caudal [L/s]');
    grid on;
    set(gca, 'FontSize', fontSizeLabels);
    xlim([t(1) t(end)]);
    xlabel('Tiempo [horas]');
    filename10 = 'results_mpc/Recursos_totales_DNO_mpc_1mg';
    saveas(fig10, [filename10 '.png']);
    print(fig10, filename10, '-depsc');
    savefig(fig10, [filename10 '.fig']);

    % Gráfico 11: Costo de Operación Acumulado
    fig11 = figure('Name', 'Costo Acumulado (MPC)');
    C_p = 110; % [CLP/kWh]
    C_q = 644; % [CLP/m^3]
    
    costo_energia_inst = (P_grid * (mg.Ts_sim / 3600)) * C_p;
    costo_agua_inst = (Q_DNO * mg.Ts_sim / 1000) * C_q;
    costo_total_acumulado = cumsum(costo_energia_inst + costo_agua_inst);
    
    plot(t, costo_total_acumulado, 'Color', [0.4940 0.1840 0.5560], 'LineWidth', lineWidth+0.5);
    title('Costo de Operación Acumulado (Energía + Agua)');
    xlabel('Tiempo [horas]');
    ylabel('Costo Acumulado [CLP]');
    grid on;
    set(gca, 'FontSize', fontSizeLabels);
    xlim([t(1) t(end)]);
    
    filename11 = 'results_mpc/Costo_operacion_acumulado_mpc_1mg';
    saveas(fig11, [filename11 '.png']);
    print(fig11, filename11, '-depsc');
    savefig(fig11, [filename11 '.fig']);
    
    close all;
    fprintf('Exportación (1-MG) completada.\n');
end