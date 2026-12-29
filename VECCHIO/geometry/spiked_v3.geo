// ============================================================
// SPIKED BLUNT BODY -- PARAMETRIC 2D AXISYMMETRIC MERIDIAN
// Dimensioni: D = 20 mm, L = 2R = D (L/Rb = 2 come nel paper)
// 0 = blunt | 1 = sharp conical (semiangolo 10 deg, modello S1) | 2 = hemisphere aerodisk (B1)
// ============================================================

DefineConstant[
  geometryConfig = {2, Choices{0="0: Blunt Body", 1="1: Conical Spike", 2="2: Hemisphere Aerodisk"}, Name "Geometry/Model type (0-2)"},
  meshFactor    = {1.0, Min 0.2, Max 5.0, Step 0.1, Name "Mesh/Resolution factor"}
];

// meshFactor scales the global mesh density.

// ---------------------------
// Geometry Parameters
// ---------------------------

D = 0.020;                            // Main bluff body diameter: 20 mm
R = D/2;                              // Hemisphere radius (main body): 10 mm
L = 2.0*R;                            // Spike length: L/Rb = 2 -> 20 mm (= D)
shaftD = 0.1*D;                       // Spike shaft diameter: 2 mm
shaftR = shaftD/2;                    // Spike shaft radius: Rs/Rb = 0.1 -> 1 mm

// Parametri Configuration 1 (Conical Spike)
coneHalfAngle = 10.0 * Pi / 180.0;    // semiangolo theta = 10 deg (Tab. 1 / Fig. 1 del paper)
tipLength = shaftR / Tan(coneHalfAngle);   // lunghezza assiale della punta conica: ~5.7 mm

// Parametri Configuration 2 (Hemisphere Aerodisk)
hemiR = 0.25*R;                       // Rt/Rb = 0.25 -> raggio 2.5 mm (diametro 5 mm)

// ---------------------------
// Boundary layer (vedi Field[6] e la striscia transfinita della config 1)
// ---------------------------

// Criteri:
//  - blFirst da y+: con 2 um y+max ~ 3 a p = 9288 Pa (~1 a p = 997 Pa).
//    Per y+ <= 1 a 9288 Pa usare ~0.7e-6.
//  - blThickness < passo lungo parete negli spigoli concavi (h_tip = 0.1 mm),
//    altrimenti le colonne di quad si incrociano ("Edge not recovered").
//  - blRatio piu' alto possibile (<= 1.25) per avvicinare l'ultimo strato a h_tip:
//    con 2 um, 1.25 e 80 um -> 11 strati, ultimo ~19 um (salto ~5x verso 0.1 mm).
blFirst     = 2e-6;                   // altezza del primo strato [m]
blRatio     = 1.25;                   // rapporto di crescita
blThickness = 8e-5;                   // spessore totale [m]

// Numero di strati e altezza dell'ultimo strato (calcolati)
nBL    = Ceil(Log(1 + blThickness*(blRatio - 1)/blFirst)/Log(blRatio));
blLast = blFirst*blRatio^(nBL - 1);
Printf("Boundary layer: %g strati, ultimo strato %g m", nBL, blLast);

// Tip-strip parameters (config 1)

tipLen = Sqrt(tipLength*tipLength + shaftR*shaftR);  // total length of the tip
tipNormalX = -shaftR/tipLen;  // component of the normal versor in x-dir
tipNormalY = tipLength/tipLen;  // component of the normal versor in y-dir
nBLtip = nBL;     // stesso numero di strati del BoundaryLayer sullo stelo
rBLtip = blRatio; // stesso rapporto di crescita
tBLtip = blThickness; // total thickness of the transfinite lines region


// ---------------------------
// Flow Domain Dimensions
// ---------------------------

xmin = -20*D;                         // Upstream boundary: 400 mm a monte del naso
xmax =  20*D;                         // Downstream boundary: 400 mm a valle del naso
ymax =  20*D;                         // Farfield radius: 400 mm

// Intersezione geometrica tra lo stelo e la testa emisferica del corpo principale
xAttach = R - Sqrt(R*R - shaftR*shaftR);
xTip = -L;
xTipOuter = xTip - tBLtip*tipLen/shaftR;

h_tip_check = 0.9*meshFactor*D/200;   // 0.9*h_tip, usato nei controlli

// Basic parameter validity checks
If (shaftR >= R)
  Error("shaft diameter must be smaller than main body diameter");
EndIf
If (tipLength >= L + xAttach)
  Error("sharp spike tip is too long for the chosen L");
EndIf
If (hemiR <= shaftR || hemiR >= R)
  Error("hemisphere aerodisk radius must exceed shaft radius and be below body radius");
EndIf
If (xTip <= xmin)
  Error("spike tip lies outside upstream domain");
EndIf
If (blThickness >= h_tip_check)
  Error("blThickness must be smaller than h_tip (concave corners)");
