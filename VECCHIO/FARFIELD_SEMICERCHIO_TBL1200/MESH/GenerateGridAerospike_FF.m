clear all, close all, clc

% =========================================================================
% GenerateGridAerospike_v1tip.m
% Copia di GenerateGridAerospike.m (v1, T_BL 0.885) con: punta raffinata
% (TipRefine), raccordo quad/triangoli sull'aerodome (come v2), spessore
% della striscia T_BL e dimensione delle celle sulla punta come parametri.
% Le mesh v1/v2/v3tip esistenti NON vengono toccate (nome file diverso).
% Generatore del file aerospike_mesh.geo per lo spiked blunt body B1
% (punta emisferica), sul modello di GenerateGrid.m del corso.
% Lo script scrive SOLO il .geo. La mesh si genera poi in Gmsh:
%     gmsh -2 aerospike_mesh.geo -format su2 -o aerospike_mesh.su2
%
% Strato limite: metodo 1 del Lab 05 (domini strutturati con proprieta'
% transfinite), NON il BoundaryLayer field. Ogni tratto di parete ha la sua
% striscia di quad di spessore T_BL, con lo stesso numero di strati NBL e la
% stessa progressione. Negli spigoli concavi c'e' un blocco d'angolo di
% quad, sullo spigolo convesso dell'aerodome un ventaglio (fan).
% Fuori dalle strisce: triangoli con Distance + Threshold (Lab 06).
%
% Dominio: meridiano 2D assialsimmetrico, asse x = asse di simmetria,
% flusso in +x, origine nel naso del corpo.
%
%   P11 ------------------------ farfield ------------------------ P10
%    |                                                              |
%  inlet                       (zona a triangoli)                 outlet
%    |            Q4c                                               |
%    |       ___--- |fan Q4b                        Q8 __________ Q9
%    |     /  cap   | |back                     body /  cylinder   |
%    |    /  ______P4 |      stem             ____/P8 ____________P9
%    P1--A2--P2       B-Cc_____________________I  /
%               (asse)  P5-E___________________G-P6-J
%
% Geometria B1 (Barada & Celik, JAFM 2026, Tab. 1):
%   L/Rb = 2, Rs/Rb = 0.1, Rt/Rb = 0.25
% =========================================================================

%% ---------------- PARAMETRI ----------------
% Geometria
D  = 0.040;           % [m] diametro del corpo (40 mm -> Re_D = 4e5)
Rb = D/2;             % raggio del corpo
Ls = 2.0*Rb;          % lunghezza dello spike, dal naso del corpo alla punta
Rs = 0.10*Rb;         % raggio dello stelo
Rt = 0.25*Rb;         % raggio della punta emisferica (aerodome)

% Dominio (da verificare con lo studio sul farfield del Lab 06)
% Studio del farfield (Lab 06, sez. 02-03) con dominio SEMICIRCOLARE di
% raggio Rff centrato nel naso del corpo (0,0), poi tratto orizzontale fino
% all'outlet. Tutto il resto della mesh e' IDENTICO a TBL1200 L1 della GCI.
%   Serie 1: Rff varia, H (celle al farfield) FISSO = H della mesh della GCI
%   Serie 2: Rff e H crescono insieme (stessa pendenza kGrow della legge:
%            la dimensione alla posizione del vecchio farfield non cambia)
Serie = 1;            % <-- 1 oppure 2
RffRb = 4;            % <-- raggio del semicerchio in raggi del corpo
Rff   = RffRb*Rb;
xOut =  Rb + 2.0*Rb;  % outlet: 2 Rb di cilindro dopo la spalla
H_GCI = 2.95e-3;      % [m] H della mesh della GCI (Y4 rettangolare, livello 1)

