import numpy as np
def anomalies(a, y0, y1, x0, x1, thr=60, minw=60):
    """righe isolate: diverse sia dalla riga sopra che da quella sotto, mentre sopra e sotto sono simili"""
    g=a[:, x0:x1].astype(int)
    out=[]
    for y in range(y0+1,y1-1):
        up=g[y-1]; me=g[y]; dn=g[y+1]
        d_ud=np.abs(up-dn).sum(axis=1); d_um=np.abs(up-me).sum(axis=1); d_md=np.abs(me-dn).sum(axis=1)
        m=(d_ud<30)&(d_um>thr)&(d_md>thr)
        if m.sum()>=minw: out.append((y,int(m.sum())))
    return out
