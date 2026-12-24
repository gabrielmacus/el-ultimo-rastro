"""Pone en las hojas del aldeano los lados que no pueden ser espejos, porque lleva la lanza en la mano derecha: E, NW y SW.

    lados.py        después de hojas_del_juego.py, que arma las demás filas

Lee comfy/lado-{camina,corre}-{E,zurdo}/hoja.png, filmadas con hoja.py (`--zurdo` para las dos que se espejan), y los quietos de
comfy/aldeano-vistas-{diestro,zurdo}. Escribe también la máscara y el tranco de esas filas. Después van `pisadas.py` y `tamano.py`.
"""
import re
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

import objetos
import tamano
import zancada

AQUI = Path(__file__).resolve().parent
P, R = AQUI.parents[1] / "modules/tribes/view", AQUI.parent
t = (AQUI / "hojas_del_juego.py").read_text(encoding="utf-8")
exec(t[t.index("def banda"):re.search(r"^m=mascara", t, re.M).start()])   # la misma máscara que las otras filas
FILA={'E':2,'NW':5,'SW':7}; PAR={2:6,5:3,7:1}
def alto(c): return tamano.medir(c,False)[0]
for nombre,carpeta,ach,baja in(('tribesman','camina',1,0),('tribesman_run','corre',160/184,45)):
    h=Image.open(P/f'{nombre}.png').convert('RGBA'); g=lambda r,c:h.crop((c*256,r*256,c*256+256,r*256+256))
    trancos=re.search(r'strides = PackedFloat32Array\((.*)\)',(P/f'{nombre}_sheet.tres').read_text(encoding='utf-8'))[1].split(','); 
    escalas={}
    for v,r in FILA.items():
        d=R/f'lado-{carpeta}-{"E" if v=="E" else "zurdo"}'
        n=Image.open(d/'hoja.png').convert('RGBA'); k0={'E':0,'NW':2,'SW':3}[v]; cs=[n.crop((c*256,k0*256,c*256+256,k0*256+256)) for c in range(10)]
        meta=np.median([alto(g(PAR[r],c)) for c in range(1,11)]); k=meta/np.median([alto(c) for c in cs])
        if abs(k-1)>.015: cs=[tamano.escalar(c,k,(128,228)) for c in cs]
        escalas[v]=k
        # quieto: el dibujo aprobado, parado donde está el de enfrente
        ref=np.asarray(g(PAR[r],0))[...,3]>0; ys=np.nonzero(ref.any(1))[0]
        vista=Image.open(R/('aldeano-vistas-diestro/vista-E.png' if v=='E' else f'aldeano-vistas-zurdo/vista-{"NE" if v=="NW" else "SE"}.png')).convert('RGBA')
        im=objetos.achicar(vista,alto=(np.ptp(ys)+1)*objetos.ESCALA)
        if v!='E': im=im.transpose(Image.FLIP_LEFT_RIGHT)
        q=Image.new('RGBA',(256,256)); q.paste(im,(0,0))
        k2=alto(g(PAR[r],0))/alto(q)*(1.05 if v=='NW' else 1)
        if abs(k2-1)>.01: im=im.resize((round(im.width*k2),round(im.height*k2)),Image.NEAREST)
        a=np.asarray(im)[...,3]>0; b=np.nonzero(a[int(a.shape[0]*.9):].any(0))[0]
        q=Image.new('RGBA',(256,256)); q.paste(im,(round(128-(b.min()+b.max())/2),int(ys.max())+1-im.height))
        for c,x in enumerate([q]+cs): h.paste(x,(c*256,r*256))
        print(nombre,v,'escala',round(k,3),round(k2,3))
    h.save(P/f'{nombre}.png',optimize=True)
    m=Image.open(P/f'{nombre}_mask.png').convert('RGB'); nueva=Image.fromarray(mascara(np.array(h),baja))
    for r in FILA.values(): m.paste(nueva.crop((0,r*256,2816,r*256+256)),(0,r*256))
    m.save(P/f'{nombre}_mask.png',optimize=True)
    # tranco de las filas nuevas
    size=.34 if ach==1 else .391
    A=np.asarray(h)
    for v,r in FILA.items():
        f=r if r<5 else 8-r
        if ach==1:
            fila=[A[r*256:r*256+256,c*256:c*256+256] for c in range(1,11)]
            if r>4: fila=[x[:,::-1] for x in fila]
            p=zancada.retroceso(fila,f,.16); val=p and p*10*size/zancada.POR_METRO[f]
        else: val=zancada.corriendo(R/f'lado-corre-{"E" if v=="E" else "zurdo"}',size)*escalas[v]
        print(' tranco',v,val and round(val,2),'antes',trancos[r])
        if val and .6<val/float(trancos[PAR[r]])<1.4: trancos[r]=f' {val:.2f}'
    f=P/f'{nombre}_sheet.tres'; t2=f.read_text(encoding='utf-8'); f.write_text(re.sub(r'strides = .*','strides = PackedFloat32Array('+', '.join(x.strip() for x in trancos)+')',t2),encoding='utf-8',newline='\n')
