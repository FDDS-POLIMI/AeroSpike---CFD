// ============================================================
// spiked_v6 (14/12/2026): come la v5, con due modifiche:
//  1. mesh un po' meno fine ovunque: meshFactor 1 (v6) = meshFactor 1.2 (v5)
//     (tutte le dimensioni di riferimento moltiplicate per sizeScale = 1.2);
//  2. strato limite dello spike (aerodome, retro, stelo) piu' sottile, al massimo
//     blSpikeMax = 0.5 mm, fisso al variare di meshFactor, perche' l'urto staccato
//     davanti all'aerodome resti fuori dai quad. Soluzione v5 sull'asse: compressione
//     dell'urto da ~0.65 mm, Mach 4 a 0.80 mm (Billig per sfera a Mach 7: 0.76 mm).
//     Calotta e cilindro: strato limite come la v5 (ratio 1.1, raccordo con i triangoli).
// spiked_v5 (2/12/2026): come la v4, ma con ratio di crescita 1.1 invece di 1.2
// (strato di quad spesso il doppio, stesso primo e ultimo strato).
//  - Strato limite strutturato (superfici transfinite) con primo strato 2 um,
//    ratio 1.1 e spessore tale che l'ultimo strato raccordi con i triangoli
//    sopra (scala con meshFactor). Blocchi d'angolo negli spigoli concavi e
//    ventaglio sullo spigolo convesso dell'aerodome: passo lungo parete h_tip
//    fino agli spigoli. Nessun campo BoundaryLayer.
//  - D = 40 mm (Re = 4e5 come nel paper).
//  - Dominio parametrico (upGap, outX, topY in multipli di Rb).
//  - Parete divisa nei marker "spike", "body", "cylinder".
// ============================================================
// SPIKED BLUNT BODY -- PARAMETRIC 2D AXISYMMETRIC MERIDIAN
// Dimensioni: D = 40 mm, L = 2R = D (L/Rb = 2 come nel paper)
// 0 = blunt | 1 = sharp conical (semiangolo 10 deg, modello S1) | 2 = hemisphere aerodisk (B1)
// ============================================================

DefineConstant[
  geometryConfig = {2, Choices{0="0: Blunt Body", 1="1: Conical Spike", 2="2: Hemisphere Aerodisk"}, Name "Geometry/Model type (0-2)"},
  meshFactor    = {1.0, Min 0.2, Max 5.0, Step 0.1, Name "Mesh/Resolution factor"},
  upGap         = {3.0, Min 0.5, Max 20.0, Step 0.5, Name "Dominio/Ingresso davanti alla punta (x Rb)"},
  outX          = {8.0, Min 4.5, Max 40.0, Step 0.5, Name "Dominio/Uscita, x dal naso della calotta (x Rb)"},
  topY          = {6.0, Min 3.0, Max 40.0, Step 0.5, Name "Dominio/Bordo superiore, y (x Rb)"}
];

// meshFactor scales the global mesh density.

// ---------------------------
// Geometry Parameters
// ---------------------------

D = 0.040;                            // Diametro del corpo: 40 mm -> Re_D = 4e5 a p = 997 Pa, T = 79.63 K (paper)
R = D/2;                              // Raggio della calotta Rb: 20 mm
L = 2.0*R;                            // Lunghezza dello spike: L/Rb = 2 -> 40 mm
shaftD = 0.1*D;                       // Diametro dello stelo: 4 mm
shaftR = shaftD/2;                    // Raggio dello stelo: Rs/Rb = 0.1 -> 2 mm

// Parametri Configuration 1 (Conical Spike)
coneHalfAngle = 10.0 * Pi / 180.0;    // semiangolo theta = 10 deg (Tab. 1 / Fig. 1 del paper)
tipLength = shaftR / Tan(coneHalfAngle);   // lunghezza assiale della punta conica: ~11.3 mm

// Parametri Configuration 2 (Hemisphere Aerodisk)
hemiR = 0.25*R;                       // Rt/Rb = 0.25 -> raggio 5 mm (diametro 10 mm)

// ---------------------------
// Strato limite (superfici transfinite, vedi "Strato limite strutturato" sotto)
// ---------------------------

