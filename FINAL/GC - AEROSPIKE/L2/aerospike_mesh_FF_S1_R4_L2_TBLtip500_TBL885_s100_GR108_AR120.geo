// Spiked blunt body B1 - generato da aerospike_mesh.m
// Refinement level 2: y1 = 7.071e-06 m, NBL = 40, GR = 1.051449, T_BL = 0.000885 m

// Aerodome: NBL = 30, GR = 1.053612, T_BL_tip = 0.0005 m

//---------------------
// Points
//---------------------
Point(1) = {-0.08, 0, 0.0, 0.002085965005};
Point(2) = {-0.04, 0, 0.0, 0.0002828427125};
Point(3) = {-0.035, 0, 0.0, 0.0002828427125};
Point(4) = {-0.035, 0.005, 0.0, 0.0002828427125};
Point(5) = {-0.035, 0.002885, 0.0, 0.0002828427125};
Point(6) = {-0.035, 0.002, 0.0, 0.0002828427125};
Point(7) = {-0.0345, 0.002, 0.0, 0.0002828427125};
Point(8) = {-0.0006847770111, 0.002, 0.0, 0.0002828427125};
Point(9) = {0.0001002512579, 0.002, 0.0, 0.0002828427125};
Point(10) = {0.0001917385577, 0.002762748384, 0.0, 0.0002828427125};
Point(11) = {0.02, 0, 0.0, 0.0002828427125};
Point(12) = {0.02, 0.02, 0.0, 0.0002828427125};
Point(13) = {0.06, 0.02, 0.0, 0.0002828427125};
Point(14) = {-0.0405, 0, 0.0, 0.0002828427125};
Point(15) = {-0.035, 0.0055, 0.0, 0.0002828427125};
Point(16) = {-0.0345, 0.005, 0.0, 0.0002828427125};
Point(17) = {-0.0345, 0.002885, 0.0, 0.0002828427125};
Point(18) = {-0.0006847770111, 0.002885, 0.0, 0.0002828427125};
Point(19) = {0.02, 0.020885, 0.0, 0.0002828427125};
Point(20) = {0.06, 0.020885, 0.0, 0.0002828427125};
Point(21) = {0.06, 0.08, 0.0, 0.002085965005};
Point(22) = {0, 0.08, 0.0, 0.002085965005};
Point(23) = {-0.01759238851, 0.002, 0.0, 0.0002828427125};
Point(24) = {-0.01759238851, 0.002885, 0.0, 0.0002828427125};
Point(25) = {0, 0, 0.0, 0.002085965005};

//---------------------
// Curves
//---------------------
// Sintax: Line(ID) = {Start, End};  Circle(ID) = {Start, Center, End};
Line(1)    = {1, 14};       // asse a monte
Line(2)    = {2, 14};       // asse, lato normale della striscia aerodome (parete -> fuori)
Circle(3)  = {2, 3, 4};     // parete aerodome
Circle(4)  = {14, 3, 15};   // offset aerodome
Line(5)    = {4, 15};       // normale in P4 (verso +y)
Circle(6)  = {15, 4, 16};   // arco del ventaglio
Line(7)    = {4, 16};       // normale in P4 (verso +x)
Line(8)    = {4, 5};        // parete retro
Line(9)    = {16, 17};      // offset retro
Line(10)   = {5, 17};       // normale in B
Line(11)   = {6, 5};        // parete retro dentro il blocco (fine in P5)
Line(12)   = {6, 7};        // parete stelo dentro il blocco (fine in P5)
Line(13)   = {7, 17};       // normale in E
Line(14)   = {7, 23};       // parete stelo, prima meta'
Line(15)   = {17, 24};      // offset stelo, prima meta'
Line(29)   = {23, 8};       // parete stelo, seconda meta'
Line(30)   = {24, 18};      // offset stelo, seconda meta'
Line(31)   = {23, 24};      // normale a meta' stelo
Line(16)   = {8, 18};       // normale in G
Circle(17) = {9, 11, 10};   // parete calotta dentro il blocco (fine in P6)
Line(18)   = {9, 8};        // parete stelo dentro il blocco (fine in P6)
Line(19)   = {10, 18};      // normale in J
Circle(20) = {10, 11, 12};  // parete calotta
Circle(21) = {18, 11, 19};  // offset calotta
Line(22)   = {12, 19};      // normale in P8
Line(23)   = {12, 13};      // parete cilindro
Line(24)   = {19, 20};      // offset cilindro
Line(25)   = {13, 20};      // normale in P9 (outlet)
Line(26)   = {20, 21};      // outlet
Line(27)   = {21, 22};      // farfield (tratto orizzontale)
Circle(28) = {22, 25, 1};   // inlet: arco di raggio Rff centrato in O