EndIf

// ---------------------------
// Mesh Parameters
// ---------------------------

h_wall = meshFactor*D/50;             // 0.40 mm vicino a spike, calotta e primo tratto di cilindro
h_tip  = meshFactor*D/200;            // 0.10 mm vicino allo spike (punta/aerodome + stelo)
h_aft  = meshFactor*D/10;             // 2.00 mm sulla parete del cilindro dopo x = 4R
h_far  = meshFactor*D;                // 20 mm nel farfield
lc = h_far;

// ---------------------------
// Domain corner points
// ---------------------------

Point(1) = {xmin, 0,    0, lc};       // Upstream axis
Point(2) = {xmax, R,    0, lc};       // Downstream body (cylinder end)
Point(3) = {xmax, ymax, 0, lc};       // Downstream farfield
Point(4) = {xmin, ymax, 0, lc};       // Upstream farfield

// ---------------------------
// External curves, common to all configurations
// ---------------------------

Line(90) = {2, 3};                    // Downstream radial boundary (outlet)
Line(91) = {3, 4};                    // Upper farfield
Line(92) = {4, 1};                    // Upstream radial boundary (inlet)

// ---------------------------
// Shared hemisphere construction (Main Body)
// ---------------------------

Point(10) = {R, 0, 0, lc};            // Arc centre of main body nose
Point(11) = {R, R, 0, lc};            // Main body shoulder
Point(69) = {4*R, R, 0, lc};          // Fine della zona raffinata sul cilindro (x = 40 mm)

// ---------------------------
// Dynamic lists
//   wallCurves   : tutte le pareti solide (Physical "wall" + strato limite)
//   refineCurves : pareti fino a x = 4R, da cui si misurano i raffinamenti
//   tipCurves    : spike (punta + stelo), raffinamento h_tip
//   aftCurves    : cilindro dopo x = 4R, banda rada h_aft
// ---------------------------

wallCurves[] = {};
refineCurves[] = {};
tipCurves[] = {};
aftCurves[] = {};

If (geometryConfig == 0)
  // Blunt hemispherical body, no spike.
  Point(12) = {0, 0, 0, lc};
  Line(1) = {1, 12};
  Circle(2) = {12, 10, 11};
  Line(3) = {11, 69};
  Line(4) = {69, 2};
  refineCurves[] = {2, 3};
  aftCurves[] = {4};
  Curve Loop(1) = {1, 2, 3, 4, 90, 91, 92};

ElseIf (geometryConfig == 1)
  // Sharp spike: transfinite quad strip on the inclined cone,
  // with the structured strip directly adjoining the unstructured fluid domain.
  Point(20) = {xTip, 0, 0, lc};
  Point(21) = {xTip + tipLength, shaftR, 0, lc};
  Point(22) = {xAttach, shaftR, 0, lc};

  // Outer points for the tip strip.
  Point(120) = {xTipOuter, 0, 0, lc};
  Point(125) = {
    xTip + tipLength + tBLtip*tipNormalX,
    shaftR + tBLtip*tipNormalY,
    0, lc
  };

  // Physical wall geometry.
  Line(1) = {1, 120};
  Line(2) = {20, 21};
  Line(3) = {21, 22};
  Circle(4) = {22, 10, 11};
  Line(5) = {11, 69};
  Line(6) = {69, 2};
  refineCurves[] = {2, 3, 4, 5};
  tipCurves[] = {2, 3};
  aftCurves[] = {6};

  // Tip wedge and shared interface with the remaining fluid domain
  Line(7) = {120, 20};
  Line(306) = {120, 125};
  Line(214) = {21, 125};

  // Remaining unstructured fluid domain.
  Curve Loop(1) = {1, 306, -214, 3, 4, 5, 6, 90, 91, 92};

  // Structured tip wedge; its edge 214 is shared with Surface 1.
  Curve Loop(106) = {7, 2, 214, -306};

ElseIf (geometryConfig == 2)
  // Rounded spike: hemispherical tip and shaft.
  Point(30) = {xTip, 0, 0, lc};
  Point(31) = {xTip + hemiR, 0, 0, lc};
  Point(32) = {xTip + hemiR, hemiR, 0, lc};
  Point(33) = {xTip + hemiR, shaftR, 0, lc};
  Point(34) = {xAttach, shaftR, 0, lc};

  Line(1) = {1, 30};
  Circle(2) = {30, 31, 32};
  Line(3) = {32, 33};
  Line(4) = {33, 34};
  Circle(5) = {34, 10, 11};
  Line(6) = {11, 69};
  Line(7) = {69, 2};

  refineCurves[] = {2, 3, 4, 5, 6};
  tipCurves[] = {2, 3, 4};
  aftCurves[] = {7};
  Curve Loop(1) = {1, 2, 3, 4, 5, 6, 7, 90, 91, 92};