// Criteri:
//  - blFirst da y+ <= 1: y+ max misurato con 2 um = 0.66 (spiked_v3, Mach 7).
//  - blRatio = 1.1 (v5). Con 1.2 (v4) i quad erano spessi 0.45 mm e subito dopo il
//    riattacco sulla calotta (Theta = 42-60 deg) contenevano solo il 50-66% di u_e
//    (soluzione v4, AUSM 2o ordine, Barth-Jespersen). A parita' di ultimo strato,
//    1.1 raddoppia lo spessore (0.89 mm): almeno il 75% di u_e nei quad su tutta la
//    parte anteriore del corpo.
//  - Spessore: l'ultimo strato deve raccordare con i triangoli sopra, cioe'
//    h_tip/blLast ~ blJump (un passo di crescita in piu'). Il numero di strati
//    e lo spessore seguono da h_tip, quindi scalano con meshFactor:
//      (D = 40 mm)
//      meshFactor 2   -> 47 strati, ultimo 160 um, spessore 1.74 mm
//      meshFactor 1   -> 40 strati, ultimo  82 um, spessore 0.89 mm
//      meshFactor 0.5 -> 32 strati, ultimo  38 um, spessore 0.40 mm
//  - Verifica con delta95 (soluzione v4, D = 40 mm, Mach 7): a 0.90 mm u/u_e >= 0.87
//    sull'aerodome, >= 0.76 sulla calotta dopo il riattacco, >= 0.79 tra 60 e 90 deg;
//    il resto dello strato limite e' risolto dai triangoli (h_tip vicino alle pareti).
//  - Strato limite strutturato: strisce transfinite lungo le pareti, di spessore
//    blThickness con nBL celle graduate (primo strato esattamente blFirst), e
//    blocchi d'angolo: quadrato graduato verso le due pareti negli spigoli concavi
//    (retro/stelo, stelo/calotta); ventaglio (quarto di cerchio di raggio pari allo
//    spessore, strati concentrici) nello spigolo convesso sul bordo dell'aerodome.
//    Lungo parete il passo e' h_tip fino agli spigoli (h_aft sul cilindro a valle,
//    raggiunto con una progressione da h_tip).
blFirst = 2e-6;                       // altezza del primo strato [m]
blRatio = 1.1;                        // rapporto di crescita (v4: 1.2)
blJump  = 1.2;                        // rapporto obiettivo triangoli / ultimo strato
// nBL, blLast, blThickness sono calcolati dopo h_tip (Mesh Parameters)
// Nota: in questo file "lc" dei punti non conta (MeshSizeFromPoints = 0).

// Tip-strip parameters (config 1)

tipLen = Sqrt(tipLength*tipLength + shaftR*shaftR);  // total length of the tip
tipNormalX = -shaftR/tipLen;  // component of the normal versor in x-dir
tipNormalY = tipLength/tipLen;  // component of the normal versor in y-dir


// ---------------------------
// Flow Domain Dimensions
// ---------------------------

// Dominio (parametri upGap, outX, topY in multipli di Rb, modificabili da Gmsh).
// Dalla soluzione a Mach 7 con D = 20 mm (stessa mesh scalata): il flusso e' indisturbato fino a 0.05 Rb davanti
// alla punta; l'urto staccato e' a y ~ 2 Rb per x = 2.3 Rb, y ~ 3 Rb per x = 4.9 Rb,
// y ~ 4 Rb per x = 8.4 Rb. Con i valori di default (3, 8, 6) l'urto esce
// dall'uscita (a y ~ 3.9 Rb) e non taglia il bordo superiore.
xmin = -L - upGap*R;                  // ingresso: upGap*Rb davanti alla punta (default -100 mm)
xmax =  outX*R;                       // uscita (default 160 mm)
ymax =  topY*R;                       // bordo superiore (default 120 mm)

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
If (xTip <= xmin || xmax <= 4.5*R)
  Error("dominio troppo corto: ingresso oltre la punta o uscita prima di x = 4R");
EndIf


// ---------------------------
// Mesh Parameters
// ---------------------------

