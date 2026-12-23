import numpy as np,sys
def L(f):return np.fromfile(f,np.uint8).reshape(-1,8192)
a,b=L(sys.argv[1]),L(sys.argv[2]);n=min(len(a),len(b));d=(a[:n]!=b[:n]);d[:,:0x3C0]=False;d[:,0x1FF9]=False
x=d.any(1);print(sys.argv[3],n,'IDENTIQUE' if not x.any() else 'diverge au tick %d, %d adresses, 1re %s'%(x.argmax(),d.any(0).sum(),hex(0xC000+int(np.where(d[x.argmax()])[0][0]))))
