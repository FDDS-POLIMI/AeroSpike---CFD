# Uso: python check_regioni.py flow_A.vtu [flow_B.vtu ...]
# Conta i nodi non fisici (M > M_inf+0.05 oppure entropia < s_inf - 0.01 con M>1) divisi per zona: davanti alla punta, sopra lo stelo, sopra la calotta, a valle.
import sys, numpy as np, vtk
from vtk.util.numpy_support import vtk_to_numpy as v2n
def load(f):
    r=vtk.vtkXMLUnstructuredGridReader(); r.SetFileName(f); r.Update(); g=r.GetOutput(); pd=g.GetPointData()
    d={pd.GetArrayName(i):v2n(pd.GetArray(i)) for i in range(pd.GetNumberOfArrays())}
    X=v2n(g.GetPoints().GetData())*1e3
    return g,d,X
for f in sys.argv[1:]:
    g,d,X=load(f); x,y=X[:,0],X[:,1]
    p,rho,M=d['Pressure'],d['Density'],d['Mach']
    i0=np.argmin((x-x.min())**2+(y-y.max())**2)
    s=np.log(p/p[i0])-1.4*np.log(rho/rho[i0])
    # wall distance proxy: not available -> use region masks
    Minf=6.0 if 'M6' in f else 7.0; bad=(M>Minf+0.05)|((s<-0.01)&(M>1.0))
    # exclude BL: nodes with turbulent visc or near wall: use Eddy_Viscosity? use Mach<6.9 gradient... keep simple: y>0
    print(f"\n{f}: N={len(x)}, Mmax={M.max():.2f}, bad={bad.sum()} (M>Minf+.05:{(M>Minf+0.05).sum()}, s<-0.01:{(s<-0.01).sum()})  x[{x.min():.0f},{x.max():.0f}] y[{y.min():.0f},{y.max():.0f}]")
    regions={'davanti punta (x<-33)':(x<-33),'sopra stelo/separazione (-33<x<0)':(x>=-33)&(x<0),'sopra calotta (0<x<20)':(x>=0)&(x<20),'a valle (x>20)':(x>=20)}
    for k,m in regions.items():
        b=bad&m
        if b.sum():
            print(f"  {k:38s} bad {b.sum():5d}  Mmax {M[b].max():.2f}  s_min {s[b].min():.3f}  p/pinf min {p[b].min()/p[i0]:.2f}  y[{y[b].min():.1f},{y[b].max():.1f}]")
        else: print(f"  {k:38s} bad 0")
