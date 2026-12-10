%% gci_aerospike.m
% Grid convergence dell'aerospike B1 a Mach 7 (SA + JST, dominio Y4).
% Metodo di Roache / Celik et al. (2008), "Procedure for Estimation and
% Reporting of Uncertainty Due to Discretization in CFD Applications",
% J. Fluids Eng. 130(7). Stesse formule della sezione 4 del report.
%
% Griglie: 1 = fine (L3), 2 = medium (L2), 3 = coarse (L1).
% h = N^(-1/2) (2D), r21 = h2/h1, r32 = h3/h2.
% Valori PRELIMINARI (vedi report, sez. 5.3): da aggiornare dopo i run
% con criterio di Cauchy sul Cd.
 
clear; close all; clc;
 
%% ------------------------- DATI ---------------------------------------
% Numero di celle per livello (riga "NELEM=" del .su2).
N    = [75899, 151645, 302273];        % [L1 L2 L3]
lab  = {'L1','L2','L3'};
 
qoi(1).name = 'C_D';
qoi(1).val  = [0.465710, 0.474931, 0.482512];
qoi(2).name = 'P_{n,max} = p_{max}/(\gamma p_\infty)';
qoi(2).val  = [17.015, 17.244, 17.482];
 
Fs = 1.25;      % fattore di sicurezza (3 griglie)
 
%% ------------------------- CALCOLI ------------------------------------
h = N.^(-1/2);
% ordine Celik: 1 = fine -> indice 3 del vettore
h1 = h(3); h2 = h(2); h3 = h(1);
r21 = h2/h1;  r32 = h3/h2;
 
fprintf('h = N^(-1/2):  L1 %.4e  L2 %.4e  L3 %.4e\n', h);
fprintf('r21 = %.4f,  r32 = %.4f\n\n', r21, r32);
 
for k = 1:numel(qoi)
    phi1 = qoi(k).val(3); phi2 = qoi(k).val(2); phi3 = qoi(k).val(1);
    eps21 = phi2 - phi1;  eps32 = phi3 - phi2;
    R  = eps21/eps32;                   % rapporto di convergenza
    s  = sign(eps32/eps21);
 
    % ordine apparente per punto fisso (Celik eq. 5)
    p = 2;  % innesco
    for it = 1:200
        q    = log((r21^p - s)/(r32^p - s));
        pnew = abs(log(abs(eps32/eps21)) + q)/log(r21);
        if abs(pnew - p) < 1e-10, p = pnew; break; end
        p = pnew;
    end
 
    phiExt = (r21^p*phi1 - phi2)/(r21^p - 1);   % Richardson
    e21  = abs((phi1 - phi2)/phi1);
    e32  = abs((phi2 - phi3)/phi2);
    eExt = abs((phiExt - phi1)/phiExt);
    GCIf = Fs*e21/(r21^p - 1);
    GCIc = Fs*e32/(r32^p - 1);
    asym = GCIc/(r21^p*GCIf);
 
    if R > 0 && R < 1
        tipo = 'monotona';
    elseif R >= 1
        tipo = 'NON convergente (differenze non decrescenti)';
    else
        tipo = 'oscillante';
    end
 
    qoi(k).p = p; qoi(k).ext = phiExt; qoi(k).GCIf = GCIf;
    qoi(k).GCIc = GCIc; qoi(k).R = R; qoi(k).tipo = tipo;
 
    fprintf('=== %s ===\n', qoi(k).name);
    fprintf('  phi(L1,L2,L3)   = %.6g  %.6g  %.6g\n', phi3, phi2, phi1);
    fprintf('  eps32 = %+.5g   eps21 = %+.5g   R = eps21/eps32 = %.3f -> %s\n', ...
            eps32, eps21, R, tipo);
    fprintf('  ordine apparente p    = %.3f\n', p);
    fprintf('  phi_ext (Richardson)  = %.6g\n', phiExt);
    fprintf('  e21 = %.3f %%   e32 = %.3f %%   e_ext21 = %.3f %%\n', 100*e21, 100*e32, 100*eExt);
    fprintf('  GCI_fine = %.2f %%   GCI_coarse = %.2f %%\n', 100*GCIf, 100*GCIc);
    fprintf('  asintoticita GCI_c/(r^p GCI_f) = %.3f (~1)\n', asym);
    if R > 0 && R < 1
        fprintf('  risultato: %.5g +/- %.3g  (GCI_fine)\n\n', phi1, abs(phi1)*GCIf);
    else
        fprintf('  ATTENZIONE: griglie non in regime asintotico, p/GCI/phi_ext NON significativi.\n\n');
    end
end
 
%% ------------------------- GRAFICI ------------------------------------
figure('Color','w','Position',[100 100 1000 420]);
for k = 1:numel(qoi)
    subplot(1,2,k); hold on; grid on; box on;
    v = qoi(k).val;
    plot(h, v, 'ko-', 'MarkerFaceColor','k', 'LineWidth',1.2);
    for i = 1:3
        text(h(i), v(i), ['  ' lab{i}], 'VerticalAlignment','bottom');
    end
    if qoi(k).R > 0 && qoi(k).R < 1
        % curva di Richardson phi(h) = phi_ext + a h^p passante per L3
        p = qoi(k).p;  a = (v(3) - qoi(k).ext)/h(3)^p;
        hh = linspace(0, 1.05*max(h), 200);
        plot(hh, qoi(k).ext + a*hh.^p, 'b--', 'LineWidth',1);
        plot(0, qoi(k).ext, 'bs', 'MarkerFaceColor','b');
        errorbar(h(3), v(3), abs(v(3))*qoi(k).GCIf, 'r', 'LineWidth',1.2);
        text(0, qoi(k).ext, sprintf('  \\phi_{ext} (h \\rightarrow 0) = %.4f', qoi(k).ext), ...
             'Color','b', 'VerticalAlignment','top');
        text(h(3), v(3) + abs(v(3))*qoi(k).GCIf, ...
             sprintf('  L3 \\pm GCI_{fine} (%.1f %%)', 100*qoi(k).GCIf), ...
             'Color','r', 'VerticalAlignment','bottom');
        legend({'SU2', sprintf('Richardson, p = %.2f', p), ...
                sprintf('\\phi_{ext} = %.4g', qoi(k).ext), ...
                sprintf('GCI_{fine} = %.1f %%', 100*qoi(k).GCIf)}, ...
               'Location','best');
    else
        legend({'SU2 (non in regime asintotico: niente p, \phi_{ext}, GCI)'}, 'Location','best');
    end
    xlim([0, 1.1*max(h)]);
    xlabel('h = N^{-1/2}');  ylabel(qoi(k).name);
    title(sprintf('%s - %s', strtok(qoi(k).name,' '), qoi(k).tipo), 'FontWeight','normal');
end
print('-dpng', '-r150', 'gci_aerospike.png');
 