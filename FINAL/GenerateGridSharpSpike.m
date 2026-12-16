clear all; close all; clc

% =========================================================================
% GenerateGridSharpSpike_AerospikeMethod_trapezoid.m
% Sharp spike generated with the SAME methodology as GenerateGridAerospike_AR.m
% - same domain, body BL, first layer, external fields and geometry
% - common normal interval count; tip growth ratio recalculated for its thickness
% - ONE transfinite quadrilateral block at the cone-stem junction
%   with continuous grading from tip to body; no triangular transition
% =========================================================================

%% ---------------- PARAMETRI ----------------
D  = 0.040;           % [m]
Rb = D/2;
Ls = 2.0*Rb;          % spike length from tip to body nose
Rs = 0.10*Rb;         % stem radius

coneHalfAngle_deg = 7.5;          % total cone angle = 15 deg
alpha = coneHalfAngle_deg*pi/180; % half-angle [rad]
tipLength = Rs/tan(alpha);        % axial cone length

Serie = 1;
RffRb = 4;
Rff   = RffRb*Rb;
xOut  = Rb + 2.0*Rb;
H_GCI = 2.95e-3;

RefinementLevel = 3;
f = 2^((RefinementLevel - 1)/2); % avoid spurious ceil at L3
TipRefine = true;
T_BL_tip_mm = 0.5;
T_BL_mm     = 0.885;
sTip_mm   = 0.1;
GR_L1     = 1.08;
ARmax     = 1.20;
assert(ARmax > 1, 'ARmax deve essere > 1');
geoName = sprintf('sharpSpike_mesh_FF_S%d_R%g_L%d_TBLtip%03d_TBL%03d_s%03d_GR%03d_AR%03d_trapezoid.geo', ...
    Serie, RffRb, RefinementLevel, round(T_BL_tip_mm*1000), round(T_BL_mm*1000), ...
    round(sTip_mm*1000), round(GR_L1*100), round(ARmax*100));

h = Rb/50/f;
dsBody = 0.50;
dNear0 = 0.15*Rb;
kGrow  = 0.05;
dFar   = Rff - Rb;
s0     = dsBody*h;
if Serie == 1
    H = H_GCI/f;
else
    H = s0 + kGrow/f*(dFar - dNear0);
end
dH = dNear0 + (H - s0)/(kGrow/f);
fprintf('Serie %d, Rff = %g Rb: H = %.3g mm (raggiunto a %.1f mm dalle strisce)\n', Serie, RffRb, H*1e3, dH*1e3);

T_BL_tip = T_BL_tip_mm*1e-3;
T_BL     = T_BL_mm*1e-3;
assert(all(isfinite([T_BL_tip,T_BL])) && T_BL_tip > 0 && T_BL > 0, 'Spessori BL non validi');
y1_L1 = 1.0e-5;

sTip = sTip_mm*1e-3/f;
dTip = 3.5e-3;
kTip = 0.10/f;

%% ---------------- STRATO LIMITE: NUMERO DI STRATI ----------------
NBL_L1 = ceil(log(1 + T_BL*(GR_L1 - 1)/y1_L1)/log(GR_L1));
y1  = y1_L1/f;
NBL = ceil(NBL_L1*f);
GR  = fzero(@(r) y1*(r^NBL - 1)/(r - 1) - T_BL, [1 + 1e-9, 2]);
hLast = y1*GR^(NBL - 1);

% A single transfinite block requires equal numbers of normal intervals.
% Preserve the body count; recalculate only the cone growth ratio.
NBL_tip = NBL;
assert(T_BL_tip >= NBL_tip*y1, ...
    'T_BL_tip troppo piccolo per NBL comune e y1 con GR_tip >= 1');
if abs(T_BL_tip-NBL_tip*y1) <= 1e-12*T_BL_tip
    GR_tip = 1;
else
    GR_tip = fzero(@(r) y1*sum(r.^(0:NBL_tip-1)) - T_BL_tip, [1, 2]);
end
hLast_tip = y1*GR_tip^(NBL_tip - 1);

fprintf('Livello %d: y1 = %.3g m, NBL = %d, GR = %.4f, ultimo strato = %.3g m\n', ...
        RefinementLevel, y1, NBL, GR, hLast);
fprintf('Cono: T_BL = %.3g mm, NBL = %d, GR = %.4f, ultimo strato = %.3g m\n', ...
        T_BL_tip_mm, NBL_tip, GR_tip, hLast_tip);