% Livello di raffinamento (Lab 06): r = sqrt(2) tra livelli successivi
RefinementLevel = 1;  % 1 = coarse, 2 = medium, 3 = fine, ...
f = sqrt(2)^(RefinementLevel - 1);
% Raffinamento locale sulla punta dello spike (urto di prua davanti all'aerodome)
TipRefine = true;     % punta raffinata (fascia di triangoli fini attorno all'aerodome)
T_BL_mm   = 1.2;     % [mm] spessore della striscia di quad (v1 = 0.885)
sTip_mm   = 0.1;      % [mm] celle attorno alla punta al livello 1 (scalate con 1/f)
GR_L1     = 1.08;     % growth ratio del BL al livello 1 (ricalcolato sui livelli per chiudere su T_BL)
geoName = sprintf("aerospike_mesh_FF_S%d_R%g_L%d_TBL%03d_s%03d_GR%03d.geo", Serie, RffRb, RefinementLevel, round(T_BL_mm*1000), round(sTip_mm*1000), round(GR_L1*100));

% Spaziature di riferimento (scalate con f)
h = Rb/50/f;          % spaziatura tangenziale a parete (0.4 mm al livello 1)
% Fattori locali della spaziatura tangenziale (come dsMin/dsMax)
dsCap  = 0.25;        % aerodome (ristagno e separazione)
dsBack = 0.25;        % retro dell'aerodome
dsStem = 1.00;        % stelo (dentro la bolla di ricircolo)
dsBody = 0.50;        % calotta (riattacco, picco di pressione)
dsCyl  = 1.00;        % cilindro

% Crescita delle celle lontano dal corpo (Lab 06, Distance + Threshold):
% s(d) = s0                    per d <= dNear0
% s(d) = s0 + kGrow*(d - dNear0) per d > dNear0, fino al farfield
% Nel lab: h = 0.01c sul profilo, H = 5c a d = 100c -> pendenza ~0.05.
% H non si sceglie a mano: e' la dimensione che questa legge raggiunge
% sul bordo del dominio. Se si allarga il dominio, la legge resta la stessa.
dNear0 = 0.25*Rb;     % fascia vicino a parete a dimensione costante s0 (5 mm)
kGrow  = 0.05;        % pendenza della crescita [mm di cella per mm di distanza], come nel lab
dFar   = Rff - Rb;    % distanza dal corpo del farfield (come yTop - Rb del dominio rettangolare)
s0     = dsBody*h;    % dimensione dei triangoli a ridosso delle strisce (0.2 mm al livello 1)
if Serie == 1
    H = H_GCI/f;                          % serie 1: H fisso
else
    H = s0 + kGrow/f*(dFar - dNear0);     % serie 2: H cresce con Rff (stessa legge della GCI)
end
dH = dNear0 + (H - s0)/(kGrow/f);         % distanza a cui la legge raggiunge H (pendenza kGrow/f)
fprintf("Serie %d, Rff = %g Rb: H = %.3g mm (raggiunto a %.1f mm dalle strisce)\n", Serie, RffRb, H*1e3, dH*1e3);

% Strato limite (PROVVISORIO, da step_B_BL_estimate.m)
T_BL  = T_BL_mm*1e-3; % [m] spessore della zona strutturata (FISSO su tutti i livelli)
y1_L1 = 1.0e-5;       % [m] prima cella al livello 1 (y+ ~ 5)
NFan  = ceil(10*f);   % divisioni del ventaglio sullo spigolo convesso (scalate col livello)

% Raffinamento della punta (solo se TipRefine = true). Urto di prua della
% punta emisferica (Rt = 5 mm, M = 7): distacco sull'asse ~0.8-0.95 mm
% (Billig 0.77 mm), a 90 gradi (sopra P4) circa 3.4 mm dalla parete.
% Obiettivo: ~15-20 celle nel distacco -> sTip = 0.05 mm al livello 1.
% Legge (campo Distance dal bordo esterno della striscia aerodome + fan):
%   s(d) = sTip                         per d <= dTip
%   s(d) = sTip + kTip*(d - dTip)       fino a raggiungere s0, poi legge globale
sTip = sTip_mm*1e-3/f; % [m] dimensione delle celle attorno alla punta
dTip = 3.5e-3;        % [m] spessore della fascia fine (fisso sui livelli): copre l'urto di prua fino alla spalla della punta (~3.4 mm dalla parete)
kTip = 0.10/f;        % pendenza di raccordo sTip -> s0 (rapporto ~1.1 tra celle vicine)

%% ---------------- STRATO LIMITE: NUMERO DI STRATI ----------------
% Livello 1: N dalla progressione geometrica (appunti Lab 05, par. 6.2)
NBL_L1 = ceil(log(1 + T_BL*(GR_L1 - 1)/y1_L1)/log(GR_L1));
% Livello generico (appunti Lab 06): T_BL fisso, y1 scalato di f,
% numero di strati scalato di f, GR ricalcolato per chiudere su T_BL.
y1  = y1_L1/f;
NBL = ceil(NBL_L1*f);
GR  = fzero(@(r) y1*(r^NBL - 1)/(r - 1) - T_BL, [1 + 1e-9, 2]);
hLast = y1*GR^(NBL - 1);

fprintf("Livello %d: y1 = %.3g m, NBL = %d, GR = %.4f, ultimo strato = %.3g m\n", ...
        RefinementLevel, y1, NBL, GR, hLast);

%% ---------------- PUNTI ----------------
xC3 = -Ls + Rt;                         % centro aerodome (sull'asse)
xJ  = Rb - sqrt(Rb^2 - Rs^2);           % giunzione stelo/calotta

% Spigolo concavo stelo/calotta: I = intersezione delle due linee offset
% (stelo: y = Rs + T_BL; calotta: cerchio di raggio Rb + T_BL)
yI = Rs + T_BL;
xI = Rb - sqrt((Rb + T_BL)^2 - yI^2);
% J = proiezione di I sulla calotta (lungo il raggio)
dI  = [xI - Rb, yI]/norm([xI - Rb, yI]);
xJb = Rb + Rb*dI(1);
yJb = Rb*dI(2);

% Controlli geometrici
if Rt <= Rs + T_BL, error("T_BL troppo grande per il retro dell'aerodome"); end
if xC3 + T_BL >= xI, error("stelo troppo corto per le strisce"); end
if Rff <= Ls + Rt, error("farfield troppo vicino alla punta"); end

% [x, y] di ogni punto: l'indice di riga e' l'ID del punto in Gmsh
P = [ -Rff,       0;          %  1 P1  asse, inizio arco (inlet)
     -Ls,         0;          %  2 P2  punta dello spike
      xC3,        0;          %  3 C3  centro aerodome
      xC3,        Rt;         %  4 P4  spigolo convesso aerodome
      xC3,        Rs + T_BL;  %  5 B   retro, inizio blocco d'angolo 1
      xC3,        Rs;         %  6 P5  spigolo concavo retro/stelo
      xC3 + T_BL, Rs;         %  7 E   stelo, fine blocco d'angolo 1
      xI,         Rs;         %  8 G   stelo, inizio blocco d'angolo 2
      xJ,         Rs;         %  9 P6  spigolo concavo stelo/calotta
      xJb,        yJb;        % 10 J   calotta, fine blocco d'angolo 2
      Rb,         0;          % 11 C7  centro calotta
      Rb,         Rb;         % 12 P8  spalla
      xOut,       Rb;         % 13 P9  fine cilindro
     -Ls - T_BL,  0;          % 14 A2  offset della punta sull'asse
      xC3,        Rt + T_BL;  % 15 Q4c offset aerodome sopra P4
      xC3 + T_BL, Rt;         % 16 Q4b offset retro accanto a P4
      xC3 + T_BL, Rs + T_BL;  % 17 Cc  angolo interno blocco 1
      xI,         yI;         % 18 I   angolo interno blocco 2
      Rb,         Rb + T_BL;  % 19 Q8  offset spalla
      xOut,       Rb + T_BL;  % 20 Q9  offset fine cilindro
      xOut,       Rff;        % 21 P10
      0,          Rff;        % 22 P11 fine arco
      0.5*(xC3 + T_BL + xI), Rs;          % 23 M   meta' stelo (parete)
      0.5*(xC3 + T_BL + xI), Rs + T_BL;   % 24 Mo  meta' stelo (offset)
      0,          0];         % 25 O   centro del semicerchio

% Dimensione di riferimento ai punti (usata solo dalla zona a triangoli)
lc = h*ones(size(P,1),1);
lc([1 21 22 25]) = H;

%% ---------------- NUMERO DI DIVISIONI TANGENZIALI ----------------
lenCap  = pi/2*Rt;                             % arco aerodome
lenBack = Rt - (Rs + T_BL);                    % retro fuori dal blocco 1
lenStem = xI - (xC3 + T_BL);                   % stelo tra i due blocchi
lenBody = Rb*(atan2(yJb, xJb - Rb) - pi/2);    % arco calotta J -> spalla
lenCyl  = xOut - Rb;                           % cilindro

% Dimensione tangenziale delle celle dei blocchi d'angolo vicino alle
% strisce: e' l'ultima cella della progressione normale (circa hLast).
% Le strisce adiacenti partono da questa dimensione e crescono con una
% progressione fino a ds*h, cosi' non ci sono salti di dimensione.
lastCell = @(L) L*(GR - 1)/(GR^NBL - 1)*GR^(NBL - 1);
sE = lastCell(T_BL);                          % blocco 1 lato stelo (P5-E), usata anche verso G
sJ = lastCell(Rb*abs(atan2(yJb, xJb - Rb) - atan2(Rs, xJ - Rb)));  % blocco 2 lato calotta (P6-J)

NCap  = ceil(lenCap /(dsCap *h));             % aerodome uniforme
if TipRefine
    % aerodome e ventaglio: nodi del bordo esterno distanziati circa sTip
    NCap = max(NCap, ceil((Rt + T_BL)*pi/2/sTip));
    % ventaglio: arco a 2*sTip, non sTip. Con sTip le celle all'apice P4
    % diventerebbero lame da 90/NFan = 2.8 gradi al livello 1.
    NFan = max(NFan, ceil(T_BL*pi/2/(2*sTip)));
end
NBack = ceil(lenBack/(dsBack*h));             % retro uniforme
[NStem, rStem] = grade(lenStem/2, sE, dsStem*h);  % ogni meta' stelo: dal blocco verso il centro
[NBody, rBody] = grade(lenBody, sJ, dsBody*h);    % calotta: dal blocco 2 verso la spalla
[NCyl,  rCyl ] = grade(lenCyl, dsBody*h, dsCyl*h); % cilindro: dalla spalla verso l'outlet

% Raccordo quad -> triangoli. Il campo Distance + Threshold impone s0 subito
% fuori dalle strisce, ma sull'aerodome i nodi del bordo esterno sono piu'
% fitti di s0 (arco offset 0.119 mm, ventaglio 0.157 mm, retro 0.100 mm al
% livello 1, contro s0 = 0.2 mm). Gmsh deve passare di colpo da una
% dimensione all'altra e crea triangoli irregolari (allargati/ristretti).
% Correzione: per questi bordi un campo locale che parte dalla spaziatura
% dei nodi e cresce con la stessa pendenza kGrow/f della legge globale.
% Il campo finale e' il minimo tra la legge globale e i campi locali.
sEdge = [ (Rt + T_BL)*pi/2/NCap;   % curva 4: offset aerodome
          T_BL*pi/2/NFan;          % curva 6: arco del ventaglio
          lenBack/NBack ];         % curva 9: offset retro
cEdge = [4; 6; 9];
if TipRefine, fprintf("Punta: NCap = %d, NFan = %d, sTip = %.3g mm\n", NCap, NFan, sTip*1e3); end
fprintf("Bordi aerodome: spaziatura nodi %s mm (s0 = %.3g mm)\n", mat2str(round(sEdge'*1e6)/1e3), s0*1e3);

%% ---------------- SCRITTURA DEL FILE .geo ----------------
fid = fopen(geoName, 'w');

fprintf(fid, "// Spiked blunt body B1 - generato da aerospike_mesh.m\n");
fprintf(fid, "// Refinement level %d: y1 = %.4g m, NBL = %d, GR = %.6f, T_BL = %.4g m\n\n", ...
        RefinementLevel, y1, NBL, GR, T_BL);

fprintf(fid, "//---------------------\n// Points\n//---------------------\n");
for iPoint = 1:size(P,1)
    fprintf(fid, "Point(%d) = {%.10g, %.10g, 0.0, %.10g};\n", iPoint, P(iPoint,1), P(iPoint,2), lc(iPoint));
end

fprintf(fid, "\n//---------------------\n// Curves\n//---------------------\n");
fprintf(fid, "// Sintax: Line(ID) = {Start, End};  Circle(ID) = {Start, Center, End};\n");
% Asse
fprintf(fid, "Line(1)    = {1, 14};       // asse a monte\n");
fprintf(fid, "Line(2)    = {2, 14};       // asse, lato normale della striscia aerodome (parete -> fuori)\n");
% Striscia aerodome
fprintf(fid, "Circle(3)  = {2, 3, 4};     // parete aerodome\n");
fprintf(fid, "Circle(4)  = {14, 3, 15};   // offset aerodome\n");
fprintf(fid, "Line(5)    = {4, 15};       // normale in P4 (verso +y)\n");
% Fan sullo spigolo convesso
fprintf(fid, "Circle(6)  = {15, 4, 16};   // arco del ventaglio\n");
fprintf(fid, "Line(7)    = {4, 16};       // normale in P4 (verso +x)\n");
% Striscia retro aerodome
fprintf(fid, "Line(8)    = {4, 5};        // parete retro\n");
fprintf(fid, "Line(9)    = {16, 17};      // offset retro\n");
fprintf(fid, "Line(10)   = {5, 17};       // normale in B\n");
% Blocco d'angolo 1 (retro/stelo)
fprintf(fid, "Line(11)   = {6, 5};        // parete retro dentro il blocco (fine in P5)\n");
fprintf(fid, "Line(12)   = {6, 7};        // parete stelo dentro il blocco (fine in P5)\n");
fprintf(fid, "Line(13)   = {7, 17};       // normale in E\n");
% Striscia stelo
fprintf(fid, "Line(14)   = {7, 23};       // parete stelo, prima meta'\n");
fprintf(fid, "Line(15)   = {17, 24};      // offset stelo, prima meta'\n");
fprintf(fid, "Line(29)   = {23, 8};       // parete stelo, seconda meta'\n");
fprintf(fid, "Line(30)   = {24, 18};      // offset stelo, seconda meta'\n");
fprintf(fid, "Line(31)   = {23, 24};      // normale a meta' stelo\n");
fprintf(fid, "Line(16)   = {8, 18};       // normale in G\n");
% Blocco d'angolo 2 (stelo/calotta)
fprintf(fid, "Circle(17) = {9, 11, 10};   // parete calotta dentro il blocco (fine in P6)\n");
fprintf(fid, "Line(18)   = {9, 8};        // parete stelo dentro il blocco (fine in P6)\n");
fprintf(fid, "Line(19)   = {10, 18};      // normale in J\n");
% Striscia calotta
fprintf(fid, "Circle(20) = {10, 11, 12};  // parete calotta\n");
fprintf(fid, "Circle(21) = {18, 11, 19};  // offset calotta\n");
fprintf(fid, "Line(22)   = {12, 19};      // normale in P8\n");
% Striscia cilindro
fprintf(fid, "Line(23)   = {12, 13};      // parete cilindro\n");
fprintf(fid, "Line(24)   = {19, 20};      // offset cilindro\n");
fprintf(fid, "Line(25)   = {13, 20};      // normale in P9 (outlet)\n");
% Contorno esterno
fprintf(fid, "Line(26)   = {20, 21};      // outlet\n");
fprintf(fid, "Line(27)   = {21, 22};      // farfield (tratto orizzontale)\n");
fprintf(fid, "Circle(28) = {22, 25, 1};   // inlet: arco di raggio Rff centrato in O\n");

fprintf(fid, "\n//---------------------\n// Surfaces\n//---------------------\n");
fprintf(fid, "Curve Loop(1) = {3, 5, -4, -2};         // striscia aerodome\n");
fprintf(fid, "Curve Loop(2) = {5, 6, -7};             // fan\n");
fprintf(fid, "Curve Loop(3) = {8, 10, -9, -7};        // striscia retro\n");
fprintf(fid, "Curve Loop(4) = {12, 13, -10, -11};     // blocco d'angolo 1\n");
fprintf(fid, "Curve Loop(5) = {14, 31, -15, -13};     // striscia stelo, prima meta'\n");
fprintf(fid, "Curve Loop(6) = {-18, 17, 19, -16};     // blocco d'angolo 2\n");
fprintf(fid, "Curve Loop(7) = {20, 22, -21, -19};     // striscia calotta\n");
fprintf(fid, "Curve Loop(8) = {23, 25, -24, -22};     // striscia cilindro\n");
fprintf(fid, "Curve Loop(9) = {1, 4, 6, 9, 15, 30, 21, 24, 26, 27, 28};  // zona a triangoli\n");
fprintf(fid, "Curve Loop(10) = {29, 16, -30, -31};    // striscia stelo, seconda meta'\n");
for iSurf = 1:10
    fprintf(fid, "Plane Surface(%d) = {%d};\n", iSurf, iSurf);
end

fprintf(fid, "\n//---------------------\n// Transfinite (strato limite strutturato)\n//---------------------\n");
fprintf(fid, "// Sintax: Transfinite Curve{IDs} = Nodes Using Progression r;  (Nodes = intervalli + 1)\n");
% Direzione normale: tutte le curve sono orientate dalla parete verso fuori
fprintf(fid, "Transfinite Curve{2, 5, 7, 10, 11, 12, 13, 16, 17, 18, 19, 22, 25, 31} = %d Using Progression %.10g;\n", NBL + 1, GR);
% Direzione tangenziale: parete e offset con lo stesso numero di nodi
fprintf(fid, "Transfinite Curve{3, 4} = %d;\n", NCap + 1);
fprintf(fid, "Transfinite Curve{6} = %d;\n", NFan + 1);
fprintf(fid, "Transfinite Curve{8, 9} = %d;\n", NBack + 1);
fprintf(fid, "Transfinite Curve{14, 15} = %d Using Progression %.10g;\n", NStem + 1, rStem);
fprintf(fid, "Transfinite Curve{29, 30} = %d Using Progression %.10g;\n", NStem + 1, 1/rStem);
fprintf(fid, "Transfinite Curve{20, 21} = %d Using Progression %.10g;\n", NBody + 1, rBody);
fprintf(fid, "Transfinite Curve{23, 24} = %d Using Progression %.10g;\n", NCyl + 1, rCyl);

fprintf(fid, "Transfinite Surface{1} = {2, 4, 15, 14};\n");
fprintf(fid, "Transfinite Surface{2} = {4, 15, 16};\n");
fprintf(fid, "Transfinite Surface{3} = {4, 5, 17, 16};\n");
fprintf(fid, "Transfinite Surface{4} = {6, 7, 17, 5};\n");
fprintf(fid, "Transfinite Surface{5} = {7, 23, 24, 17};\n");
fprintf(fid, "Transfinite Surface{10} = {23, 8, 18, 24};\n");
fprintf(fid, "Transfinite Surface{6} = {8, 9, 10, 18};\n");
fprintf(fid, "Transfinite Surface{7} = {10, 12, 19, 18};\n");
fprintf(fid, "Transfinite Surface{8} = {12, 13, 20, 19};\n");
fprintf(fid, "Recombine Surface{1:8, 10};\n");

fprintf(fid, "\n//---------------------\n// Physical groups (marker SU2)\n//---------------------\n");
fprintf(fid, 'Physical Curve("wall") = {3, 8, 11, 12, 14, 29, 18, 17, 20, 23};\n');
fprintf(fid, 'Physical Curve("axis") = {1, 2};\n');
fprintf(fid, 'Physical Curve("inlet") = {28};\n');
fprintf(fid, 'Physical Curve("farfield") = {27};\n');
fprintf(fid, 'Physical Curve("outlet") = {25, 26};\n');
fprintf(fid, 'Physical Surface("fluid") = {1:10};\n');

fprintf(fid, "\n//---------------------\n// Zona a triangoli: Distance + Threshold (Lab 06)\n//---------------------\n");
fprintf(fid, "Field[1] = Distance;\n");
fprintf(fid, "Field[1].CurvesList = {4, 6, 9, 15, 30, 21, 24};  // bordo esterno delle strisce\n");
fprintf(fid, "Field[1].Sampling = 300;\n");
% Legge lineare unica: s0 fino a dNear0, poi pendenza kGrow fino a dFar
fprintf(fid, "Field[2] = Threshold;\n");
fprintf(fid, "Field[2].InField = 1;\n");
fprintf(fid, "Field[2].SizeMin = %.10g;\n", s0);
fprintf(fid, "Field[2].SizeMax = %.10g;\n", H);
fprintf(fid, "Field[2].DistMin = %.10g;\n", dNear0);
fprintf(fid, "Field[2].DistMax = %.10g;\n", dH);
% Campi locali di raccordo sui bordi dell'aerodome (vedi sEdge)
idMin = 2;
for k = 1:numel(cEdge)
    if sEdge(k) < s0
        iD = 10 + 2*k; iT = iD + 1;
        fprintf(fid, "Field[%d] = Distance;\n", iD);
        fprintf(fid, "Field[%d].CurvesList = {%d};\n", iD, cEdge(k));
        fprintf(fid, "Field[%d].Sampling = 300;\n", iD);
        fprintf(fid, "Field[%d] = Threshold;\n", iT);
        fprintf(fid, "Field[%d].InField = %d;\n", iT, iD);
        fprintf(fid, "Field[%d].SizeMin = %.10g;   // = spaziatura dei nodi sul bordo\n", iT, sEdge(k));
        fprintf(fid, "Field[%d].SizeMax = %.10g;\n", iT, H);
        fprintf(fid, "Field[%d].DistMin = 0;\n", iT);
        fprintf(fid, "Field[%d].DistMax = %.10g;   // pendenza kGrow/f\n", iT, (H - sEdge(k))/(kGrow/f));
        idMin(end+1) = iT;
    end
end
% Raffinamento della punta: fascia a sTip attorno all'aerodome
if TipRefine
    fprintf(fid, "// Punta raffinata: sTip = %.4g mm fino a %.4g mm dal bordo della striscia, poi pendenza %.4g\n", sTip*1e3, dTip*1e3, kTip);
    fprintf(fid, "Field[20] = Distance;\n");
    fprintf(fid, "Field[20].CurvesList = {4, 6};   // bordo esterno striscia aerodome + ventaglio\n");
    fprintf(fid, "Field[20].Sampling = 500;\n");
    fprintf(fid, "Field[21] = Threshold;\n");
    fprintf(fid, "Field[21].InField = 20;\n");
    fprintf(fid, "Field[21].SizeMin = %.10g;\n", sTip);
    fprintf(fid, "Field[21].SizeMax = %.10g;\n", s0);
    fprintf(fid, "Field[21].DistMin = %.10g;\n", dTip);
    fprintf(fid, "Field[21].DistMax = %.10g;\n", dTip + (s0 - sTip)/kTip);
    fprintf(fid, "Field[21].StopAtDistMax = 1;   // oltre DistMax il campo non agisce (resta la legge globale)\n");
    idMin(end+1) = 21;
end
fprintf(fid, "Field[30] = Min;\n");
fprintf(fid, "Field[30].FieldsList = {%s};\n", strjoin(arrayfun(@num2str, idMin, "UniformOutput", false), ", "));
fprintf(fid, "Background Field = 30;\n");
fprintf(fid, "Mesh.MeshSizeExtendFromBoundary = 0;\n");
fprintf(fid, "Mesh.Algorithm = 6;\n");
fprintf(fid, "Mesh.MeshSizeFromCurvature = 0;\n");

fclose(fid);
fprintf("Scritto %s\n", geoName);

%% ---------------- FUNZIONI LOCALI ----------------
function [N, r] = grade(L, s0, s1)
    % Divisione di una linea di lunghezza L che parte con una cella s0 e
    % cresce in progressione geometrica fino a circa s1 (stessa logica di
    % Calculator_GR_Np.m del lab, risolta per N e r).
    if s1 <= 1.001*s0 || L <= s1
        N = ceil(L/s1); r = 1; return
    end
    r0 = (L - s0)/(L - s1);                 % da L = (s1*r - s0)/(r - 1)
    N  = max(1, round(log(s1/s0)/log(r0)) + 1);
    r  = fzero(@(x) s0*(x^N - 1)/(x - 1) - L, [1 + 1e-9, 2]);  % prima cella esatta = s0
end
