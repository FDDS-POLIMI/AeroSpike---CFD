clear all, close all, clc

% =========================================================================
% MeshMatlab_sharp.m
% Versione SHARP (punta conica) di "MeshMatlab spike.m" (punta emisferica).
% Dominio, corpo, strato limite di stelo/calotta/cilindro, legge dei
% triangoli, livelli di raffinamento e vincolo ARmax sono gli STESSI
% dell'emisferico: cambia solo la geometria della punta.
% Lo script scrive SOLO il .geo. La mesh si genera poi in Gmsh:
%     gmsh -2 nomefile.geo -format su2 -o spiked_mesh.su2
%
% Cosa cambia rispetto all'emisferico:
%  - aerodome, spigolo convesso P4, retro e blocco d'angolo 1 non esistono;
%  - al loro posto: ventaglio (fan) attorno all'apice + striscia sul cono;
%  - tra cono (T_BL_tip) e stelo (T_BL) c'e' un blocco trapezoidale di
%    raccordo in cui lo spessore cresce in modo lineare. Un blocco
%    transfinite vuole lo stesso numero di strati sui due lati opposti,
%    quindi sul cono NBL_tip = NBL e si ricalcola solo GR_tip.
%
% Dominio: meridiano 2D assialsimmetrico, asse x = asse di simmetria,
% flusso in +x, origine nel naso del corpo.
%
%   P10 ------------------------ farfield ------------------------ P9
%    |                                                              |
%  inlet                       (zona a triangoli)                 outlet
%    |                                              Q7 __________ Q8
%    |                                         body /  cylinder   |
%    |  fan A3___cono____Bo___Co____ stelo ____  __/P7 __________ P8
%    P1--A2-P2-----------B----C_______________I_/
%               (asse)                      G-P5-J
%
% Geometria S1 (Barada & Celik, JAFM 2026, Tab. 1):
%   L/Rb = 2, Rs/Rb = 0.1, theta = 10 deg   (S2: L/Rb = 3)
% =========================================================================

%% ---------------- PARAMETRI ----------------
% Geometria
D  = 0.040;           % [m] diametro del corpo (40 mm -> Re_D = 4e5)
Rb = D/2;             % raggio del corpo
Ls = 2.0*Rb;          % lunghezza dello spike, dal naso del corpo alla punta
Rs = 0.10*Rb;         % raggio dello stelo
theta_deg = 10;       % [deg] SEMIangolo del cono (tra asse e parete)
theta = theta_deg*pi/180;
Lcone = Rs/tan(theta); % lunghezza assiale del cono

% Dominio SEMICIRCOLARE di raggio Rff centrato nel naso del corpo (0,0),
% poi tratto orizzontale fino all'outlet (come l'emisferico).
%   Serie 1: Rff varia, H (celle al farfield) FISSO = H della mesh della GCI
%   Serie 2: Rff e H crescono insieme (stessa pendenza kGrow della legge)
Serie = 1;            % <-- 1 oppure 2
RffRb = 4;            % <-- raggio del semicerchio in raggi del corpo
Rff   = RffRb*Rb;
xOut  = Rb + 2.0*Rb;  % outlet: 2 Rb di cilindro dopo la spalla
H_GCI = 2.95e-3;      % [m] H della mesh della GCI (livello 1)