%% ---------------- GEOMETRIA ----------------
xTip = -Ls;
xK   = xTip + tipLength;      % cone/stem junction
xJ   = Rb - sqrt(Rb^2-Rs^2);  % stem/body wall junction

yI = Rs + T_BL;
xI = Rb - sqrt((Rb + T_BL)^2 - yI^2);
dI = [xI - Rb, yI]/norm([xI - Rb, yI]);
xJb = Rb + Rb*dI(1);
yJb = Rb*dI(2);

% Cone offset preserving the same BL thickness normal to the wall.
A    = [xTip, 0];
B    = [xK, Rs];
A2   = A + [-T_BL_tip, 0];               % axis-side offset at the sharp tip
Aout = A + T_BL_tip*[-sin(alpha), cos(alpha)];
Bout = B + [-T_BL_tip*tan(alpha/2), T_BL_tip];

% Single trapezoidal transfinite block; thickness increases along the stem.
Ltrans = 2e-3;  % unchanged transition length [m]
C    = [xK + Ltrans, Rs];
Cout = C + [0, T_BL];

M    = [(C(1)+xI)/2, Rs];
Mout = M + [0, T_BL];

assert(xK > xTip && C(1) < xI, 'Stem troppo corto');
assert(Rff > Ls + T_BL_tip && xOut > Rb && Rff > Rb + T_BL, 'Dominio troppo piccolo');

% Point IDs:
% 1 P1, 2 A, 3 A2, 4 Aout, 5 B, 6 Bout, 7 C, 8 Cout,
% 9 M, 10 Mout, 11 G, 12 I, 13 P6, 14 J, 15 C7, 16 P8,
% 17 Q8, 18 P9, 19 Q9, 20 P10, 21 P11, 22 O.
P = [ -Rff,0; A; A2; Aout; B; Bout; C; Cout; M; Mout; ...
      xI,Rs; xI,yI; xJ,Rs; xJb,yJb; Rb,0; Rb,Rb; Rb,Rb+T_BL; ...
      xOut,Rb; xOut,Rb+T_BL; xOut,Rff; 0,Rff; 0,0];

lc = h*ones(size(P,1),1);
lc([1,20,21,22]) = H;

%% ---------------- DIVISIONI TANGENZIALI ----------------
ARdesign = 1 + 0.75*(ARmax-1);
AR = @(ds,dn) max(max(ds./dn,dn./ds));

% Cone strip (single structured strip, exactly as requested).
lenConeOuter = norm(Bout - Aout);
lenConeInner = norm(B - A);
NCone = max(1, round((lenConeOuter + lenConeInner)/(2*hLast_tip)));
sCone = lenConeOuter/NCone;
% Check ONLY the last layer, not the full BL thickness.
Ainner = A + (1-hLast_tip/T_BL_tip)*(Aout-A);
Binner = B + (1-hLast_tip/T_BL_tip)*(Bout-B);
qCone = stripAR(Ainner, Binner, Aout, Bout, NCone, 1);

% Apex fan, same role as the aerospike tip fan.
[NFan, arFan, sFan] = arcAR(T_BL_tip, pi/2 - alpha, hLast_tip, ARmax);

% Stem, calotta and cylinder: same formulas as MATLAB aerospike.
lenStem = xI - C(1);
sStart = min(max(hLast_tip,hLast/ARdesign),hLast*ARdesign);
[NStem,rStem,dsStem1] = gradeAR(lenStem/2,sStart,hLast);
NStem2 = max(1, round((lenStem/2)/hLast));
rStem2 = 1;
dsStem2 = (lenStem/2)/NStem2;

angBody = atan2(yJb, xJb - Rb) - pi/2;
[NBody, arBody, sBodyOuter] = arcAR(Rb+T_BL, angBody, hLast, ARmax);
lenCyl = xOut - Rb;
NCyl   = ceil(lenCyl/(ARmax*hLast));
sCylOuter = lenCyl/NCyl;

% Trapezoidal transition: matching normal node counts, different GR.
% The first and last normal spacings match the adjacent blocks.
% Choose one tangential progression, checked on each outermost quad.
Cinner = C + (1-hLast/T_BL)*(Cout-C);
[NTrans,rTrans,arTrans,sTransMin,sTransMax] = ...
    transitionAR(Binner,Cinner,Bout,Cout,ARmax);