// (2/12) dimensioni dimezzate: meshFactor 1 = vecchio meshFactor 0.5
// (14/12, v6) sizeScale = 1.2: meshFactor 1 della v6 = meshFactor 1.2 della v5
sizeScale = 1.2;
h_wall = sizeScale*meshFactor*D/200;  // 0.24 mm vicino a calotta e primo tratto di cilindro
h_tip  = sizeScale*meshFactor*D/400;  // 0.12 mm vicino allo spike e sopra lo strato limite
h_aft  = sizeScale*meshFactor*D/20;   // 2.40 mm sulla parete del cilindro all'uscita
h_far  = sizeScale*meshFactor*D/2;    // 24 mm ai bordi del dominio

// Strato limite: ultimo strato = h_tip/blJump (arrotondato al numero intero di strati)
nBL         = 1 + Floor(Log(h_tip/blJump/blFirst)/Log(blRatio));
blLast      = blFirst*blRatio^(nBL - 1);
blThickness = blFirst*(blRatio^nBL - 1)/(blRatio - 1);   // spessore reale
Printf("Boundary layer: %g strati, ultimo strato %g m, spessore %g m", nBL, blLast, blThickness);
Printf("Salto ultimo strato -> triangoli: %g", h_tip/blLast);

// Strato limite dello spike (v6): spessore <= blSpikeMax per tenere l'urto fuori dai quad.
// Stesso primo strato, rapporto fisso blSpikeRatio; il numero di strati e' il massimo
// che resta entro blSpikeMax. L'ultimo strato (~65 um) e' piu' piccolo dei triangoli
// sopra (h_tip), quindi il salto quad -> triangoli e' maggiore che su calotta e cilindro.
blSpikeMax   = 0.5e-3;                // [m] (urto sull'asse a ~0.65-0.80 mm dalla punta)
blSpikeRatio = 1.15;
If (blThickness <= blSpikeMax)
  rS = blRatio; nBLs = nBL;           // mesh molto fine: lo strato standard sta gia' sotto
Else
  rS = blSpikeRatio;
  nBLs = Floor(Log(1 + blSpikeMax*(rS - 1)/blFirst)/Log(rS));
EndIf
If (geometryConfig != 2)
  rS = blRatio; nBLs = nBL;           // solo l'aerodome (config 2) ha lo strato ridotto
EndIf
blSpikeLast = blFirst*rS^(nBLs - 1);
tS = blFirst*(rS^nBLs - 1)/(rS - 1);
Printf("Strato limite spike: %g strati, ratio %g, ultimo %g m, spessore %g m, salto %g", nBLs, rS, blSpikeLast, tS, h_tip/blSpikeLast);

// Striscia della punta conica (config 1): stessi strati dello stelo
nBLtip = nBL;
rBLtip = blRatio;
tBLtip = blThickness;
xTipOuter = xTip - tBLtip*tipLen/shaftR;

lc = h_far;


// ---------------------------
// Controlli sullo strato limite strutturato
// ---------------------------
t = blThickness;                      // abbreviazione: strato su calotta e cilindro
yI = shaftR + tS;                     // vertice esterno del blocco stelo/calotta:
xI = R - Sqrt((R + t)^2 - yI^2);      // parallela allo stelo (tS)  x  parallela alla calotta (t)
xB = xTip + hemiR;                    // x del retro dell'aerodome (config 2)
If (geometryConfig == 1)
  If (xI <= xTip + tipLength + h_tip)
    Error("strato limite troppo spesso: il blocco stelo/calotta raggiunge la punta conica");
  EndIf
EndIf
If (geometryConfig == 2)
  If (xI <= xB + tS + h_tip)
    Error("strato limite troppo spesso: il blocco stelo/calotta raggiunge l'aerodome");
  EndIf
  If (hemiR - shaftR - tS <= 2*h_tip)
    Error("strato limite troppo spesso per il retro dell'aerodome (ridurre meshFactor)");
  EndIf
EndIf

// ---------------------------
// Punti comuni: dominio, calotta, bordo esterno dello strato sul cilindro
// ---------------------------

Point(1) = {xmin, 0,    0, lc};       // Upstream axis
Point(2) = {xmax, R,    0, lc};       // Downstream body (cylinder end)
Point(3) = {xmax, ymax, 0, lc};       // Downstream farfield
Point(4) = {xmin, ymax, 0, lc};       // Upstream farfield

