import sys,time; t0=time.time(); from wear import *
bpy.ops.wm.read_factory_settings(use_empty=True); print({k:v.round(3).tolist() for k,v in J.items()}); print('field',round(time.time()-t0,1))
import wear; df=dhoti(); wear.DH=dhoti(True); kurta(); print('kurta',len(P['kurta'][1]),round(time.time()-t0,1)); k=kfield(); cuffs(); pleat(df); shawl(k); sandals(); small(); buttons(k); print('all',round(time.time()-t0,1)); pickle.dump(P,open('wear.pkl','wb'))

import json; ix=[np.unique([i for f,g in zip(F,G) if g==f'helper-{n}-eye' for i in f]) for n in 'l']; e=V[ix[0]]; json.dump(dict(AN=AN.tolist(),KN=KN.tolist(),HIP=HIP.tolist(),DHEM=wear.DHEM,E=((e.min(0)+e.max(0))/2).tolist(),ER=float(np.ptp(e[:,0])/2)),open('consts.json','w')); print(open('consts.json').read())
