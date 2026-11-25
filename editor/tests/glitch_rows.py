import cv2,re,sys,numpy as np
def load(pat,n,logf,key):
    fr=[];cam=[]
    for l in open(logf):
        m=re.match(key,l)
        if m: cam.append(int(m.group(1)))
    for i in range(n):
        a=cv2.imread(pat%i)
        if a is None: break
        fr.append(a.astype(int))
    return fr,cam
def check(fr,cam,y0=76,y1=400,x0=48,x1=606,scale=2,minw=80):
    res=[]
    for k in range(1,len(fr)-1):
        out=[]
        for y in range(y0,y1):
            ok_any=False; bad=[0,0]
            for j,idx in enumerate((k-1,k+1)):
                dy=(cam[k]-cam[idx])*scale      # riga di k -> riga in idx
                yy=y+dy
                if yy<y0 or yy>=y1: bad[j]=-1; continue
                d=np.abs(fr[k][y,x0:x1]-fr[idx][yy,x0:x1]).sum(axis=1)
                bad[j]=int((d>40).sum())
            if bad[0]>=minw and bad[1]>=minw: out.append((y,bad[0],bad[1]))
        if out: res.append((k,out))
    return res
if __name__=='__main__':
    fr,cam=load('cb_%02d.png',90,'climb18_result.txt',r'cb \d+ camy=(\d+)')
    print(len(fr),len(cam),cam[:5],cam[-3:])
    r=check(fr,cam)
    print(len(r)); print(r[:10])