Point(10) = {R, 0, 0, lc};            // Arc centre of main body nose
Point(11) = {R, R, 0, lc};            // Main body shoulder
Point(69) = {4*R, R, 0, lc};          // Fine della zona raffinata sul cilindro (x = 4 Rb)

Point(111) = {R,    R + t, 0, lc};    // bordo strato sopra la spalla
Point(169) = {4*R,  R + t, 0, lc};    // bordo strato a x = 4R
Point(102) = {xmax, R + t, 0, lc};    // bordo strato all'uscita

// Curve comuni. Convenzione: le curve normali alla parete partono dalla parete
// (Progression blRatio = primo strato a parete).
Line(10) = {11, 69};                  // cilindro fino a x = 4R
Line(11) = {69, 2};                   // cilindro a valle
Line(53) = {11, 111};                 // normale alla spalla
Line(54) = {69, 169};                 // normale a x = 4R
Line(55) = {2, 102};                  // normale all'uscita (parte di "outlet")
Line(64) = {111, 169};                // bordo strato, cilindro
Line(65) = {169, 102};                // bordo strato, cilindro a valle
Line(90) = {102, 3};                  // Downstream radial boundary (outlet, sopra lo strato)
Line(91) = {3, 4};                    // Upper farfield
Line(92) = {4, 1};                    // Upstream radial boundary (inlet)

Curve Loop(206) = {10, 54, -64, -53}; // strato sul cilindro fino a 4R
Curve Loop(207) = {11, 55, -65, -54}; // strato sul cilindro a valle

// ---------------------------
// Liste
//   wallCurves   : tutte le pareti solide (Physical "spike", "body", "cylinder")
//   refineCurves : pareti fino a x = 4R, da cui si misurano i raffinamenti
//   tipCurves    : spike (punta + stelo), raffinamento h_tip
//   aftCurves    : cilindro dopo x = 4R
//   axisCurves   : asse (Physical "axis")
//   blockSurf    : superfici strutturate dello strato limite
// ---------------------------

refineCurves[] = {};
tipCurves[] = {};
aftCurves[] = {11};
blockSurf[] = {206, 207};

If (geometryConfig != 0)
  // Blocco d'angolo stelo/calotta e strato sulla calotta
  Point(34)  = {xAttach, shaftR, 0, lc};                       // spigolo stelo/calotta
  Point(134) = {xI, yI, 0, lc};                                // vertice esterno del blocco
  Point(234) = {xI, shaftR, 0, lc};                            // piede sullo stelo
  Point(334) = {R + R*(xI - R)/(R + t), R*yI/(R + t), 0, lc};  // piede radiale sulla calotta

  Line(7)    = {34, 234};             // stelo nel blocco (graduato dallo spigolo)
  Circle(8)  = {34, 10, 334};         // calotta nel blocco (graduata dallo spigolo)
  Circle(9)  = {334, 10, 11};         // calotta
  Line(51)   = {234, 134};            // normale allo stelo
  Line(52)   = {334, 134};            // normale alla calotta
  Circle(63) = {134, 10, 111};        // bordo strato sulla calotta

  Curve Loop(204) = {-7, 8, 52, -51};  // blocco d'angolo stelo/calotta
  Curve Loop(205) = {9, 53, -63, -52}; // strato sulla calotta
  blockSurf[] += {204, 205};
EndIf

If (geometryConfig == 0)
  // Blunt hemispherical body, no spike.
  Point(12)  = {0, 0, 0, lc};
  Point(112) = {-t, 0, 0, lc};
  Line(1)    = {1, 112};
  Circle(9)  = {12, 10, 11};
  Line(56)   = {12, 112};             // normale al naso, sull'asse
  Circle(63) = {112, 10, 111};
  Curve Loop(205) = {9, 53, -63, -56};
  blockSurf[] += {205};
  refineCurves[] = {9, 10};
  axisCurves[] = {1, 56};
  Curve Loop(1) = {1, 63, 64, 65, 90, 91, 92};

