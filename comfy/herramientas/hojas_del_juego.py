from PIL import Image
import numpy as np, os
from scipy import ndimage as nd
import tramo, cuatro_patas
P=os.path.abspath(os.path.join(os.path.dirname(__file__),'..','..')); R=P+r'\comfy'
def load(f): return np.array(Image.open(R+f).convert('RGBA'))
def cell(h,r,c): return h[r*256:r*256+256,c*256:c*256+256]
def save(a,p):
    os.makedirs(os.path.dirname(P+p),exist_ok=True); Image.fromarray(a).save(P+p,optimize=True); print(p,a.shape,os.path.getsize(P+p))
def feet(c):
    a=c[...,3]>0; b=np.where(a.any(1))[0].max(); xs=np.where(a[b-14:b+1].any(0))[0]; return xs.max()-xs.min()
# explorador: columna 0 quieto
w=load('/caminata-02/hoja.png'); q=load('/direcciones-03/hoja-8-direcciones.png')
idle=np.concatenate([q[:,i*256:i*256+256] for i in range(8)],0)
save(np.concatenate([idle,w],1),r'\modules\actors\view\explorer.png')
# jaguar: quieto = los dibujos de cada vista, apoyados igual que la caminata
j=load('/jaguar-02/hoja.png')
tramo.sin_magenta=lambda c: c   # los dibujos ya vienen recortados
cuatro_patas.ESCALA=1/4         # y miden 1024
quietos={v: cuatro_patas.a_celdas([Image.open(R+f'/jaguar-02-vistas/intermedios/vista-{v}.png').convert('RGBA')],[0],v)[0][0] for v in ('S','SE','E','NE','N')}
for v,o in (('NW','NE'),('W','E'),('SW','SE')): quietos[v]=quietos[o].transpose(Image.FLIP_LEFT_RIGHT)
quieto=np.concatenate([np.array(quietos[v]) for v in ('S','SE','E','NE','N','NW','W','SW')],0)
save(np.concatenate([quieto,j],1),r'\modules\animals\view\jaguar.png')
# aldeano: quieto = el cuadro con los pies más juntos (la lanza cuenta igual en todos)
v=load('/aldeano-02/hoja.png'); cols=[]
for r in range(8):
    hsv=[np.array(Image.fromarray(cell(v,r,c)[...,:3]).convert('HSV')).astype(int) for c in range(10)]
    def leg(c):
        a=cell(v,r,c)[...,3]>0; skin=a&(hsv[c][...,0]<28)&(hsv[c][...,2]>120); skin[:185]=0; xs=np.where(skin.any(0))[0]; return np.percentile(np.where(skin)[1],97)-np.percentile(np.where(skin)[1],3)
    s=[leg(c) for c in range(10)]; k=[4,3,3,3,8,8,8,8][r]; cols.append(k); print(r,k,np.round(s))