arEdge = [qCone; arFan; arTrans; AR(dsStem1,hLast); AR(dsStem2,hLast); arBody; AR(sCylOuter,hLast)];
nEdge  = [NCone; NFan; NTrans; NStem; NStem2; NBody; NCyl];
labels = {'Cono','Fan apice','Raccordo','Stem 1','Stem 2','Calotta','Cilindro'};
for k = 1:numel(arEdge)
    fprintf('%-12s N=%4d  AR_last=%.5f\n', labels{k}, nEdge(k), arEdge(k));
    assert(arEdge(k) <= ARmax+1e-10, 'AR teorico fuori limite: %s', labels{k});
end
fprintf('Raccordo transfinite unico: %d x %d quad, GR tangenziale=%.6f\n',NTrans,NBL,rTrans);
fprintf('Raccordo: ds esterna da %.3f a %.3f um\n',1e6*sTransMin,1e6*sTransMax);

% Local fields as in the original aerospike: use the minimum spacing
% on the graded external edges for conservative quad/triangle coupling.
sEdge = [sFan; sCone; sTransMin; min(dsStem1); dsStem2; sBodyOuter; sCylOuter];
cEdge = [4; 6; 9; 12; 15; 21; 24];

%% ---------------- SCRITTURA GEO ----------------
fid = fopen(geoName,'w');
assert(fid >= 0, 'Impossibile scrivere GEO');
fprintf(fid,'// Sharp spike - metodologia MATLAB aerospike, raccordo trapezoidale unico\n');
fprintf(fid,'// Refinement level %d, Rff/Rb=%g\n',RefinementLevel,RffRb);
for i = 1:size(P,1)
    fprintf(fid,'Point(%d) = {%.12g, %.12g, 0, %.12g};\n', i, P(i,1), P(i,2), lc(i));
end

% Curves
lines = [ ...
     1,  1,  3;   % upstream axis to A2
     2,  2,  3;   % tip to A2
     3,  2,  4;   % tip to Aout
     5,  2,  5;   % cone wall
     6,  4,  6;   % cone outer
     7,  5,  6;   % normal at B
     8,  5,  7;   % transition wall
     9,  6,  8;   % transition outer
    10,  7,  8;   % normal at C
    11,  7,  9;   % stem wall 1
    12,  8, 10;   % stem outer 1
    13,  9, 10;   % normal at M
    14,  9, 11;   % stem wall 2
    15, 10, 12;   % stem outer 2
    16, 11, 12;   % normal at G
    18, 13, 11;   % wall inside corner block 2
    19, 14, 12;   % normal at J
    22, 16, 17;   % normal at P8
    23, 16, 18;   % cylinder wall
    24, 17, 19;   % cylinder outer
    25, 18, 19;   % outlet normal
    26, 19, 20;   % outlet
    27, 20, 21];  % farfield
arcs = [ ...
     4,  3,  2,  4;  % apex fan
    17, 13, 15, 14;  % body wall inside corner block 2
    20, 14, 15, 16;  % calotta wall
    21, 12, 15, 17;  % calotta outer
    28, 21, 22,  1]; % inlet arc
for i = 1:size(lines,1)
    fprintf(fid,'Line(%d) = {%d,%d};\n', lines(i,:));
end
for i = 1:size(arcs,1)
    fprintf(fid,'Circle(%d) = {%d,%d,%d};\n', arcs(i,:));
end

% Surfaces
loops = { ...
    [2, 4, -3], ...                         % 1 fan at apex
    [5, 7, -6, -3], ...                     % 2 cone strip
    [8,10,-9,-7], ...                       % 3 single transfinite trapezoidal raccordo
    [11,13,-12,-10], ...                    % 4 stem strip 1
    [14,16,-15,-13], ...                    % 5 stem strip 2
    [-18,17,19,-16], ...                    % 6 corner block 2
    [20,22,-21,-19], ...                    % 7 calotta strip
    [23,25,-24,-22], ...                    % 8 cylinder strip
    [1,4,6,9,12,15,21,24,26,27,28]};       % 9 outer triangles
for i = 1:numel(loops)
    fprintf(fid,'Curve Loop(%d) = {%s};\n', i, ids(loops{i}));
    fprintf(fid,'Plane Surface(%d) = {%d};\n', i, i);
end