ElseIf (geometryConfig == 1)
  // Sharp spike: striscia transfinita sulla punta conica e sullo stelo.
  Point(20) = {xTip, 0, 0, lc};
  Point(21) = {xTip + tipLength, shaftR, 0, lc};
  Point(120) = {xTipOuter, 0, 0, lc};
  Point(125) = {
    xTip + tipLength + tBLtip*tipNormalX,
    shaftR + tBLtip*tipNormalY,
    0, lc
  };

  Line(1)   = {1, 120};
  Line(2)   = {20, 21};               // punta conica
  Line(6)   = {21, 234};              // stelo
  Line(17)  = {120, 20};              // asse sotto la striscia della punta
  Line(306) = {120, 125};             // bordo striscia della punta
  Line(214) = {21, 125};              // normale alla fine della punta
  Line(33)  = {125, 134};             // bordo strato sullo stelo

  Curve Loop(106) = {17, 2, 214, -306};  // striscia della punta
  Curve Loop(203) = {6, 51, -33, -214};  // strato sullo stelo
  blockSurf[] += {106, 203};
  refineCurves[] = {2, 6, 7, 8, 9, 10};
  tipCurves[] = {2, 6, 7};
  axisCurves[] = {1, 17};
  Curve Loop(1) = {1, 306, 33, 63, 64, 65, 90, 91, 92};

ElseIf (geometryConfig == 2)
  // Hemisphere aerodisk: strato su aerodome, retro e stelo,
  // blocco d'angolo convesso sul bordo dell'aerodome e concavo retro/stelo.
  Point(30)  = {xTip, 0, 0, lc};                // punta
  Point(31)  = {xB, 0, 0, lc};                  // centro dell'aerodome
  Point(32)  = {xB, hemiR, 0, lc};              // bordo dell'aerodome (spigolo convesso)
  Point(33)  = {xB, shaftR, 0, lc};             // spigolo concavo retro/stelo
  Point(130) = {xTip - tS, 0, 0, lc};           // bordo strato sull'asse
  Point(132) = {xB, hemiR + tS, 0, lc};
  Point(332) = {xB + tS, hemiR, 0, lc};
  Point(333) = {xB + tS, shaftR + tS, 0, lc};   // vertice esterno blocco concavo
  Point(433) = {xB, shaftR + tS, 0, lc};        // piede sul retro
  Point(533) = {xB + tS, shaftR, 0, lc};        // piede sullo stelo

  Line(1)    = {1, 130};
  Circle(2)  = {30, 31, 32};          // aerodome
  Line(3)    = {32, 433};             // retro dell'aerodome
  Line(4)    = {33, 433};             // retro nel blocco d'angolo (graduato dallo spigolo)
  Line(5)    = {33, 533};             // stelo nel blocco d'angolo (graduato dallo spigolo)
  Line(6)    = {533, 234};            // stelo
  Line(41)   = {30, 130};             // normale alla punta, sull'asse
  Line(42)   = {32, 132};             // normale all'aerodome nel bordo
  Line(43)   = {32, 332};             // normale al retro nel bordo
  Circle(44) = {332, 32, 132};        // bordo esterno del ventaglio (raggio tS)
  Line(46)   = {433, 333};            // normale al retro
  Line(47)   = {533, 333};            // normale allo stelo
  Circle(31) = {130, 31, 132};        // bordo strato sull'aerodome
  Line(32)   = {332, 333};            // bordo strato sul retro
  Line(33)   = {333, 134};            // bordo strato sullo stelo

  Curve Loop(200) = {2, 42, -31, -41};  // strato sull'aerodome
  Curve Loop(201) = {43, 44, -42};      // ventaglio sullo spigolo convesso
  Curve Loop(202) = {3, 46, -32, -43};  // strato sul retro
  Curve Loop(208) = {5, 47, -46, -4};   // blocco d'angolo concavo retro/stelo
  Curve Loop(203) = {6, 51, -33, -47};  // strato sullo stelo
  blockSurf[] += {200, 201, 202, 208, 203};
  refineCurves[] = {2, 3, 4, 5, 6, 7, 8, 9, 10};
  tipCurves[] = {2, 3, 4, 5, 6, 7};
  axisCurves[] = {1, 41};
  Curve Loop(1) = {1, 31, -44, 32, 33, 63, 64, 65, 90, 91, 92};

Else
  Error("configuration must be 0, 1 or 2");
EndIf

// Tutta la parete solida, compreso il cilindro fino all'uscita
wallCurves[] = {refineCurves[], aftCurves[]};

