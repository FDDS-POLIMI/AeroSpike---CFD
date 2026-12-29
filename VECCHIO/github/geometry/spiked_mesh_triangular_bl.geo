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

// Isotropic near-wall refinement (no structured boundary layer).
DefineConstant[
  hNear = {0.000015, Min 0.000002, Max 0.0001, Name "Mesh/Near wall size [m]"},
  nearBand = {0.00008, Min 0.00001, Max 0.001, Name "Mesh/Fine wall band [m]"},
  nearTransition = {0.0015, Min 0.0002, Max 0.01, Name "Mesh/Wall transition [m]"},
  hAftNear = {0.000075, Min 0.000002, Max 0.0005, Name "Mesh/Aft wall size [m]"}
];
If (nearTransition <= nearBand)
  Error("nearTransition must exceed nearBand");
EndIf

// ---------------------------
// Flow Domain Dimensions
// ---------------------------

xmin = -20*D;                         // Upstream boundary: 400 mm a monte del naso
xmax =  20*D;                         // Downstream boundary: 400 mm a valle del naso
ymax =  20*D;                         // Farfield radius: 400 mm

// Intersezione geometrica tra lo stelo e la testa emisferica del corpo principale
xAttach = R - Sqrt(R*R - shaftR*shaftR);
xTip = -L;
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


// ---------------------------
// Mesh Parameters
// ---------------------------

h_wall = meshFactor*D/50;             // 0.40 mm vicino a spike, calotta e primo tratto di cilindro
h_tip  = meshFactor*D/200;            // 0.10 mm vicino allo spike (solo punta/aerodome)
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
//   tipCurves    : spike (solo punta), raffinamento h_tip
//   aftCurves    : cilindro dopo x = 4R, banda rada h_aft
// ---------------------------

wallCurves[] = {};
refineCurves[] = {};
tipCurves[] = {};
aftCurves[] = {};
shaftCurves[] = {};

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
  // Sharp spike, single unstructured triangular fluid surface.
  Point(20) = {xTip, 0, 0, lc};
  Point(21) = {xTip + tipLength, shaftR, 0, lc};
  Point(22) = {xAttach, shaftR, 0, lc};
  Line(1) = {1, 20};
  Line(2) = {20, 21};
  Line(3) = {21, 22};
  Circle(4) = {22, 10, 11};
  Line(5) = {11, 69};
  Line(6) = {69, 2};
  refineCurves[] = {2, 4, 5};
  tipCurves[] = {2};
  shaftCurves[] = {3};
  aftCurves[] = {6};
  Curve Loop(1) = {1, 2, 3, 4, 5, 6, 90, 91, 92};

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

  refineCurves[] = {2, 3, 5, 6};
  tipCurves[] = {2, 3};
  shaftCurves[] = {4};
  aftCurves[] = {7};
  Curve Loop(1) = {1, 2, 3, 4, 5, 6, 7, 90, 91, 92};

Else
  Error("configuration must be 0, 1 or 2");
EndIf

// Tutta la parete solida, compreso il cilindro fino all'uscita
wallCurves[] = {refineCurves[], shaftCurves[], aftCurves[]};

// Single fluid surface and named SU2 boundaries
Plane Surface(1) = {1};
Physical Curve("axis") = {1};
Physical Surface("fluid") = {1};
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
  // Solo lo spike (solo punta/aerodome): h_tip entro 3 mm, poi crescita fino a h_far a 50 mm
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

// Near-wall isotropic triangles (shaft excluded). Distance fields are sampled densely
// to avoid gaps in the fine band, including along the long cylinder.
Field[10] = Distance;
Field[10].CurvesList = {refineCurves[]};
Field[10].Sampling = 12000;
Field[11] = Threshold;
Field[11].InField = 10;
Field[11].SizeMin = meshFactor*hNear;
Field[11].SizeMax = h_far;
Field[11].DistMin = nearBand;
Field[11].DistMax = nearTransition;
Field[11].Sigmoid = 0;

Field[12] = Distance;
Field[12].CurvesList = {aftCurves[]};
Field[12].Sampling = 20000;
Field[13] = Threshold;
Field[13].InField = 12;
Field[13].SizeMin = meshFactor*hAftNear;
Field[13].SizeMax = h_far;
Field[13].DistMin = nearBand;
Field[13].DistMax = 0.003;
Field[13].Sigmoid = 0;

// Intermediate transition avoids a direct jump to farfield sizing.
Field[14] = Threshold;
Field[14].InField = 10;
Field[14].SizeMin = meshFactor*0.00005;
Field[14].SizeMax = h_far;
Field[14].DistMin = 0.0003;
Field[14].DistMax = 0.005;
Field[14].Sigmoid = 0;

Field[40] = Min;
Field[40].FieldsList = {5, 11, 13, 14};
Background Field = 40;

Mesh.MeshSizeFromPoints = 0;
Mesh.MeshSizeFromCurvature = 0;
Mesh.MeshSizeExtendFromBoundary = 0;
Mesh.MeshSizeMin = meshFactor*Min(hNear,hAftNear);
Mesh.MeshSizeMax = h_far;
Mesh.Algorithm = 6;
Mesh.Smoothing = 10;
Mesh.ElementOrder = 1;
Mesh.RecombineAll = 0;
Mesh.SaveAll = 0;