//---------------------
// Surfaces
//---------------------
Curve Loop(1) = {3, 5, -4, -2};         // striscia aerodome
Curve Loop(2) = {5, 6, -7};             // fan
Curve Loop(3) = {8, 10, -9, -7};        // striscia retro
Curve Loop(4) = {12, 13, -10, -11};     // blocco d'angolo 1
Curve Loop(5) = {14, 31, -15, -13};     // striscia stelo, prima meta'
Curve Loop(6) = {-18, 17, 19, -16};     // blocco d'angolo 2
Curve Loop(7) = {20, 22, -21, -19};     // striscia calotta
Curve Loop(8) = {23, 25, -24, -22};     // striscia cilindro
Curve Loop(9) = {1, 4, 6, 9, 15, 30, 21, 24, 26, 27, 28};  // zona a triangoli
Curve Loop(10) = {29, 16, -30, -31};    // striscia stelo, seconda meta'
Plane Surface(1) = {1};
Plane Surface(2) = {2};
Plane Surface(3) = {3};
Plane Surface(4) = {4};
Plane Surface(5) = {5};
Plane Surface(6) = {6};
Plane Surface(7) = {7};
Plane Surface(8) = {8};
Plane Surface(9) = {9};
Plane Surface(10) = {10};

//---------------------
// Transfinite (strato limite strutturato)
//---------------------
// Sintax: Transfinite Curve{IDs} = Nodes Using Progression r;  (Nodes = intervalli + 1)
Transfinite Curve{2, 5, 7, 10, 12} = 31 Using Progression 1.053611926;
Transfinite Curve{11, 13, 16, 17, 18, 19, 22, 25, 31} = 41 Using Progression 1.051449064;
Transfinite Curve{3, 4} = 269;
Transfinite Curve{6} = 24;
Transfinite Curve{8, 9} = 67;
Transfinite Curve{14, 15} = 363 Using Progression 1.000387227;
Transfinite Curve{29, 30} = 339 Using Progression 1;
Transfinite Curve{20, 21} = 598 Using Progression 1;
Transfinite Curve{23, 24} = 668 Using Progression 1;
Transfinite Surface{1} = {2, 4, 15, 14};
Transfinite Surface{2} = {4, 15, 16};
Transfinite Surface{3} = {4, 5, 17, 16};
Transfinite Surface{4} = {6, 7, 17, 5};
Transfinite Surface{5} = {7, 23, 24, 17};
Transfinite Surface{10} = {23, 8, 18, 24};
Transfinite Surface{6} = {8, 9, 10, 18};
Transfinite Surface{7} = {10, 12, 19, 18};
Transfinite Surface{8} = {12, 13, 20, 19};
Recombine Surface{1:8, 10};

//---------------------
// Physical groups (marker SU2)
//---------------------
Physical Curve("wall") = {3, 8, 11, 12, 14, 29, 18, 17, 20, 23};
Physical Curve("axis") = {1, 2};
Physical Curve("inlet") = {28};
Physical Curve("farfield") = {27};
Physical Curve("outlet") = {25, 26};
Physical Surface("fluid") = {1:10};

