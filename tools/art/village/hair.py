"""Hair as one even shell, cut cleanly at the hairline."""
from sculpt import *
def hair(F,L,H,S,hc,style,streak):
    """one even shell over the skull, cut cleanly by a smooth face shape so the hairline has a real edge"""
    A=lambda *v:np.array(v)*S
    def skull(p):
        d=ell(p,L(0,.008,.03),A(.083,.095,.097)); return smin(d,ell(p,L(0,-.022,-.045),A(.056,.066,.070)),.05*S)
    def h(p):
        q=(p-H)/S; x,y,z=q[...,0],q[...,1],q[...,2]
        if style=="man":
            face=ell(p,L(0,-.112,-.030),A(.150,.110,.120)); face=smin(face,ell(p,L(0,-.05,-.075),A(.12,.085,.070)),.015*S)
        else: face=ell(p,L(0,-.110,-.020),A(.1635,.114,.114))
        away=st(.004,.030,face/S); top=st(.02,.115,z); a=np.arctan2(x,z+.02)
        if style=="man":
            t=.0060+.0125*top+.0030*st(.02,.09,y); g=np.sin(x*250+34*y+2.2*np.sin(y*46))*.0014*(.35+.65*top); part=.0034*np.exp(-((x+.034-.10*(y+.05))/.0045)**2)*st(.075,.105,z)*(y<.05)
            d=skull(p); d=smin(d,ell(p,L(0,.050,-.028),A(.066,.052,.058)),.03*S)
        else:
            t=.0080+.0050*top+.0030*st(.0,.08,y); g=np.sin(a*46+y*60)*.0013; part=.0048*np.exp(-(x/.0040)**2)*st(.070,.095,z)*st(.075,.045,y)
            d=skull(p); d=smin(d,ell(p,L(0,.055,-.030),A(.072,.058,.070)),.04*S)
        d=d-(t+g*away-part)*S
        d=smax(d,-face,.0042*S)
        d=smax(d,-(y+.90*z+.036)*S/1.345,.006*S)                                                   # nothing under the jaw
        for sx in(-1,1): d=smax(d,-ell(p,L(sx*.093,.006,-.016),A(.026,.027,.040)),.006*S)          # leave the ear free
        return d
    def col(v):
        k=.5+.5*np.sin(v@np.array([300,90,120.])); s=st(.0,.11,(v-H)[:,2]/S); return hc*(1+streak*s*k)[:,None] if streak>0 else mix(hc*.62,hc*1.32,.35+.65*k)
    F.sdf(h,H-S*np.array([.118,.112,.115]),H+S*np.array([.118,.150,.160]),.0023,col,"hair")