// ---------------------------
// Superfici e discretizzazione transfinita dello strato limite
// ---------------------------

Plane Surface(1) = {1};               // dominio non strutturato (triangoli)
For k In {0 : #blockSurf[] - 1}
  Plane Surface(blockSurf[k]) = {blockSurf[k]};
EndFor

// Normali alla parete: nBL celle graduate, primo strato = blFirst
Transfinite Curve {53, 54, 55} = nBL + 1 Using Progression blRatio;
If (geometryConfig == 0)
  Transfinite Curve {56} = nBL + 1 Using Progression blRatio;
Else
  // blocco stelo/calotta: lungo lo stelo (7) e normale alla calotta (52) strato della calotta,
  // normale allo stelo (51) e lungo la calotta (8) strato dello spike
  Transfinite Curve {7, 52} = nBL + 1 Using Progression blRatio;
  Transfinite Curve {8, 51} = nBLs + 1 Using Progression rS;
EndIf

// Lungo parete: h_tip fino a x = 4R (bordo esterno con lo stesso numero di nodi)
If (geometryConfig == 0)
  nSph = Ceil(0.5*Pi*(R + t)/h_tip) + 1;
Else
  angSph = Atan2(yI, xI - R) - 0.5*Pi;  // apertura della calotta fuori dal blocco d'angolo
  nSph = Ceil(angSph*(R + t)/h_tip) + 1;
EndIf
Transfinite Curve {9, 63} = nSph;
Transfinite Curve {10, 64} = Ceil(3*R/h_tip) + 1;

// Cilindro a valle: progressione da h_tip (a x = 4R) fino a ~h_aft (uscita)
Laft = xmax - 4*R;
pAft = (Laft - h_tip)/(Laft - h_aft);
nAft = Ceil(Log(1 + Laft*(pAft - 1)/h_tip)/Log(pAft));
Transfinite Curve {11, 65} = nAft + 1 Using Progression pAft;

If (geometryConfig == 1)
  // Punta conica
  tipOuterLen = tipLen + tBLtip*tipLength/shaftR;
  nTip = Ceil(tipOuterLen/h_tip) + 1;
  Transfinite Curve {2, 306} = nTip;
  Transfinite Curve {214} = nBLtip + 1 Using Progression rBLtip;
  Transfinite Curve {17} = nBLtip + 1 Using Progression 1/rBLtip;
  Transfinite Curve {6, 33} = Ceil((xI - xTip - tipLength)/h_tip) + 1;
  Transfinite Surface {106} = {120, 20, 21, 125};
  Transfinite Surface {203} = {21, 234, 134, 125};
EndIf

If (geometryConfig == 2)
  Transfinite Curve {41, 42, 43, 46, 47, 4, 5} = nBLs + 1 Using Progression rS;
  // Ventaglio: arco esterno diviso in parti uguali di circa h_tip (almeno 3)
  nFan = Ceil(0.5*Pi*tS/(0.8*h_tip));
  If (nFan < 3)
    nFan = 3;
  EndIf
  Transfinite Curve {44} = nFan + 1;
  Transfinite Curve {2, 31} = Ceil(0.5*Pi*(hemiR + tS)/h_tip) + 1;
  Transfinite Curve {3, 32} = Ceil((hemiR - shaftR - tS)/h_tip) + 1;
  Transfinite Curve {6, 33} = Ceil((xI - xB - tS)/h_tip) + 1;
  Transfinite Surface {200} = {30, 32, 132, 130};
  Transfinite Surface {201} = {32, 332, 132};   // primo vertice = centro del ventaglio
  Transfinite Surface {202} = {32, 433, 333, 332};
  Transfinite Surface {208} = {33, 533, 333, 433};
  Transfinite Surface {203} = {533, 234, 134, 333};
EndIf

If (geometryConfig == 0)
  Transfinite Surface {205} = {12, 11, 111, 112};
Else
  Transfinite Surface {204} = {234, 34, 334, 134};
  Transfinite Surface {205} = {334, 11, 111, 134};
EndIf
Transfinite Surface {206} = {11, 69, 169, 111};
Transfinite Surface {207} = {69, 2, 102, 169};
Recombine Surface {blockSurf[]};
// Niente smoothing sulle superfici transfinite: altrimenti Gmsh (Mesh.Smoothing)
// ridistribuisce i nodi interni e il primo strato passa da 2 a ~3.4 um
Smoother Surface {blockSurf[]} = 0;

// ---------------------------
// Named boundaries for SU2
// ---------------------------

Physical Curve("axis") = {axisCurves[]};
// Parete divisa in tre marker (in SU2: MARKER_HEATFLUX/ISOTHERMAL, PLOTTING e
// MONITORING con spike, body, cylinder). "body" = calotta, come il CD del paper.
If (geometryConfig == 1)
  spikeCurves[] = {2, 6, 7};          // punta conica, stelo, stelo nel blocco d'angolo
ElseIf (geometryConfig == 2)
  spikeCurves[] = {2, 3, 4, 5, 6, 7}; // aerodome, retro, stelo (blocchi d'angolo compresi)
EndIf
If (geometryConfig == 0)
  bodyCurves[] = {9};
Else
  bodyCurves[] = {8, 9};              // calotta (compreso il tratto nel blocco d'angolo)
  Physical Curve("spike") = {spikeCurves[]};
EndIf
Physical Curve("body") = {bodyCurves[]};
Physical Curve("cylinder") = {10, 11};
Physical Curve("outlet") = {55, 90};
Physical Curve("farfield") = {91};
Physical Curve("inlet") = {92};
Physical Surface("fluid") = {1, blockSurf[]};

// ---------------------------
// Graded size field
// ---------------------------

// Pareti fino a x = 4R: h_wall entro 0.3 D, poi crescita fino a h_far a 2.5 D
Field[1] = Distance;
Field[1].CurvesList = {refineCurves[]};
Field[1].Sampling = 300;

Field[2] = Threshold;
Field[2].InField = 1;
Field[2].SizeMin = h_wall;
Field[2].SizeMax = h_far;
Field[2].DistMin = 0.30*D;            // 12 mm
Field[2].DistMax = 2.5*D;             // 100 mm
Field[2].Sigmoid = 1;                 // Transizione morbida a "S"

// Cilindro dopo x = 4R: banda rada, per non lasciare celle da h_far a parete
Field[7] = Distance;
Field[7].CurvesList = {aftCurves[]};
Field[7].Sampling = 300;

Field[8] = Threshold;
Field[8].InField = 7;
Field[8].SizeMin = h_aft;
Field[8].SizeMax = h_far;
Field[8].DistMin = 0.30*D;            // 12 mm
Field[8].DistMax = 2.5*D;             // 100 mm
Field[8].Sigmoid = 1;

// Sopra lo strato limite di calotta e cilindro (fino a 4R): triangoli h_tip per il
// raccordo con l'ultimo strato, poi crescita fino a h_wall a 0.075 D (3 mm) dallo strato
Field[16] = Threshold;
Field[16].InField = 1;
Field[16].SizeMin = h_tip;
// Oltre DistMax un Threshold vale SizeMax ovunque: per non vincolare tutto il
// dominio si cresce fino a h_far, con pendenza tale da arrivare a h_wall a
// 0.075 D dallo strato limite; da li' in poi comanda Field[2] (h_wall).
Field[16].SizeMax = h_far;
Field[16].DistMin = blThickness;
Field[16].DistMax = blThickness + 0.075*D*(h_far - h_tip)/(h_wall - h_tip);

If (geometryConfig != 0)
  // Solo lo spike (punta/aerodome + stelo): h_tip entro 1.5 shaftD, poi crescita fino a h_far a 25 shaftD
  Field[3] = Distance;
  Field[3].CurvesList = {tipCurves[]};
  Field[3].Sampling = 150;

  Field[4] = Threshold;
  Field[4].InField = 3;
  Field[4].SizeMin = h_tip;
  Field[4].SizeMax = h_far;
  Field[4].DistMin = 1.5*shaftD;      // 6 mm
  Field[4].DistMax = 25.00*shaftD;    // 100 mm
  Field[4].Sigmoid = 1;               // Transizione morbida a "S"

  Field[5] = Min;
  Field[5].FieldsList = {2, 4, 8, 16};
Else
  Field[5] = Min;
  Field[5].FieldsList = {2, 8, 16};
EndIf

Background Field = 5;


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