% Transfinite curves: same methodology as aerospike.
% Normal direction
% fan and cone strip
fprintf(fid,'Transfinite Curve{%s} = %d Using Progression %.12g;\n', ids([2,3,7]), NBL_tip+1, GR_tip);
% stem/body blocks
fprintf(fid,'Transfinite Curve{%s} = %d Using Progression %.12g;\n', ids([10,13,16,17,18,19,22,25]), NBL+1, GR);
% Tangential direction
fprintf(fid,'Transfinite Curve{%d} = %d;\n', 4, NFan+1);
fprintf(fid,'Transfinite Curve{%s} = %d;\n', ids([5,6]), NCone+1);
% Both tangential edges of the trapezoid have matching nodes and grading.
fprintf(fid,'Transfinite Curve{8,9} = %d Using Progression %.12g;\n', NTrans+1, rTrans);
fprintf(fid,'Transfinite Curve{%s} = %d Using Progression %.12g;\n', ids([11,12]), NStem+1, rStem);
fprintf(fid,'Transfinite Curve{%s} = %d Using Progression %.12g;\n', ids([14,15]), NStem2+1, 1/rStem2);
fprintf(fid,'Transfinite Curve{%s} = %d;\n', ids([20,21]), NBody+1);
fprintf(fid,'Transfinite Curve{%s} = %d;\n', ids([23,24]), NCyl+1);

% Transfinite surfaces (one full-height trapezoid at the cone-stem junction)
fprintf(fid,'Transfinite Surface{1} = {2,3,4};\n');
fprintf(fid,'Transfinite Surface{2} = {2,5,6,4};\n');
fprintf(fid,'Transfinite Surface{3} = {5,7,8,6};\n');
fprintf(fid,'Transfinite Surface{4} = {7,9,10,8};\n');
fprintf(fid,'Transfinite Surface{5} = {9,11,12,10};\n');
fprintf(fid,'Transfinite Surface{6} = {11,13,14,12};\n');
fprintf(fid,'Transfinite Surface{7} = {14,16,17,12};\n');
fprintf(fid,'Transfinite Surface{8} = {16,18,19,17};\n');
fprintf(fid,'Recombine Surface{1:8};\n');

% Physical groups
fprintf(fid,'Physical Curve("wall") = {5,8,11,14,18,17,20,23};\n');
fprintf(fid,'Physical Curve("axis") = {1,2};\n');
fprintf(fid,'Physical Curve("inlet") = {28};\n');
fprintf(fid,'Physical Curve("farfield") = {27};\n');
fprintf(fid,'Physical Curve("outlet") = {25,26};\n');
fprintf(fid,'Physical Surface("fluid") = {1:9};\n');

% Background mesh fields
fprintf(fid,'\n//---------------------\n// Zona a triangoli: Distance + Threshold\n//---------------------\n');
fprintf(fid,'Field[1] = Distance;\n');
fprintf(fid,'Field[1].CurvesList = {%s};\n', ids([4,6,9,12,15,21,24]));
fprintf(fid,'Field[1].Sampling = 300;\n');
fprintf(fid,'Field[2] = Threshold;\n');
fprintf(fid,'Field[2].InField = 1;\n');
fprintf(fid,'Field[2].SizeMin = %.10g;\n', s0);
fprintf(fid,'Field[2].SizeMax = %.10g;\n', H);
fprintf(fid,'Field[2].DistMin = %.10g;\n', dNear0);
fprintf(fid,'Field[2].DistMax = %.10g;\n', dH);

idMin = 2;
for k = 1:numel(cEdge)
    if sEdge(k) < s0
        iD = 100 + 2*k; iT = iD + 1;
        fprintf(fid,'Field[%d] = Distance;\n', iD);
        fprintf(fid,'Field[%d].CurvesList = {%d};\n', iD, cEdge(k));
        fprintf(fid,'Field[%d].Sampling = 300;\n', iD);
        fprintf(fid,'Field[%d] = Threshold;\n', iT);
        fprintf(fid,'Field[%d].InField = %d;\n', iT, iD);
        fprintf(fid,'Field[%d].SizeMin = %.10g;\n', iT, sEdge(k));
        fprintf(fid,'Field[%d].SizeMax = %.10g;\n', iT, H);
        fprintf(fid,'Field[%d].DistMin = 0;\n', iT);
        fprintf(fid,'Field[%d].DistMax = %.10g;\n', iT, (H - sEdge(k))/(kGrow/f));
        idMin(end+1) = iT; %#ok<AGROW>
    end
end