//---------------------
// Zona a triangoli: Distance + Threshold (Lab 06)
//---------------------
Field[1] = Distance;
Field[1].CurvesList = {4, 6, 9, 15, 30, 21, 24};  // bordo esterno delle strisce
Field[1].Sampling = 300;
Field[2] = Threshold;
Field[2].InField = 1;
Field[2].SizeMin = 0.0001414213562;
Field[2].SizeMax = 0.002085965005;
Field[2].DistMin = 0.003;
Field[2].DistMax = 0.058;
Field[102] = Distance;
Field[102].CurvesList = {4};
Field[102].Sampling = 300;
Field[103] = Threshold;
Field[103].InField = 102;
Field[103].SizeMin = 3.223649178e-05;   // = spaziatura dei nodi sul bordo
Field[103].SizeMax = 0.002085965005;
Field[103].DistMin = 0;
Field[103].DistMax = 0.05808821432;   // pendenza kGrow/f
Field[104] = Distance;
Field[104].CurvesList = {6};
Field[104].Sampling = 300;
Field[105] = Threshold;
Field[105].InField = 104;
Field[105].SizeMin = 3.414774623e-05;   // = spaziatura dei nodi sul bordo
Field[105].SizeMax = 0.002085965005;
Field[105].DistMin = 0;
Field[105].DistMax = 0.05803415588;   // pendenza kGrow/f
Field[106] = Distance;
Field[106].CurvesList = {9};
Field[106].Sampling = 300;
Field[107] = Threshold;
Field[107].InField = 106;
Field[107].SizeMin = 3.204545455e-05;   // = spaziatura dei nodi sul bordo
Field[107].SizeMax = 0.002085965005;
Field[107].DistMin = 0;
Field[107].DistMax = 0.05809361767;   // pendenza kGrow/f
Field[108] = Distance;
Field[108].CurvesList = {15};
Field[108].Sampling = 300;
Field[109] = Threshold;
Field[109].InField = 108;
Field[109].SizeMin = 4.351804736e-05;   // = spaziatura dei nodi sul bordo
Field[109].SizeMax = 0.002085965005;
Field[109].DistMin = 0;
Field[109].DistMax = 0.05776912374;   // pendenza kGrow/f
Field[110] = Distance;
Field[110].CurvesList = {30};
Field[110].Sampling = 300;
Field[111] = Threshold;
Field[111].InField = 110;
Field[111].SizeMin = 5.002251921e-05;   // = spaziatura dei nodi sul bordo
Field[111].SizeMax = 0.002085965005;
Field[111].DistMin = 0;
Field[111].DistMax = 0.0575851495;   // pendenza kGrow/f
Field[112] = Distance;
Field[112].CurvesList = {21};
Field[112].Sampling = 300;
Field[113] = Threshold;
Field[113].InField = 112;
Field[113].SizeMin = 5.010356174e-05;   // = spaziatura dei nodi sul bordo
Field[113].SizeMax = 0.002085965005;
Field[113].DistMin = 0;
Field[113].DistMax = 0.05758285727;   // pendenza kGrow/f
Field[114] = Distance;
Field[114].CurvesList = {24};
Field[114].Sampling = 300;
Field[115] = Threshold;
Field[115].InField = 114;
Field[115].SizeMin = 5.997001499e-05;   // = spaziatura dei nodi sul bordo
Field[115].SizeMax = 0.002085965005;
Field[115].DistMin = 0;
Field[115].DistMax = 0.05730379183;   // pendenza kGrow/f
// Punta raffinata: sTip = 0.07071 mm fino a 3.5 mm dal bordo della striscia, poi pendenza 0.07071
Field[20] = Distance;
Field[20].CurvesList = {4, 6};   // bordo esterno striscia aerodome + ventaglio
Field[20].Sampling = 500;
Field[21] = Threshold;
Field[21].InField = 20;
Field[21].SizeMin = 7.071067812e-05;
Field[21].SizeMax = 0.0001414213562;
Field[21].DistMin = 0.0035;
Field[21].DistMax = 0.0045;
Field[21].StopAtDistMax = 1;   // oltre DistMax il campo non agisce (resta la legge globale)
Field[30] = Min;
Field[30].FieldsList = {2, 103, 105, 107, 109, 111, 113, 115, 21};
Background Field = 30;
Mesh.MeshSizeExtendFromBoundary = 0;
Mesh.Algorithm = 6;
Mesh.MeshSizeFromCurvature = 0;