% Livello di raffinamento (Lab 06): r = sqrt(2) tra livelli successivi
RefinementLevel = 2;  % 1 = coarse, 2 = medium, 3 = fine, ...
f = sqrt(2)^(RefinementLevel - 1);
TipRefine = true;     % fascia di triangoli fini attorno a apice e cono
T_BL_tip_mm = 0.5;    % [mm] BL sul cono (= aerodome dell'emisferico)
T_BL_mm     = 0.885;  % [mm] BL stelo + blunt body (calotta + cilindro)
Ltrans_mm   = 2.0;    % [mm] lunghezza del raccordo T_BL_tip -> T_BL sullo stelo
sTip_mm   = 0.1;      % [mm] celle attorno alla punta al livello 1 (scalate con 1/f)
GR_L1     = 1.08;     % growth ratio del BL al livello 1 (ricalcolato per chiudere su T_BL)
ARmax = 1.20;         % limite AR dell'ultimo strato
assert(ARmax > 1, 'ARmax deve essere > 1');

% Marker di parete: true  -> "spike", "body", "cylinder" (come nei config.cfg)
%                   false -> unico marker "wall" (come MeshMatlab spike.m)
SplitWall = true;

geoName = sprintf('sharp_mesh_FF_S%d_R%g_L%d_th%g_TBLtip%03d_TBL%03d_s%03d_GR%03d_AR%03d.geo', ...
    Serie, RffRb, RefinementLevel, theta_deg, round(T_BL_tip_mm*1000), ...
    round(T_BL_mm*1000), round(sTip_mm*1000), round(GR_L1*100), round(ARmax*100));

% Spaziature di riferimento (scalate con f)
h = Rb/50/f;          % 0.4 mm al livello 1
dsBody = 0.50;

% Crescita delle celle lontano dal corpo (Lab 06, Distance + Threshold):
% s(d) = s0                      per d <= dNear0
% s(d) = s0 + kGrow*(d - dNear0) per d > dNear0, fino a H
dNear0 = 0.15*Rb;     % fascia vicino a parete a dimensione costante s0 (3 mm)
kGrow  = 0.05;        % pendenza della crescita, come nel lab
dFar   = Rff - Rb;    % distanza dal corpo del farfield
s0     = dsBody*h;    % triangoli a ridosso delle strisce (0.2 mm al livello 1)
if Serie == 1
    H = H_GCI/f;                          % serie 1: H fisso
else
    H = s0 + kGrow/f*(dFar - dNear0);     % serie 2: H cresce con Rff
end
dH = dNear0 + (H - s0)/(kGrow/f);         % distanza a cui la legge raggiunge H
fprintf('Serie %d, Rff = %g Rb: H = %.3g mm (raggiunto a %.1f mm dalle strisce)\n', Serie, RffRb, H*1e3, dH*1e3);

% Strato limite
T_BL_tip = T_BL_tip_mm*1e-3; % [m] spessore sul cono (fisso sui livelli)
T_BL     = T_BL_mm*1e-3;     % [m] spessore stelo e blunt body (fisso sui livelli)
Ltrans   = Ltrans_mm*1e-3;   % [m] fisso sui livelli
assert(all(isfinite([T_BL_tip,T_BL])) && T_BL_tip > 0 && T_BL > 0, 'Spessori BL non validi');
y1_L1 = 1.0e-5;       % [m] prima cella al livello 1

% Raffinamento della punta: stessa legge dell'emisferico, ma la fascia segue
% apice + cono (urto conico e urto di separazione invece dell'urto di prua).
%   s(d) = sTip                         per d <= dTip
%   s(d) = sTip + kTip*(d - dTip)       fino a raggiungere s0, poi legge globale
sTip = sTip_mm*1e-3/f; % [m] dimensione delle celle attorno alla punta
dTip = 3.5e-3;         % [m] spessore della fascia fine (fisso sui livelli)
kTip = 0.10/f;         % pendenza di raccordo sTip -> s0

%% ---------------- STRATO LIMITE: NUMERO DI STRATI ----------------
% Livello 1: N dalla progressione geometrica (appunti Lab 05, par. 6.2)
NBL_L1 = ceil(log(1 + T_BL*(GR_L1 - 1)/y1_L1)/log(GR_L1));
% Livello generico (appunti Lab 06): T_BL fisso, y1 e numero di strati
% scalati di f, GR ricalcolato per chiudere su T_BL.
y1  = y1_L1/f;
NBL = ceil(NBL_L1*f);
GR  = fzero(@(r) y1*(r^NBL - 1)/(r - 1) - T_BL, [1 + 1e-9, 2]);
hLast = y1*GR^(NBL - 1);

% Cono: stessa prima cella e STESSO numero di strati (serve al raccordo).
NBL_tip = NBL;
assert(T_BL_tip > NBL_tip*y1, 'T_BL_tip troppo piccolo per NBL strati di altezza y1');
GR_tip = fzero(@(r) y1*sum(r.^(0:NBL_tip-1)) - T_BL_tip, [1, 2]);
hLast_tip = y1*GR_tip^(NBL_tip - 1);

fprintf('Livello %d: y1 = %.3g m, NBL = %d, GR = %.4f, ultimo strato = %.3g m\n', ...
        RefinementLevel, y1, NBL, GR, hLast);
fprintf('Cono: T_BL = %.3g mm, NBL = %d, GR = %.4f, ultimo strato = %.3g m\n', ...
        T_BL_tip_mm, NBL_tip, GR_tip, hLast_tip);

%% ---------------- PUNTI ----------------
xK = -Ls + Lcone;                       % giunzione cono/stelo
xC = xK + Ltrans;                       % fine raccordo sullo stelo
xJ = Rb - sqrt(Rb^2 - Rs^2);            % giunzione stelo/calotta

% Spigolo concavo stelo/calotta: I = intersezione delle due linee offset
% (stelo: y = Rs + T_BL; calotta: cerchio di raggio Rb + T_BL)
yI = Rs + T_BL;
xI = Rb - sqrt((Rb + T_BL)^2 - yI^2);
% J = proiezione di I sulla calotta (lungo il raggio)
dI  = [xI - Rb, yI]/norm([xI - Rb, yI]);
xJb = Rb + Rb*dI(1);
yJb = Rb*dI(2);

% Controlli geometrici
if theta <= 0 || theta >= pi/2, error('theta deve essere tra 0 e 90 gradi'); end
if xC >= xI, error('stelo troppo corto per cono + raccordo'); end
if Rff <= Ls + T_BL_tip, error('farfield troppo vicino alla punta'); end

% [x, y] di ogni punto: l'indice di riga e' l'ID del punto in Gmsh
P = [ -Rff,       0;          %  1 P1  asse, inizio arco (inlet)
      -Ls,        0;          %  2 P2  apice del cono
      -Ls - T_BL_tip, 0;      %  3 A2  offset dell'apice sull'asse
      -Ls - T_BL_tip*sin(theta), T_BL_tip*cos(theta); % 4 A3 offset dell'apice, normale al cono
      xK,         Rs;         %  5 B   giunzione cono/stelo (parete)
      xK - T_BL_tip*tan(theta/2), Rs + T_BL_tip;      % 6 Bo offset di B, sulla bisettrice
      xC,         Rs;         %  7 C   fine raccordo (parete)
      xC,         Rs + T_BL;  %  8 Co  fine raccordo (offset)
      xI,         Rs;         %  9 G   stelo, inizio blocco d'angolo
      xJ,         Rs;         % 10 P5  spigolo concavo stelo/calotta
      xJb,        yJb;        % 11 J   calotta, fine blocco d'angolo
      Rb,         0;          % 12 C6  centro calotta
      Rb,         Rb;         % 13 P7  spalla
      xOut,       Rb;         % 14 P8  fine cilindro
      xI,         yI;         % 15 I   angolo interno del blocco d'angolo
      Rb,         Rb + T_BL;  % 16 Q7  offset spalla
      xOut,       Rb + T_BL;  % 17 Q8  offset fine cilindro
      xOut,       Rff;        % 18 P9
      0,          Rff;        % 19 P10 fine arco
      0,          0];         % 20 O   centro del semicerchio

% Dimensione di riferimento ai punti (usata solo dalla zona a triangoli)
lc = h*ones(size(P,1),1);
lc([1 18 19 20]) = H;

%% ---------------- DIVISIONI TANGENZIALI: VINCOLO AR ----------------
% AR geometrico = lato piu lungo / lato piu corto dell'ultimo quad ideale.
% Il blocco concavo 5 non ha un lato a contatto coi triangoli:
% non e' incluso nella definizione di ultimo layer esterno.
lenStem = xI - xC;
angBody = atan2(yJb, xJb - Rb) - pi/2;
lenCyl  = xOut - Rb;
AR = @(v) max(v)/min(v);

% Fan attorno all'apice: dall'asse alla normale al cono (90 deg - theta).
[NFan, arFan, sFanOuter] = arcAR(T_BL_tip, pi/2 - theta, hLast_tip, ARmax);

% Cono: divisioni uniformi, celle quasi isotrope all'interfaccia.
% Bi/Ai (Ci) = bordo interno dell'ultimo strato.
wTip = 1 - hLast_tip/T_BL_tip;
w    = 1 - hLast/T_BL;
Ai = P(2,:) + wTip*(P(4,:) - P(2,:));
Bi = P(5,:) + wTip*(P(6,:) - P(5,:));
Ci = P(7,:) + w*(P(8,:) - P(7,:));
lenConeOuter = norm(P(6,:) - P(4,:));
NCone = max(1, round(lenConeOuter/hLast_tip));
sConeOuter = lenConeOuter/NCone;
arCone = stripAR(Ai, Bi, P(4,:), P(6,:), NCone, 1);

% Raccordo trapezoidale: le celle crescono da hLast_tip a hLast.
[NTrans, rTrans, arTrans, dsTrans] = transAR(Bi, Ci, P(6,:), P(8,:), ARmax);

% Stelo: il raccordo arriva gia' a hLast, quindi bastano celle uniformi.
NStem = max(1, round(lenStem/hLast));
sStem = lenStem/NStem;
arStem = AR([hLast, sStem]);

% Calotta e cilindro: identici all'emisferico.
[NBody, arBody, sBodyOuter] = arcAR(Rb+T_BL, angBody, hLast, ARmax);
NCyl = ceil(lenCyl/(ARmax*hLast));
sCylOuter = lenCyl/NCyl;
arCyl = AR([hLast,sCylOuter]);

% Raccordo con la zona triangolare: campi locali su TUTTI i bordi esterni.
% Sul raccordo la spaziatura cresce: i triangoli la seguono punto per punto
% (campo MathEval piu' sotto), non si usa la minima su tutto il bordo.
sEdge  = [sFanOuter; sConeOuter; min(dsTrans); sStem; sBodyOuter; sCylOuter];
cEdge  = [3; 6; 9; 12; 18; 21];
arEdge = [arFan; arCone; arTrans; arStem; arBody; arCyl];
nEdge  = [NFan; NCone; NTrans; NStem; NBody; NCyl];
labels = {'Fan apice', 'Cono', 'Raccordo', 'Stelo', 'Calotta', 'Cilindro'};
for k = 1:numel(cEdge)
    fprintf('%-10s N=%4d  ds_min=%.5f mm  AR_last=%.5f\n', ...
        labels{k}, nEdge(k), 1e3*sEdge(k), arEdge(k));
end
fprintf('AR_last teorico max = %.5f (limite %.2f)\n', max(arEdge), ARmax);
assert(all(arEdge <= ARmax+1e-10), 'Limite AR teorico non rispettato');

%% ---------------- SCRITTURA DEL FILE .geo ----------------
fid = fopen(geoName, 'w');
assert(fid >= 0, 'Impossibile scrivere il file GEO');

fprintf(fid, '// Spiked blunt body, punta SHARP - generato da MeshMatlab_sharp.m\n');
fprintf(fid, '// Semiangolo del cono = %g deg, L/Rb = %g, Rs/Rb = %g\n', theta_deg, Ls/Rb, Rs/Rb);
fprintf(fid, '// Refinement level %d: y1 = %.4g m, NBL = %d, GR = %.6f, T_BL = %.4g m\n', ...
        RefinementLevel, y1, NBL, GR, T_BL);
fprintf(fid, '// Cono: NBL = %d, GR = %.6f, T_BL_tip = %.4g m\n\n', NBL_tip, GR_tip, T_BL_tip);

fprintf(fid, '//---------------------\n// Points\n//---------------------\n');
for iPoint = 1:size(P,1)
    fprintf(fid, 'Point(%d) = {%.10g, %.10g, 0.0, %.10g};\n', iPoint, P(iPoint,1), P(iPoint,2), lc(iPoint));
end

fprintf(fid, '\n//---------------------\n// Curves\n//---------------------\n');
fprintf(fid, '// Sintax: Line(ID) = {Start, End};  Circle(ID) = {Start, Center, End};\n');
% Asse e ventaglio sull'apice
fprintf(fid, 'Line(1)    = {1, 3};        // asse a monte\n');
fprintf(fid, 'Line(2)    = {2, 3};        // asse, lato del ventaglio (parete -> fuori)\n');
fprintf(fid, 'Circle(3)  = {3, 2, 4};     // arco del ventaglio\n');
fprintf(fid, 'Line(4)    = {2, 4};        // normale al cono nell''apice\n');
% Striscia cono
fprintf(fid, 'Line(5)    = {2, 5};        // parete cono\n');
fprintf(fid, 'Line(6)    = {4, 6};        // offset cono\n');
fprintf(fid, 'Line(7)    = {5, 6};        // bisettrice in B\n');
% Raccordo cono/stelo
fprintf(fid, 'Line(8)    = {5, 7};        // parete raccordo\n');
fprintf(fid, 'Line(9)    = {6, 8};        // offset raccordo\n');
fprintf(fid, 'Line(10)   = {7, 8};        // normale in C\n');
% Striscia stelo
fprintf(fid, 'Line(11)   = {7, 9};        // parete stelo\n');
fprintf(fid, 'Line(12)   = {8, 15};       // offset stelo\n');
fprintf(fid, 'Line(13)   = {9, 15};       // normale in G\n');
% Blocco d'angolo (stelo/calotta)
fprintf(fid, 'Circle(14) = {10, 12, 11};  // parete calotta dentro il blocco (fine in P5)\n');
fprintf(fid, 'Line(15)   = {10, 9};       // parete stelo dentro il blocco (fine in P5)\n');
fprintf(fid, 'Line(16)   = {11, 15};      // normale in J\n');
% Striscia calotta
fprintf(fid, 'Circle(17) = {11, 12, 13};  // parete calotta\n');
fprintf(fid, 'Circle(18) = {15, 12, 16};  // offset calotta\n');
fprintf(fid, 'Line(19)   = {13, 16};      // normale in P7\n');
% Striscia cilindro
fprintf(fid, 'Line(20)   = {13, 14};      // parete cilindro\n');
fprintf(fid, 'Line(21)   = {16, 17};      // offset cilindro\n');
fprintf(fid, 'Line(22)   = {14, 17};      // normale in P8 (outlet)\n');
% Contorno esterno
fprintf(fid, 'Line(23)   = {17, 18};      // outlet\n');
fprintf(fid, 'Line(24)   = {18, 19};      // farfield (tratto orizzontale)\n');
fprintf(fid, 'Circle(25) = {19, 20, 1};   // inlet: arco di raggio Rff centrato in O\n');

fprintf(fid, '\n//---------------------\n// Surfaces\n//---------------------\n');
fprintf(fid, 'Curve Loop(1) = {4, -3, -2};            // fan sull''apice\n');
fprintf(fid, 'Curve Loop(2) = {5, 7, -6, -4};         // striscia cono\n');
fprintf(fid, 'Curve Loop(3) = {8, 10, -9, -7};        // raccordo trapezoidale\n');
fprintf(fid, 'Curve Loop(4) = {11, 13, -12, -10};     // striscia stelo\n');
fprintf(fid, 'Curve Loop(5) = {-15, 14, 16, -13};     // blocco d''angolo stelo/calotta\n');
fprintf(fid, 'Curve Loop(6) = {17, 19, -18, -16};     // striscia calotta\n');
fprintf(fid, 'Curve Loop(7) = {20, 22, -21, -19};     // striscia cilindro\n');
fprintf(fid, 'Curve Loop(8) = {1, 3, 6, 9, 12, 18, 21, 23, 24, 25};  // zona a triangoli\n');
for iSurf = 1:8
    fprintf(fid, 'Plane Surface(%d) = {%d};\n', iSurf, iSurf);
end

fprintf(fid, '\n//---------------------\n// Transfinite (strato limite strutturato)\n//---------------------\n');
fprintf(fid, '// Sintax: Transfinite Curve{IDs} = Nodes Using Progression r;  (Nodes = intervalli + 1)\n');
% Direzione normale: tutte le curve sono orientate dalla parete verso fuori
fprintf(fid, 'Transfinite Curve{2, 4, 7} = %d Using Progression %.10g;\n', NBL_tip + 1, GR_tip);
fprintf(fid, 'Transfinite Curve{10, 13, 14, 15, 16, 19, 22} = %d Using Progression %.10g;\n', NBL + 1, GR);
% Direzione tangenziale: parete e offset con lo stesso numero di nodi
fprintf(fid, 'Transfinite Curve{3} = %d;\n', NFan + 1);
fprintf(fid, 'Transfinite Curve{5, 6} = %d;\n', NCone + 1);
fprintf(fid, 'Transfinite Curve{8, 9} = %d Using Progression %.10g;\n', NTrans + 1, rTrans);
fprintf(fid, 'Transfinite Curve{11, 12} = %d;\n', NStem + 1);
fprintf(fid, 'Transfinite Curve{17, 18} = %d;\n', NBody + 1);
fprintf(fid, 'Transfinite Curve{20, 21} = %d;\n', NCyl + 1);

fprintf(fid, 'Transfinite Surface{1} = {2, 3, 4};\n');
fprintf(fid, 'Transfinite Surface{2} = {2, 5, 6, 4};\n');
fprintf(fid, 'Transfinite Surface{3} = {5, 7, 8, 6};\n');
fprintf(fid, 'Transfinite Surface{4} = {7, 9, 15, 8};\n');
fprintf(fid, 'Transfinite Surface{5} = {9, 10, 11, 15};\n');
fprintf(fid, 'Transfinite Surface{6} = {11, 13, 16, 15};\n');
fprintf(fid, 'Transfinite Surface{7} = {13, 14, 17, 16};\n');
fprintf(fid, 'Recombine Surface{1:7};\n');

fprintf(fid, '\n//---------------------\n// Physical groups (marker SU2)\n//---------------------\n');
if SplitWall
    fprintf(fid, 'Physical Curve("spike") = {5, 8, 11, 15};   // cono, raccordo, stelo\n');
    fprintf(fid, 'Physical Curve("body") = {14, 17};          // calotta\n');
    fprintf(fid, 'Physical Curve("cylinder") = {20};\n');
else
    fprintf(fid, 'Physical Curve("wall") = {5, 8, 11, 15, 14, 17, 20};\n');
end
fprintf(fid, 'Physical Curve("axis") = {1, 2};\n');
fprintf(fid, 'Physical Curve("inlet") = {25};\n');
fprintf(fid, 'Physical Curve("farfield") = {24};\n');
fprintf(fid, 'Physical Curve("outlet") = {22, 23};\n');
fprintf(fid, 'Physical Surface("fluid") = {1:8};\n');

fprintf(fid, '\n//---------------------\n// Zona a triangoli: Distance + Threshold (Lab 06)\n//---------------------\n');
fprintf(fid, 'Field[1] = Distance;\n');
fprintf(fid, 'Field[1].CurvesList = {3, 6, 9, 12, 18, 21};  // bordo esterno delle strisce\n');
fprintf(fid, 'Field[1].Sampling = 300;\n');
% Legge lineare unica: s0 fino a dNear0, poi pendenza kGrow fino a H
fprintf(fid, 'Field[2] = Threshold;\n');
fprintf(fid, 'Field[2].InField = 1;\n');
fprintf(fid, 'Field[2].SizeMin = %.10g;\n', s0);
fprintf(fid, 'Field[2].SizeMax = %.10g;\n', H);
fprintf(fid, 'Field[2].DistMin = %.10g;\n', dNear0);
fprintf(fid, 'Field[2].DistMax = %.10g;\n', dH);
% Campi locali di raccordo su tutti i bordi esterni (vedi sEdge)
idMin = 2;
for k = 1:numel(cEdge)
    if cEdge(k) ~= 9 && sEdge(k) < s0   % il raccordo (curva 9) ha un campo suo
        iD = 100 + 2*k; iT = iD + 1; % evita collisione con Field[20,21,30]
        fprintf(fid, 'Field[%d] = Distance;\n', iD);
        fprintf(fid, 'Field[%d].CurvesList = {%d};\n', iD, cEdge(k));
        fprintf(fid, 'Field[%d].Sampling = 300;\n', iD);
        fprintf(fid, 'Field[%d] = Threshold;\n', iT);
        fprintf(fid, 'Field[%d].InField = %d;\n', iT, iD);
        fprintf(fid, 'Field[%d].SizeMin = %.10g;   // = spaziatura dei nodi sul bordo\n', iT, sEdge(k));
        fprintf(fid, 'Field[%d].SizeMax = %.10g;\n', iT, H);
        fprintf(fid, 'Field[%d].DistMin = 0;\n', iT);
        fprintf(fid, 'Field[%d].DistMax = %.10g;   // pendenza kGrow/f\n', iT, (H - sEdge(k))/(kGrow/f));
        idMin(end+1) = iT; %#ok<SAGROW>
    end
end
% Raccordo: con progressione geometrica la spaziatura cresce linearmente lungo
% il bordo, da dsTrans(1) a dsTrans(end). u = ascissa 0..1 lungo il raccordo
% (limitata con Fabs), poi stessa pendenza kGrow/f degli altri bordi.
xa = P(6,1); xb = P(8,1);
u = sprintf('((x-(%.10g))/%.10g)', xa, xb - xa);
fprintf(fid, 'Field[40] = Distance;\n');
fprintf(fid, 'Field[40].CurvesList = {9};\n');
fprintf(fid, 'Field[40].Sampling = 300;\n');
fprintf(fid, 'Field[41] = MathEval;   // segue la spaziatura locale dei nodi sul raccordo\n');
fprintf(fid, 'Field[41].F = "%.10g + %.10g*0.5*(Fabs(%s) - Fabs(%s-1) + 1) + %.10g*F40";\n', ...
        dsTrans(1), dsTrans(end) - dsTrans(1), u, u, kGrow/f);
idMin(end+1) = 41;
% Raffinamento della punta: fascia a sTip attorno a apice e cono
if TipRefine
    fprintf(fid, '// Punta raffinata: sTip = %.4g mm fino a %.4g mm dal bordo della striscia, poi pendenza %.4g\n', sTip*1e3, dTip*1e3, kTip);
    fprintf(fid, 'Field[20] = Distance;\n');
    fprintf(fid, 'Field[20].CurvesList = {3, 6};   // bordo esterno ventaglio + striscia cono\n');
    fprintf(fid, 'Field[20].Sampling = 500;\n');
    fprintf(fid, 'Field[21] = Threshold;\n');
    fprintf(fid, 'Field[21].InField = 20;\n');
    fprintf(fid, 'Field[21].SizeMin = %.10g;\n', sTip);
    fprintf(fid, 'Field[21].SizeMax = %.10g;\n', s0);
    fprintf(fid, 'Field[21].DistMin = %.10g;\n', dTip);
    fprintf(fid, 'Field[21].DistMax = %.10g;\n', dTip + (s0 - sTip)/kTip);
    fprintf(fid, 'Field[21].StopAtDistMax = 1;   // oltre DistMax il campo non agisce (resta la legge globale)\n');
    idMin(end+1) = 21;
end
fprintf(fid, 'Field[30] = Min;\n');
fprintf(fid, 'Field[30].FieldsList = {%s};\n', strjoin(arrayfun(@num2str, idMin, 'UniformOutput', false), ', '));
fprintf(fid, 'Background Field = 30;\n');
fprintf(fid, 'Mesh.MeshSizeExtendFromBoundary = 0;\n');
fprintf(fid, 'Mesh.Algorithm = 6;\n');
fprintf(fid, 'Mesh.MeshSizeFromCurvature = 0;\n');
% Colori della mesh in Gmsh
fprintf(fid, '\n');
fprintf(fid, '//---------------------\n');
fprintf(fid, '// Colori in Gmsh: quad blu, triangoli grigio scuro\n');
fprintf(fid, '//---------------------\n');
fprintf(fid, 'Mesh.ColorCarousel = 0;   // 0 = colore per tipo di elemento\n');
fprintf(fid, 'Mesh.Color.Quadrangles = {0, 70, 200};\n');
fprintf(fid, 'Mesh.Color.Triangles = {70, 70, 70};\n');
fprintf(fid, 'Mesh.Color.Lines = {200, 0, 0};\n');

fclose(fid);
fprintf('Scritto %s\n', geoName);

%% ---------------- FUNZIONI LOCALI ----------------
function [N, ar, sOuter] = arcAR(R, theta, dn, ARmax)
    % Numero di settori che minimizza il rapporto tra i 4 lati ideali.
    % Ultimo quad: due lati radiali dn e due corde di raggi R e R-dn.
    assert(R > dn && theta > 0, 'Arco non valido');
    n0 = max(1, round(theta*(R-dn/2)/dn));
    cand = max(1,n0-3):(n0+3);
    q = zeros(size(cand));
    for i = 1:numel(cand)
        sides = [dn, 2*R*sin(theta/(2*cand(i))), ...
                 2*(R-dn)*sin(theta/(2*cand(i)))];
        q(i) = max(sides)/min(sides);
    end
    [ar,iBest] = min(q);
    N = cand(iBest);
    sOuter = R*theta/N; % distanza lungo la curva per il campo Gmsh
    assert(ar <= ARmax+1e-10, 'Nessuna divisione dell''arco soddisfa ARmax');
end

function ar = stripAR(A, B, C, D, N, r)
    % AR massimo dell'ultimo strato di una striscia dritta con N divisioni
    % in progressione r. A,B = bordo interno dello strato; C,D = bordo esterno.
    t = [0, cumsum(r.^(0:N-1))]; t = t(:)/t(end);
    p = [A(1)+t*(B(1)-A(1)), A(2)+t*(B(2)-A(2))];
    q = [C(1)+t*(D(1)-C(1)), C(2)+t*(D(2)-C(2))];
    a  = sqrt(sum(diff(p).^2, 2));
    b  = sqrt(sum(diff(q).^2, 2));
    dn = sqrt(sum((p-q).^2, 2));
    sides = [a, b, dn(1:end-1), dn(2:end)];
    ar = max(max(sides,[],2)./min(sides,[],2));
end

function [N, r, ar, ds] = transAR(A, B, C, D, ARmax)
    % Raccordo tra due strisce con ultimo strato diverso (h1 -> h2):
    % sceglie N che minimizza l'AR, con celle tangenziali da h1 a h2.
    h1 = norm(C-A); h2 = norm(D-B);
    n0 = max(2, round(2*norm(D-C)/(h1+h2)));
    ar = inf; N = n0; r = 1;
    for n = max(2,floor(0.7*n0)):ceil(1.4*n0)
        rr = (h2/h1)^(1/(n-1));
        q  = stripAR(A, B, C, D, n, rr);
        if q < ar, ar = q; N = n; r = rr; end
    end
    ds = r.^(0:N-1); ds = norm(D-C)*ds/sum(ds);
    assert(ar <= ARmax+1e-10, 'Raccordo: AR %.3f > ARmax, allungare Ltrans_mm', ar);
end