if TipRefine
    fprintf(fid,'Field[20] = Distance;\n');
    fprintf(fid,'Field[20].CurvesList = {4,6};\n');
    fprintf(fid,'Field[20].Sampling = 500;\n');
    fprintf(fid,'Field[21] = Threshold;\n');
    fprintf(fid,'Field[21].InField = 20;\n');
    fprintf(fid,'Field[21].SizeMin = %.10g;\n', sTip);
    fprintf(fid,'Field[21].SizeMax = %.10g;\n', s0);
    fprintf(fid,'Field[21].DistMin = %.10g;\n', dTip);
    fprintf(fid,'Field[21].DistMax = %.10g;\n', dTip + (s0 - sTip)/kTip);
    fprintf(fid,'Field[21].StopAtDistMax = 1;\n');
    idMin(end+1) = 21;
end

fprintf(fid,'Field[30] = Min;\n');
fprintf(fid,'Field[30].FieldsList = {%s};\n', strjoin(arrayfun(@num2str,idMin,'UniformOutput',false),', '));
fprintf(fid,'Background Field = 30;\n');
fprintf(fid,'Mesh.MeshSizeExtendFromBoundary = 0;\n');
fprintf(fid,'Mesh.Algorithm = 6;\n');
fprintf(fid,'Mesh.MeshSizeFromCurvature = 0;\n');

fclose(fid);
fprintf('Scritto %s\n', geoName);

%% ---------------- FUNZIONI LOCALI ----------------
function [N, ar, sOuter] = arcAR(R, theta, dn, ARmax)
    assert(R > dn && theta > 0, 'Arco non valido');
    n0 = max(1, round(theta*(R-dn/2)/dn));
    cand = max(1,n0-3):(n0+3);
    q = zeros(size(cand));
    for i = 1:numel(cand)
        sides = [dn, 2*R*sin(theta/(2*cand(i))), 2*(R-dn)*sin(theta/(2*cand(i)))];
        q(i) = max(sides)/min(sides);
    end
    [ar,iBest] = min(q);
    N = cand(iBest);
    sOuter = R*theta/N;
    assert(ar <= ARmax+1e-10, 'Nessuna divisione dell''arco soddisfa ARmax');
end

function [N, r, ds] = gradeAR(L, sStart, sEnd)
    if abs(sEnd-sStart) <= 1e-12*max(sEnd,sStart)
        N = max(1,round(L/sStart)); r = 1;
        ds = repmat(L/N,1,N); return
    end
    sMean = (sEnd-sStart)/log(sEnd/sStart);
    N = max(2,round(L/sMean));
    r = (sEnd/sStart)^(1/(N-1));
    ds = r.^(0:N-1); ds = L*ds/sum(ds);
end

function str = ids(v)
    str = strjoin(arrayfun(@num2str,v,'UniformOutput',false),', ');
end

function ar = stripAR(A,B,C,D,N,r)
    t = [0,cumsum(r.^(0:N-1))]; t = t/t(end);
    p = A + t(:).*(B-A); q = C + t(:).*(D-C);
    a = sqrt(sum(diff(p).^2,2));
    b = sqrt(sum(diff(q).^2,2));
    dn = sqrt(sum((p-q).^2,2));
    sides = [a,b,dn(1:end-1),dn(2:end)];
    ar = max(max(sides,[],2)./min(sides,[],2));
end


function [N,r,ar,smin,smax] = transitionAR(A,B,C,D,ARmax)
    % A,B: inner edge of the last layer; C,D: outer edge.
    % The two sides have different normal spacing, inherited from the
    % cone and stem. Both tangential edges receive the same grading.
    h1=norm(C-A); h2=norm(D-B);
    L=(norm(B-A)+norm(D-C))/2;
    if abs(h2-h1)<=1e-12*max(h1,h2)
        hm=h1;
    else
        hm=(h2-h1)/log(h2/h1);
    end
    n0=max(2,round(L/hm));
    ar=inf; N=n0; r=1;
    for n=max(2,floor(0.7*n0)):ceil(1.4*n0)
        rr=(h2/h1)^(1/(n-1));
        q=stripAR(A,B,C,D,n,rr);
        if q<ar, ar=q; N=n; r=rr; end
    end
    assert(ar<=ARmax+1e-10, ...
        'AR teorico raccordo %.6f > %.6f: rivedere Ltrans o ARmax',ar,ARmax);
    ds=norm(D-C)*r.^(0:N-1)/sum(r.^(0:N-1));
    smin=min(ds); smax=max(ds);
end