out=np.concatenate([np.concatenate([cell(v,r,cols[r]) for r in range(8)],0),load('/aldeano-04/hoja.png')],1)
# de espalda, los del video quedaban a mitad de un paso: van dibujos con los dos pies apoyados
import objetos
def parado(v,ref):
    a=ref[...,3]>0; ys=np.where(a.any(1))[0]; xs=np.where(a.any(0))[0]
    im=objetos.achicar(Image.open(R+f'/aldeano-parado/{v}-4.png').convert('RGBA'),alto=(ys.max()-ys.min()+1)*objetos.ESCALA)
    c=Image.new('RGBA',(256,256)); c.paste(im,((int(xs.min())+int(xs.max())+1-im.width)//2,int(ys.max())+1-im.height)); return c
for r,v in ((3,'NE'),(4,'N')): out[r*256:r*256+256,:256]=np.array(parado(v,cell(out,r,0)))
out[5*256:6*256,:256]=out[3*256:4*256,:256][:,::-1]
save(out,r'\modules\tribes\view\tribesman.png')
# máscara: rojo = tela, verde = plumas
def banda(g,baja):   # la primera fila con un tramo verde largo
    for largo in ((13,) if baja else (17,14,11)):   # si las plumas la tapan un poco, alcanza con menos
        for y in range(20,90+baja):
            d=np.diff(np.r_[0,g[y].astype(int),0]); run=(np.where(d<0)[0]-np.where(d>0)[0])
            if len(run) and run.max()>=largo: return y
def mascara(out,baja=0):   # baja: cuánto más abajo puede estar la cabeza, al correr
    hs=np.array(Image.fromarray(out[...,:3]).convert('HSV')).astype(int); H=hs[...,0]*360/255; S=hs[...,1]/255; V=hs[...,2]/255; A=out[...,3]>0
    green=A&(H>52)&(H<170)&(S>.18)
    cream=A&(H>=36)&(H<=75)&(S>.1)&(S<.62)&(V>.5)
    m=np.zeros(out.shape[:2]+(3,),np.uint8)
    for r in range(8):
      bandas=[banda(green[r*256:r*256+256,c*256:c*256+256],baja) for c in range(11)]
      if baja:   # entre un cuadro y otro la vincha se mueve poco: la que salta, se leyó mal
        v=bandas[1:]; n=len(v); medio=[(v[k-1]+v[(k+1)%n])/2 for k in range(n)]
        bandas=bandas[:1]+[round(m) if abs(b-m)>14 and abs(v[k-1]-v[(k+1)%n])<14 else b for k,(b,m) in enumerate(zip(v,medio))]
      for c in range(11):
        sl=(slice(r*256,r*256+256),slice(c*256,c*256+256)); g=green[sl]; cr=cream[sl].copy(); cr[75+baja:]=0
        lab,n=nd.label(cr,np.ones((3,3)))
        band=bandas[c]
        f=(g|cr); f[band:]=0
        g=g.copy(); g[:band]=0
        near=f.copy(); near[:band-9]=0; near&=green[sl]; f&=~near; g|=near
        def big(x,n):
            lab,k=nd.label(x,np.ones((3,3))); z=nd.sum(x,lab,range(k+1)); return x&(z[lab]>=n)
        g=big(g,60); f=big(f,25)
        cx=np.where(g[band:band+12].any(0))[0]
        if len(cx): f[:,:max(0,cx.min()-14)]=0; f[:,cx.max()+15:]=0
        g=nd.binary_closing(g)&A[sl]&~f
        m[sl][...,0][g]=255; m[sl][...,1][f]=255
    return m
m=mascara(out); save(m,r'\modules\tribes\view\tribesman_mask.png')
def tint(a,m,cl,fe):
    x=a[...,:3]/255.; l=x.max(-1)
    for ch,col,av in((0,cl,.48),(1,fe,.75)):
        k=m[...,ch]>0; x[k]=np.clip(np.array(col)*(l[k]/av)[:,None],0,1)
    return np.dstack([(x*255).astype(np.uint8),a[...,3]])
rows=[]
for cl,fe in(((.36,.66,.3),(.71,1,.48)),((.85,.33,.2),(1,.75,.25)),((.42,.45,.62),(.88,.88,.95))):
    t=tint(out,m,cl,fe); rows.append(np.concatenate([cell(t,r,0)[15:245,70:186] for r in range(8)],1))
rows.append(np.concatenate([cell(np.dstack([m,np.full(m.shape[:2],255,np.uint8)]),r,0)[15:245,70:186] for r in range(8)],1))
im=Image.fromarray(np.concatenate(rows,0)); bg=Image.new('RGBA',im.size,(60,80,60,255)); bg.alpha_composite(im); bg.resize((im.width*2,im.height*2),0).save(R+r'\para-celular\tribus-prueba.png')

# corriendo: la misma columna de quieto, y la zancada medida en los videos
import zancada
CORREN={'actors/view/explorer':('correr-explorador',idle,None,1),'tribes/view/tribesman':('correr-aldeano',out[:,:256],mascara,160/184),'animals/view/jaguar':('correr-jaguar',quieto,None,cuatro_patas.AL_CORRER)}
# el último número: cuánto más chico está en la hoja de correr, para que entre estirado; su `size` lo compensa
for f,(carpeta,q,tenir,achicado) in CORREN.items():
    zancada.anotar(P+'/modules/'+f+'_sheet.tres')
    if not os.path.exists(R+'/'+carpeta+'/hoja.png'): continue
    h=load('/'+carpeta+'/hoja.png')
    if achicado!=1:   # el quieto, igual
        piso=212 if f.endswith('jaguar') else 228
        chico=[Image.fromarray(q[r*256:r*256+256]).resize((round(256*achicado),)*2,Image.NEAREST) for r in range(8)]
        q=np.zeros_like(q); s=chico[0].width; x0,y0=round(128*(1-achicado)),round(piso*(1-achicado))
        for r in range(8): q[r*256+y0:r*256+y0+s,x0:x0+s]=np.array(chico[r])
    h=np.concatenate([q,h],1); save(h,'/modules/'+f+'_run.png')
    if tenir: save(tenir(h,45),'/modules/'+f+'_run_mask.png')
    zancada.anotar(P+'/modules/'+f+'_run_sheet.tres',R+'/'+carpeta)

# cada dirección del mismo tamaño, con su tranco
import tamano
for f in CORREN: tamano.corregir(P+'/modules/'+f+'_sheet.tres')
tamano.controlar()