Else
  Error("configuration must be 0, 1 or 2");
EndIf

// Tutta la parete solida, compreso il cilindro fino all'uscita
wallCurves[] = {refineCurves[], aftCurves[]};

// ---------------------------
// Fluid surfaces and transfinite tip mesh
// ---------------------------

If (geometryConfig == 1)
  Plane Surface(1) = {1};  // define the regions where the fluid is
  Plane Surface(106) = {106};

  // Counts are numbers of nodes. The tip edge and its outer edge match. It's needed to define the transfinite region
  tipOuterLen = tipLen + tBLtip*tipLength/shaftR;
  nTip = Ceil(tipOuterLen/h_tip) + 1;
  Transfinite Curve {2, 306} = nTip;
  Transfinite Curve {214} = nBLtip + 1 Using Progression rBLtip;
  Transfinite Curve {7} = nBLtip + 1 Using Progression 1/rBLtip;

  Transfinite Surface {106} = {120, 20, 21, 125};
  Recombine Surface {106};
Else
  Plane Surface(1) = {1};
EndIf

// ---------------------------
// Named boundaries for SU2
// ---------------------------

If (geometryConfig == 1)
  Physical Curve("axis") = {1, 7};
  Physical Surface("fluid") = {1, 106};
Else
  Physical Curve("axis") = {1};
  Physical Surface("fluid") = {1};
EndIf

Physical Curve("wall") = {wallCurves[]};
Physical Curve("outlet") = {90};
Physical Curve("farfield") = {91};
Physical Curve("inlet") = {92};

// ---------------------------
// Graded size field
// ---------------------------

// Pareti fino a x = 4R: h_wall entro 6 mm, poi crescita fino a h_far a 50 mm
Field[1] = Distance;
Field[1].CurvesList = {refineCurves[]};
Field[1].Sampling = 300;

Field[2] = Threshold;
Field[2].InField = 1;
Field[2].SizeMin = h_wall;
Field[2].SizeMax = h_far;
Field[2].DistMin = 0.30*D;            // 6 mm
Field[2].DistMax = 2.5*D;             // 50 mm
Field[2].Sigmoid = 1;                 // Transizione morbida a "S"

// Cilindro dopo x = 4R: banda rada, per non lasciare celle da h_far a parete
Field[7] = Distance;
Field[7].CurvesList = {aftCurves[]};
Field[7].Sampling = 300;

Field[8] = Threshold;
Field[8].InField = 7;
Field[8].SizeMin = h_aft;
Field[8].SizeMax = h_far;
Field[8].DistMin = 0.30*D;            // 6 mm
Field[8].DistMax = 2.5*D;             // 50 mm
Field[8].Sigmoid = 1;

If (geometryConfig != 0)
  // Solo lo spike (punta/aerodome + stelo): h_tip entro 3 mm, poi crescita fino a h_far a 50 mm
  Field[3] = Distance;
  Field[3].CurvesList = {tipCurves[]};
  Field[3].Sampling = 150;

  Field[4] = Threshold;
  Field[4].InField = 3;
  Field[4].SizeMin = h_tip;
  Field[4].SizeMax = h_far;
  Field[4].DistMin = 1.5*shaftD;      // 3 mm
  Field[4].DistMax = 25.00*shaftD;    // 50 mm
  Field[4].Sigmoid = 1;               // Transizione morbida a "S"

  Field[5] = Min;
  Field[5].FieldsList = {2, 4, 8};
Else
  Field[5] = Min;
  Field[5].FieldsList = {2, 8};
EndIf

Background Field = 5;

// -------------------------
// Boundary layer for RANS
// -------------------------

Field[6] = BoundaryLayer;
Field[6].Size = blFirst;
Field[6].Ratio = blRatio;
Field[6].Thickness = blThickness;
Field[6].Quads = 1;

If (geometryConfig == 1)
  // Sulla punta conica lo strato limite e' la striscia transfinita
  Field[6].CurvesList = {3, 4, 5, 6};
  Field[6].PointsList = {2};
ElseIf (geometryConfig == 0)
  Field[6].CurvesList = {wallCurves[]};
  Field[6].PointsList = {2, 12};
Else
  Field[6].CurvesList = {wallCurves[]};
  Field[6].PointsList = {2, 30};
EndIf

BoundaryLayer Field = 6;

// -------------------------
// Mesh controls
// -------------------------

Mesh.MeshSizeFromPoints = 0;
Mesh.MeshSizeFromCurvature = 0;
Mesh.MeshSizeExtendFromBoundary = 0;
Mesh.MeshSizeMin = blFirst;           // non limita lo strato limite
Mesh.MeshSizeMax = h_far;
Mesh.Algorithm = 6;
Mesh.Smoothing = 10;
Mesh.ElementOrder = 1;
Mesh.SaveAll = 0;
