import cv2,glob,sys
n=int(sys.argv[1]);bad=0
for i in range(n):
    im=cv2.imread(f'src/tests/fl_{i}.png')
    ok=any(im[y,300][0]>200 and im[y,300][2]<120 for y in range(408,424)) and any(im[y,500][0]>200 and im[y,500][2]<120 for y in range(408,424))
    if not ok: bad+=1
print('missing blue frames',bad,'/',n)
