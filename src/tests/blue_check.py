import cv2,sys,glob
def blue(a):
    b,g,r=a[:,:,0].astype(int),a[:,:,1].astype(int),a[:,:,2].astype(int)
    return (b>180)&(r<120)&(g>90)&(g<190)
bad=[];n=0
for f in sorted(glob.glob(sys.argv[1])):
    a=cv2.imread(f)
    c=blue(a[400:425,44:610]).sum(axis=1); t=blue(a[44:70,44:610]).sum(axis=1)
    if t.max()==0 and c.max()==0: continue
    n+=1
    if t.max()<560 or c.max()<560: bad.append((f[-7:-4],int(t.max()),int(c.max())))
print(n,'fotogrammi; righe blu incomplete: %d'%len(bad),bad[:12])
