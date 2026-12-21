# Perde Perde: enstrüman modelleri (Blender bpy, betikle üretilen özgün modeller)
# Kullanım: bvenv/bin/python build.py <çıkış_klasörü> [enstrüman_id ...]
import bpy, math, json, sys, os
from mathutils import Vector, Matrix

OUT = sys.argv[1] if len(sys.argv) > 1 else 'out'
SECIM = sys.argv[2:]
os.makedirs(OUT, exist_ok=True)

# ---------------------------------------------------------------- nota adları
R17 = [1, 18/17, 12/11, 9/8, 81/68, 27/22, 81/64, 4/3, 24/17, 16/11, 3/2, 27/17, 18/11, 27/16, 16/9, 32/17, 64/33, 2]
UST = [2*R17[i] for i in [1, 2, 3, 4, 6, 7]]
def tura(p):
    return R17[p] if p <= 17 else UST[p-18]
AD24 = [['Do',''],['Do','yarım diyez'],['Do','diyez'],['Re','yarım bemol'],['Re',''],['Re','yarım diyez'],['Mi','bemol'],['Mi','yarım bemol'],['Mi',''],['Fa','yarım bemol'],['Fa',''],['Fa','yarım diyez'],['Fa','diyez'],['Sol','yarım bemol'],['Sol',''],['Sol','yarım diyez'],['Sol','diyez'],['La','yarım bemol'],['La',''],['La','yarım diyez'],['Si','bemol'],['Si','yarım bemol'],['Si',''],['Do','yarım bemol']]
C4 = 261.6256
def isim(hz):
    c = 1200*math.log2(hz/C4)
    i = round(c/50) % 24
    okt = 4 + math.floor((round(c/50))/24)
    return {'ad': AD24[i][0], 'ek': AD24[i][1], 'koma': i % 2 == 1, 'oktav': okt}

def r5(v):
    return round(v, 5)
def gl(v):  # Blender (Z yukarı) -> glTF (Y yukarı)
    return [r5(v[0]), r5(v[2]), r5(-v[1])]

# ---------------------------------------------------------------- malzemeler
MATS = {}
def mat(name, color, rough=0.55, metal=0.0, spec=0.5):
    if name in MATS:
        return MATS[name]
    m = bpy.data.materials.new(name)
    try:
        m.use_nodes = True
    except Exception:
        pass
    nt = m.node_tree
    p = nt.nodes.get('Principled BSDF')
    if p is None:
        p = nt.nodes.new('ShaderNodeBsdfPrincipled')
        o = nt.nodes.get('Material Output') or nt.nodes.new('ShaderNodeOutputMaterial')
        nt.links.new(p.outputs[0], o.inputs[0])
    p.inputs['Base Color'].default_value = (*color, 1)
    p.inputs['Roughness'].default_value = rough
    p.inputs['Metallic'].default_value = metal
    m.diffuse_color = (*color, 1)
    MATS[name] = m
    return m

def hexc(h):
    h = h.lstrip('#')
    s = [int(h[i:i+2], 16)/255 for i in (0, 2, 4)]
    return tuple((c/12.92) if c <= 0.04045 else ((c+0.055)/1.055)**2.4 for c in s)

# ---------------------------------------------------------------- geometri
class Parca:
    """Tek bir Blender nesnesi olacak geometri (birden fazla malzeme)."""
    def __init__(self, ad):
        self.ad = ad; self.v = []; self.f = []; self.fm = []; self.fs = []; self.mats = []
    def mi(self, m):
        if m not in self.mats:
            self.mats.append(m)
        return self.mats.index(m)
    def add(self, verts, faces, m, smooth=False, M=None):
        b = len(self.v)
        for v in verts:
            v = Vector(v)
            if M is not None:
                v = M @ v
            self.v.append(tuple(v))
        idx = self.mi(m)
        for f in faces:
            self.f.append([b+i for i in f]); self.fm.append(idx); self.fs.append(smooth)
    def yap(self, koleksiyon):
        if not self.f:
            return None
        me = bpy.data.meshes.new(self.ad)
        me.from_pydata(self.v, [], self.f)
        me.update()
        for m in self.mats:
            me.materials.append(m)
        for i, p in enumerate(me.polygons):
            p.material_index = self.fm[i]; p.use_smooth = self.fs[i]
        ob = bpy.data.objects.new(self.ad, me)
        koleksiyon.objects.link(ob)
        return ob

def basis(w):
    w = Vector(w).normalized()
    a = Vector((1, 0, 0)) if abs(w.x) < 0.9 else Vector((0, 1, 0))
    u = (a - w*a.dot(w)).normalized()
    v = w.cross(u)
    return u, v, w

def silindir(P, p0, p1, r0, m, n=12, r1=None, caps=True, smooth=True):
    r1 = r0 if r1 is None else r1
    p0 = Vector(p0); p1 = Vector(p1)
    u, v, w = basis(p1-p0)
    vs = []
    for k in range(n):
        a = 2*math.pi*k/n
        d = u*math.cos(a)+v*math.sin(a)
        vs.append(p0+d*r0)
    for k in range(n):
        a = 2*math.pi*k/n
        d = u*math.cos(a)+v*math.sin(a)
        vs.append(p1+d*r1)
    fs = [[k, (k+1) % n, n+(k+1) % n, n+k] for k in range(n)]
    P.add(vs, fs, m, smooth)
    if caps:
        P.add(vs[n:], [list(range(n))], m, False)
        P.add(vs[:n], [list(range(n))[::-1]], m, False)

def kutu(P, merkez, boyut, m, M=None):
    cx, cy, cz = merkez; sx, sy, sz = [b/2 for b in boyut]
    vs = [(cx+dx*sx, cy+dy*sy, cz+dz*sz) for dz in (-1, 1) for dy in (-1, 1) for dx in (-1, 1)]
    if M is not None:
        c = Vector(merkez)
        vs = [tuple(c + M @ (Vector(p)-c)) for p in vs]
    fs = [[0, 2, 3, 1], [4, 5, 7, 6], [0, 1, 5, 4], [2, 6, 7, 3], [0, 4, 6, 2], [1, 3, 7, 5]]
    P.add(vs, fs, m, False)

def kure(P, merkez, rad, m, n=16, M=None):
    c = Vector(merkez); vs = []
    nl = n//2
    for i in range(nl+1):
        th = math.pi*i/nl
        for j in range(n):
            ph = 2*math.pi*j/n
            d = Vector((math.sin(th)*math.cos(ph)*rad[0], math.sin(th)*math.sin(ph)*rad[1], math.cos(th)*rad[2]))
            if M is not None:
                d = M @ d
            vs.append(c+d)
    fs = []
    for i in range(nl):
        for j in range(n):
            a = i*n+j; b = i*n+(j+1) % n; cc = (i+1)*n+(j+1) % n; d = (i+1)*n+j
            fs.append([a, d, cc, b])
    P.add(vs, fs, m, True)

def disk(P, merkez, normal, r, m, n=32, halka=None):
    c = Vector(merkez); u, v, w = basis(normal)
    if halka is None:
        vs = [c+(u*math.cos(2*math.pi*k/n)+v*math.sin(2*math.pi*k/n))*r for k in range(n)]
        P.add(vs, [list(range(n))], m, False)
    else:
        r0 = halka
        vs = [c+(u*math.cos(2*math.pi*k/n)+v*math.sin(2*math.pi*k/n))*r for k in range(n)]
        vs += [c+(u*math.cos(2*math.pi*k/n)+v*math.sin(2*math.pi*k/n))*r0 for k in range(n)]
        fs = [[k, (k+1) % n, n+(k+1) % n, n+k] for k in range(n)]
        P.add(vs, fs, m, False)

def elips_disk(P, merkez, rx, ry, m, z=0.0, n=28, M=None):
    c = Vector(merkez)
    vs = []
    for k in range(n):
        a = 2*math.pi*k/n
        d = Vector((math.cos(a)*rx, math.sin(a)*ry, z))
        if M is not None:
            d = M @ d
        vs.append(c+d)
    P.add(vs, [list(range(n))], m, False)

def loft(P, y0, y1, wf, df, m_govde, m_ust, n_ist=56, nseg=28, us=2.0, z0=0.0, dilim=None, ust=True, kapak=True):
    """Kâse/gövde: y boyunca kesitler. Üst yüz z0'da düz, alt yarı süperelips."""
    hal = []
    for i in range(n_ist):
        t = i/(n_ist-1); y = y0+(y1-y0)*t
        w = max(wf(t), 1e-4); d = max(df(t), 1e-4)
        hal.append([(w*math.copysign(abs(math.cos(math.pi*k/nseg))**(2/us), math.cos(math.pi*k/nseg)), y,
                     z0-d*abs(math.sin(math.pi*k/nseg))**(2/us)) for k in range(nseg+1)])
    mats = dilim or [m_govde]
    for k in range(nseg):
        mm = mats[(k*len(mats)*0+k) % len(mats)] if dilim else m_govde
        vs = []; fs = []
        for i in range(n_ist):
            vs += [hal[i][k], hal[i][k+1]]
        for i in range(n_ist-1):
            a = 2*i
            fs.append([a, a+1, a+3, a+2])
        P.add(vs, fs, mm, True)
    if ust:
        vs = []; fs = []
        for i in range(n_ist):
            vs += [hal[i][0], hal[i][nseg]]
        for i in range(n_ist-1):
            a = 2*i
            fs.append([a, a+2, a+3, a+1])
        P.add(vs, fs, m_ust, False)
    if kapak:
        P.add(hal[0], [list(range(nseg+1))[::-1]], m_govde, False)
        P.add(hal[-1], [list(range(nseg+1))], m_govde, False)

def prizma(P, taban, z0, z1, m_yan, m_ust, m_alt=None):
    n = len(taban)
    vs = [(x, y, z0) for x, y in taban] + [(x, y, z1) for x, y in taban]
    P.add(vs[n:], [list(range(n))], m_ust, False)
    P.add(vs[:n], [list(range(n))[::-1]], m_alt or m_yan, False)
    for k in range(n):
        q = [vs[k], vs[(k+1) % n], vs[n+(k+1) % n], vs[n+k]]
        P.add(q, [[0, 1, 2, 3]], m_yan, False)

def lerp(a, b, t):
    return Vector(a)+(Vector(b)-Vector(a))*t

# ---------------------------------------------------------------- telli sap (bağlama, cura, ud)
def telli(cfg):
    """Ortak: gövde (kâse), sap, kafa, teller, perdeler. Teller +Y yönünde köprüden eşiğe."""
    parts = {k: Parca(k) for k in ['govde', 'sap', 'kafa', 'perdeler', 'teller', 'burgular', 'esikler']}
    L = cfg['mensur']; yb = cfg['kopru_y']; yn = yb+L
    BL = cfg['govde_boy']
    m = cfg['mat']
    # gövde
    loft(parts['govde'], 0.0, BL, cfg['wf'], cfg['df'], m['kase'], m['kapak'], us=cfg.get('us', 2.0),
         dilim=m.get('dilim'))
    # sap
    nt = cfg['sap_ust_z']
    sy0 = BL - cfg.get('sap_bindirme', 0.04)
    hw0, hw1 = cfg['sap_gen0'], cfg['sap_gen1']
    sap_hw = lambda y: hw0 + (hw1-hw0)*(y-sy0)/(yn-sy0)
    loft(parts['sap'], sy0, yn, lambda t: hw0+(hw1-hw0)*t, lambda t: cfg['sap_derin'], m['sap'], m.get('klavye', m['sap']),
         n_ist=12, nseg=16, us=2.2, z0=nt)
    if cfg.get('klavye_govde'):  # ud: klavye gövdeye uzanır
        ky0 = cfg['klavye_govde']
        prizma(parts['sap'], [(-hw0, ky0), (hw0, ky0), (hw0, sy0+0.03), (-hw0, sy0+0.03)], 0.0, nt-0.0003, m['klavye'], m['klavye'])
    # eşik (sap üstü)
    kutu(parts['esikler'], (0, yn+0.003, nt+0.003), (hw1*2+0.002, 0.006, 0.006), m['kemik'])
    # dersler: tel düzeni
    kurslar = cfg['kurslar']; nk = len(kurslar)
    Wn, Wb = cfg['tel_gen_esik'], cfg['tel_gen_kopru']
    zn, zb = nt+0.0065, cfg['kopru_h']+0.001
    cx = lambda i, W: (i-(nk-1)/2)*W/max(nk-1, 1) * (-1 if cfg.get('ters') else 1)
    # köprü
    kutu(parts['esikler'], (0, yb, cfg['kopru_h']/2), (cfg['kopru_gen'], cfg.get('kopru_derinlik', 0.01), cfg['kopru_h']), m['kopru'])
    teller_meta = []
    toplam = sum(k['tel'] for k in kurslar)
    for i, k in enumerate(kurslar):
        c_n = Vector((cx(i, Wn), yn, zn)); c_b = Vector((cx(i, Wb), yb, zb))
        for s in range(k['tel']):
            off = (s-(k['tel']-1)/2)
            pn = c_n+Vector((off*0.0021, 0, 0)); pb = c_b+Vector((off*0.0026, 0, 0))
            r = k.get('kalinlik', 0.0005)*(1.25 if (k['tel'] > 1 and s == k['tel']-1 and k.get('burgulu')) else 1)
            silindir(parts['teller'], pb, pn, r, m['tel'] if not k.get('sarili') else m['sarili'], n=6, caps=False)
            # eşikten burguya
            silindir(parts['teller'], pn, pn+Vector((0, 0.03, -0.004)), r, m['tel'], n=6, caps=False)
            if cfg.get('kuyruk_y') is not None:
                pt = Vector((pb.x*0.6, cfg['kuyruk_y'], 0.006))
                silindir(parts['teller'], pt, pb, r, m['tel'], n=6, caps=False)
        # notalar
        notalar = []
        sist = cfg['sistem']
        for p in range(cfg['maxp']+1):
            if sist.startswith('tura'):
                oran = tura(p); f = 1-1/oran
                if cfg.get('perdeli') and p > 0:
                    fp = 1-1/tura(p-1)
                    fn = f - min(0.008, (f-fp)*0.38)
                else:
                    fn = f
            else:
                oran = 2**(p/12); f = 1-1/oran
                fp = 1-1/2**((p-1)/12) if p > 0 else 0
                fn = f-(f-fp)*0.3 if p > 0 else 0
            hz = k['hz']*oran
            nm = isim(hz)
            pos = lerp(c_n, c_b, fn); pos.z += 0.0015
            d = {'perde': p, 'ad': nm['ad'], 'ek': nm['ek'], 'koma': nm['koma'], 'oktav': nm['oktav'], 'hz': round(hz, 2),
                 'oran': round(oran, 6), 'konum': gl(pos), 't': round(fn, 5)}
            if cfg.get('perdeli') and p > 0:
                d['perde_konumu'] = gl(lerp(c_n, c_b, f))
            notalar.append(d)
        teller_meta.append({'ad': k['ad'], 'akort': isim(k['hz'])['ad'], 'hz': k['hz'], 'tel_sayisi': k['tel'],
                            'esik': gl(c_n), 'kopru': gl(c_b), 'notalar': notalar})
    # perdeler (bağlı perde: iki ince sargı)
    if cfg.get('perdeli'):
        for p in range(1, cfg['maxp']+1):
            if cfg['sistem'].startswith('tura'):
                f = 1-1/tura(p)
            else:
                f = 1-2**(-p/12)
            y = yn - f*L
            hw = sap_hw(y)+0.0012
            if cfg.get('perde_tel'):  # gitar: metal perde teli
                silindir(parts['perdeler'], (-hw, y, nt), (hw, y, nt), 0.0011, m['perde'], n=8)
            else:
                for dy in (-0.0011, 0.0011):
                    silindir(parts['perdeler'], (-hw, y+dy, nt+0.0003), (hw, y+dy, nt+0.0003), 0.0007, m['perde'], n=6)
    cfg['kafa'](parts, cfg, yn, nt, toplam)
    if cfg.get('ekle'):
        cfg['ekle'](parts, cfg)
    return parts, teller_meta

# ---------------------------------------------------------------- kafa türleri
def saz_kafasi(parts, cfg, yn, nt, toplam):
    m = cfg['mat']; boy = cfg['kafa_boy']; hw = cfg['sap_gen1']*1.05
    ang = math.radians(cfg.get('kafa_aci', 4))
    R = Matrix.Rotation(-ang, 3, 'X')
    o = Vector((0, yn, nt))
    def K(v):
        return o + R @ Vector(v)
    taban = [(-hw, 0), (hw, 0), (hw*1.1, boy), (-hw*1.1, boy)]
    vs = []
    for z in (-0.028, 0.0):
        vs += [K((x, y, z)) for x, y in taban]
    fs = [[0, 3, 2, 1], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]
    parts['kafa'].add(vs, fs, m['sap'], False)
    for i in range(toplam):
        y = 0.022 + i*(boy-0.035)/max(toplam-1, 1)
        s = 1 if i % 2 == 0 else -1
        a = K((s*hw*1.0, y, -0.014)); b = K((s*(hw+0.055), y, -0.014))
        silindir(parts['burgular'], K((-s*(hw+0.006), y, -0.014)), b, 0.0045, m['burgu'], n=10, r1=0.0055)
        kure(parts['burgular'], b+Vector((s*0.012, 0, 0)), (0.014, 0.004, 0.012), m['burgu'], n=12)

def ud_kafasi(parts, cfg, yn, nt, toplam):
    m = cfg['mat']; boy = cfg['kafa_boy']; ang = math.radians(cfg.get('kafa_aci', 55))
    R = Matrix.Rotation(-ang, 3, 'X')
    o = Vector((0, yn, nt))
    def K(v):
        return o + R @ Vector(v)
    w0, w1 = 0.024, 0.017
    vs = []
    for z in (-0.04, 0.0):
        vs += [K((x, y, z)) for x, y in [(-w0, 0), (w0, 0), (w1, boy), (-w1, boy)]]
    fs = [[0, 3, 2, 1], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]
    parts['kafa'].add(vs, fs, m['kafa'], False)
    yan = (toplam+1)//2
    for i in range(toplam):
        s = 1 if i < yan else -1; j = i if i < yan else i-yan
        y = 0.03+j*(boy-0.05)/max(yan-1, 1)
        w = w0+(w1-w0)*y/boy
        b = K((s*(w+0.05), y, -0.02))
        silindir(parts['burgular'], K((-s*(w+0.004), y, -0.02)), b, 0.0042, m['burgu'], n=10, r1=0.005)
        kure(parts['burgular'], b+Vector((s*0.011, 0, 0)), (0.013, 0.0045, 0.011), m['burgu'], n=12)

# ---------------------------------------------------------------- enstrümanlar
def M_ortak():
    return {'tel': mat('tel_celik', hexc('#d9d6cf'), 0.25, 1.0), 'sarili': mat('tel_sarili', hexc('#b98a4a'), 0.3, 1.0),
            'kemik': mat('kemik', hexc('#efe3c6'), 0.4), 'perde': mat('perde_bag', hexc('#efe0bd'), 0.5)}

def baglama_benzeri(id_, ad, olcek, kurslar, maxp, aciklama):
    m = M_ortak()
    m.update({'kase': mat('dut_koyu', hexc('#5a2c14'), 0.45), 'dilim': [mat('dut_koyu', hexc('#5a2c14'), 0.45), mat('dut_acik', hexc('#7d4520'), 0.45)],
              'kapak': mat('ladin_kapak', hexc('#d9b77e'), 0.5), 'sap': mat('ceviz_sap', hexc('#7b4322'), 0.68),
              'kopru': mat('kemik', hexc('#efe3c6'), 0.4), 'burgu': mat('burgu', hexc('#3a1c0b'), 0.5),
              'ses': mat('ses_deligi', hexc('#120604'), 0.9)})
    s = olcek
    BL = 0.43*s; W = 0.135*s; D = 0.17*s
    def wf(t):
        u = t**0.78
        return max(W*math.sin(math.pi*min(u, 0.999))**0.62, 0.024*s if t > 0.9 else 0) if t > 0.004 else 0.004
    def df(t):
        u = t**0.78
        return max(D*math.sin(math.pi*min(u, 0.999))**0.75, 0.02*s)
    def ekle(parts, cfg):
        for dx, dy in [(-0.03, 0.78), (0.03, 0.78), (0, 0.86)]:
            disk(parts['govde'], (dx*s, BL*dy, 0.0006), (0, 0, 1), 0.0045*s, m['ses'], n=16)
        kutu(parts['esikler'], (0, 0.006*s, 0.004), (0.02*s, 0.012, 0.008), m['kopru'])
    cfg = dict(mensur=0.96*s, kopru_y=0.075*s, govde_boy=BL, wf=wf, df=df, sap_ust_z=0.004, sap_gen0=0.024*max(s, 0.8),
               sap_gen1=0.0195*max(s, 0.8), sap_derin=0.024*max(s, 0.75), kurslar=kurslar, tel_gen_esik=0.026*max(s, 0.8),
               tel_gen_kopru=0.036*max(s, 0.8), kopru_h=0.011, kopru_gen=0.05*max(s, 0.8), sistem='tura17', perdeli=True,
               maxp=maxp, kafa=saz_kafasi, kafa_boy=0.17*max(s, 0.7), kuyruk_y=0.006*s, mat=m, ekle=ekle, ters=True)
    parts, teller = telli(cfg)
    return parts, {'id': id_, 'ad': ad, 'aciklama': aciklama, 'perde_sistemi': 'tura17 (bir oktavda 17 perde, Yalçın Tura oranları; web şablonuyla aynı)',
                   'perdeli': True, 'max_perde': maxp, 'mensur_m': r5(cfg['mensur']), 'teller': teller}

def baglama():
    k = [{'ad': 'Alt', 'hz': 220.0, 'tel': 2}, {'ad': 'Orta', 'hz': 196.0, 'tel': 2}, {'ad': 'Üst', 'hz': 146.83, 'tel': 3, 'burgulu': True}]
    return baglama_benzeri('baglama', 'Bağlama (uzun sap)', 1.0, k, 23,
                           'Uzun saplı bağlama, bağlama düzeni (Alt La, Orta Sol, Üst Re). 7 tel, 23 bağlı perde. Web şablonundaki sapla aynı perde dizilimi.')

def cura():
    k = [{'ad': 'Alt', 'hz': 440.0, 'tel': 2}, {'ad': 'Orta', 'hz': 392.0, 'tel': 2}, {'ad': 'Üst', 'hz': 293.66, 'tel': 2}]
    return baglama_benzeri('cura', 'Cura', 0.58, k, 17,
                           'Bağlama ailesinin en küçüğü. Bağlama düzeni, bir oktav tiz (Alt La, Orta Sol, Üst Re). 6 tel, 17 perde.')

def ud():
    m = M_ortak()
    m.update({'kase': mat('ud_akcaagac', hexc('#c99b62'), 0.4), 'dilim': [mat('ud_akcaagac', hexc('#c99b62'), 0.4), mat('ud_gulagaci', hexc('#4a2410'), 0.4)],
              'kapak': mat('ladin_kapak', hexc('#d9b77e'), 0.5), 'sap': mat('ud_sap', hexc('#3b1f10'), 0.45), 'klavye': mat('abanoz', hexc('#16100c'), 0.35),
              'kopru': mat('ud_kopru', hexc('#2a160a'), 0.45), 'kafa': mat('ud_sap', hexc('#3b1f10'), 0.45), 'burgu': mat('burgu', hexc('#3a1c0b'), 0.5),
              'ses': mat('ses_deligi', hexc('#120604'), 0.9), 'altin': mat('kakma_altin', hexc('#c9a050'), 0.35, 0.6),
              'mizrap': mat('mizraplik', hexc('#1c120c'), 0.35)})
    BL = 0.50; W = 0.178; D = 0.185
    def wf(t):
        u = t**0.92
        return max(W*math.sin(math.pi*min(u, 0.999))**0.5, 0.03 if t > 0.9 else 0) if t > 0.003 else 0.004
    def df(t):
        u = t**0.92
        return max(D*math.sin(math.pi*min(u, 0.999))**0.6, 0.02)
    def ekle(parts, cfg):
        P = parts['govde']
        for (x, y, r) in [(0, 0.34, 0.034), (-0.075, 0.24, 0.018), (0.075, 0.24, 0.018)]:
            disk(P, (x, y, 0.0006), (0, 0, 1), r, m['ses'], n=32)
            disk(P, (x, y, 0.0008), (0, 0, 1), r+0.008, m['altin'], n=32, halka=r)
        elips_disk(P, (0, 0.152, 0.0007), 0.055, 0.02, m['mizrap'], n=32)
    k = [{'ad': '6. kurs (kaba)', 'hz': 110.0, 'tel': 1, 'sarili': True, 'kalinlik': 0.0007},
         {'ad': '5. kurs', 'hz': 123.47, 'tel': 2, 'sarili': True, 'kalinlik': 0.0006},
         {'ad': '4. kurs', 'hz': 164.81, 'tel': 2, 'sarili': True},
         {'ad': '3. kurs', 'hz': 220.0, 'tel': 2},
         {'ad': '2. kurs', 'hz': 293.66, 'tel': 2},
         {'ad': '1. kurs', 'hz': 392.0, 'tel': 2}]
    cfg = dict(mensur=0.60, kopru_y=0.095, govde_boy=BL, wf=wf, df=df, sap_ust_z=0.006, sap_gen0=0.03, sap_gen1=0.024,
               sap_derin=0.03, sap_bindirme=0.03, klavye_govde=0.40, kurslar=k, tel_gen_esik=0.038, tel_gen_kopru=0.075,
               kopru_h=0.009, kopru_gen=0.17, kopru_derinlik=0.022, sistem='tura17', perdeli=False, maxp=17,
               kafa=ud_kafasi, kafa_boy=0.2, kafa_aci=55, kuyruk_y=None, mat=m, ekle=ekle, ters=True)
    parts, teller = telli(cfg)
    return parts, {'id': 'ud', 'ad': 'Ud', 'aciklama': 'Perdesiz ud, 11 tel (5 çift + 1 tek kaba tel). Varsayılan akort yazılışla La-Si-Mi-La-Re-Sol (kalından inceye). Nota konumları parmağın basacağı nokta.',
                   'perde_sistemi': 'perdesiz; konumlar tura17 oranlarıyla hesaplandı', 'perdeli': False, 'max_perde': 17,
                   'mensur_m': 0.6, 'teller': teller}

def gitar():
    m = M_ortak()
    m.update({'kase': mat('gitar_yan', hexc('#5b2a14'), 0.35), 'kapak': mat('sedir_kapak', hexc('#c9935a'), 0.35),
              'sap': mat('gitar_sap', hexc('#8a5a32'), 0.45), 'klavye': mat('abanoz', hexc('#16100c'), 0.35),
              'kopru': mat('gitar_kopru', hexc('#2b160b'), 0.4), 'kafa': mat('gitar_kafa', hexc('#3a1d0e'), 0.7),
              'burgu': mat('burgu_metal', hexc('#c8b27a'), 0.3, 1.0), 'ses': mat('ses_deligi', hexc('#120604'), 0.9),
              'perde': mat('perde_metal', hexc('#cfcac0'), 0.25, 1.0), 'kakma': mat('kakma_rozet', hexc('#2e5a4e'), 0.4)})
    BL = 0.485
    def bump(t, c, r, a):
        q = 1-((t-c)/r)**2
        return a*math.sqrt(q) if q > 0 else 0
    def wf(t):
        a = bump(t, 0.29, 0.292, 0.183); b = bump(t, 0.75, 0.27, 0.142); c = bump(t, 0.52, 0.30, 0.122)
        k = 70.0
        return max(math.log(math.exp(k*a)+math.exp(k*b)+math.exp(k*c))/k - math.log(3)/k, 0.004)
    df = lambda t: 0.095
    def ekle(parts, cfg):
        P = parts['govde']
        disk(P, (0, 0.335, 0.0006), (0, 0, 1), 0.043, m['ses'], n=40)
        disk(P, (0, 0.335, 0.0008), (0, 0, 1), 0.058, m['kakma'], n=40, halka=0.049)
        # klavye: abanoz, perde 19'a kadar gövde üstünde
        nt = cfg['sap_ust_z']
        kutu(parts["sap"], (0, 0.425, nt/2+0.0005), (0.062, 0.09, nt+0.001), m["klavye"])
    k = [{'ad': '6. tel', 'hz': 82.41, 'tel': 1, 'sarili': True, 'kalinlik': 0.00055},
         {'ad': '5. tel', 'hz': 110.0, 'tel': 1, 'sarili': True, 'kalinlik': 0.0005},
         {'ad': '4. tel', 'hz': 146.83, 'tel': 1, 'sarili': True, 'kalinlik': 0.00045},
         {'ad': '3. tel', 'hz': 196.0, 'tel': 1, 'kalinlik': 0.0005},
         {'ad': '2. tel', 'hz': 246.94, 'tel': 1, 'kalinlik': 0.00043},
         {'ad': '1. tel', 'hz': 329.63, 'tel': 1, 'kalinlik': 0.00037}]
    for kk in k:
        if not kk.get('sarili'):
            pass
    cfg = dict(mensur=0.65, kopru_y=BL-0.325-0.005, govde_boy=BL, wf=wf, df=df, us=9.0, sap_ust_z=0.007, sap_gen0=0.031,
               sap_gen1=0.026, sap_derin=0.022, sap_bindirme=0.02, kurslar=k, tel_gen_esik=0.043, tel_gen_kopru=0.058,
               kopru_h=0.011, kopru_gen=0.18, kopru_derinlik=0.028, sistem='12ses', perdeli=True, perde_tel=True, maxp=19,
               kafa=gitar_kafasi, kafa_boy=0.19, kafa_aci=12, kuyruk_y=None, mat=m, ekle=ekle, ters=True)
    m['tel'] = mat('tel_naylon', hexc('#f2eee2'), 0.3)
    parts, teller = telli(cfg)
    return parts, {'id': 'gitar', 'ad': 'Klasik gitar', 'aciklama': 'Naylon telli klasik gitar, standart akort (Mi La Re Sol Si Mi), 19 perde, eşit tamperaman.',
                   'perde_sistemi': '12ses (eşit tamperaman)', 'perdeli': True, 'max_perde': 19, 'mensur_m': 0.65, 'teller': teller}

def gitar_kafasi(parts, cfg, yn, nt, toplam):
    m = cfg['mat']; boy = cfg['kafa_boy']; ang = math.radians(cfg.get('kafa_aci', 12))
    R = Matrix.Rotation(-ang, 3, 'X'); o = Vector((0, yn, nt))
    K = lambda v: o + R @ Vector(v)
    vs = []
    shape = [(-0.027, 0), (0.027, 0), (0.037, boy*0.92), (0.022, boy), (-0.022, boy), (-0.037, boy*0.92)]
    for z in (-0.02, 0.0):
        vs += [K((x, y, z)) for x, y in shape]
    n = len(shape)
    fs = [list(range(n))[::-1], [n+i for i in range(n)]] + [[i, (i+1) % n, n+(i+1) % n, n+i] for i in range(n)]
    parts['kafa'].add(vs, fs, m['kafa'], False)
    for i in range(3):
        y = 0.05+i*0.035
        for s in (1, -1):
            silindir(parts['burgular'], K((-s*0.03, y, -0.01)), K((s*0.06, y, -0.01)), 0.003, m['burgu'], n=8)
            kure(parts['burgular'], K((s*0.07, y, -0.01)), (0.009, 0.006, 0.004), mat('burgu_dugme', hexc('#efe3c6'), 0.4), n=12)

def kemence():
    m = M_ortak()
    m.update({'kase': mat('kemence_govde', hexc('#6b3418'), 0.4), 'kapak': mat('kemence_kapak', hexc('#9a5a2e'), 0.4),
              'sap': mat('kemence_govde', hexc('#6b3418'), 0.4), 'kopru': mat('kemik', hexc('#efe3c6'), 0.4),
              'burgu': mat('burgu', hexc('#3a1c0b'), 0.5), 'ses': mat('ses_deligi', hexc('#120604'), 0.9),
              'yay': mat('yay_cubuk', hexc('#4a2a14'), 0.4), 'kil': mat('yay_kili', hexc('#efe8d8'), 0.6)})
    m['tel'] = mat('tel_celik', hexc('#d9d6cf'), 0.25, 1.0)
    BL = 0.30
    def wf(t):
        if t < 0.03:
            return 0.03+t*1.0
        return 0.026 + 0.026*math.sin(math.pi*min(t*1.05, 1))**0.8 * (1-0.35*t)
    df = lambda t: 0.042 - 0.008*t
    def kafa(parts, cfg, yn, nt, toplam):
        # damla biçimli kafa, burgular önden arkaya
        P = parts['kafa']
        loft(P, yn-0.005, yn+0.085, lambda t: 0.018+0.012*math.sin(math.pi*min(t*1.1, 1))**0.7, lambda t: 0.024,
             m['sap'], m['sap'], n_ist=16, nseg=14, us=2.5, z0=nt)
        for i, (x, y) in enumerate([(-0.012, 0.03), (0.012, 0.03), (0, 0.06)]):
            c = Vector((x, yn+y, nt))
            silindir(parts['burgular'], c+Vector((0, 0, 0.035)), c+Vector((0, 0, -0.03)), 0.004, m['burgu'], n=10, r1=0.0032)
            kure(parts['burgular'], c+Vector((0, 0, 0.045)), (0.011, 0.004, 0.012), m['burgu'], n=12)
    def ekle(parts, cfg):
        P = parts['govde']
        for s in (1, -1):
            elips_disk(P, (s*0.024, 0.115, 0.0006), 0.0035, 0.028, m['ses'], n=20)
        kutu(parts['esikler'], (0, 0.008, 0.004), (0.022, 0.012, 0.008), m['kopru'])
        # yay: gövdenin yanında
        Y = parts.setdefault('yay', Parca('yay'))
        a = Vector((0.13, -0.02, 0.02)); b = Vector((0.13, 0.52, 0.02))
        pts = [lerp(a, b, i/12)+Vector((0.012*math.sin(math.pi*i/12), 0, 0)) for i in range(13)]
        for i in range(12):
            silindir(Y, pts[i], pts[i+1], 0.0045, m['yay'], n=8, caps=(i in (0, 11)))
        silindir(Y, pts[1]+Vector((-0.016, 0, 0)), pts[11]+Vector((-0.012, 0, 0)), 0.0016, m['kil'], n=6)
        kutu(Y, tuple(pts[1]+Vector((-0.008, 0, 0))), (0.018, 0.025, 0.012), m['yay'])
    k = [{'ad': 'Kalın tel', 'hz': 246.94, 'tel': 1, 'kalinlik': 0.0006},
         {'ad': 'Orta tel', 'hz': 329.63, 'tel': 1},
         {'ad': 'İnce tel', 'hz': 440.0, 'tel': 1, 'kalinlik': 0.00045}]
    cfg = dict(mensur=0.31, kopru_y=0.115, govde_boy=BL, wf=wf, df=df, us=4.0, sap_ust_z=0.004, sap_gen0=0.022,
               sap_gen1=0.017, sap_derin=0.022, sap_bindirme=0.03, kurslar=k, tel_gen_esik=0.016, tel_gen_kopru=0.022,
               kopru_h=0.018, kopru_gen=0.032, kopru_derinlik=0.006, sistem='tura17', perdeli=False, maxp=17,
               kafa=kafa, kuyruk_y=0.006, mat=m, ekle=ekle, ters=True)
    parts, teller = telli(cfg)
    return parts, {'id': 'kemence', 'ad': 'Karadeniz kemençesi', 'aciklama': 'Üç telli, yayla çalınan perdesiz Karadeniz kemençesi; teller dörtlü aralıkla Si-Mi-La. Yay ayrı nesne.',
                   'perde_sistemi': 'perdesiz; konumlar tura17 oranlarıyla hesaplandı', 'perdeli': False, 'max_perde': 17,
                   'mensur_m': 0.31, 'teller': teller}

def kanun():
    m = {'cerceve': mat('kanun_cerceve', hexc('#4a230f'), 0.4), 'kapak': mat('kanun_kapak', hexc('#c99a62'), 0.45),
         'deri': mat('kanun_deri', hexc('#eadcbc'), 0.7), 'kopru': mat('ud_kopru', hexc('#2a160a'), 0.45),
         'tel': mat('tel_naylon', hexc('#f2eee2'), 0.3), 'mandal': mat('mandal', hexc('#d6c7a8'), 0.4, 0.3),
         'burgu': mat('burgu', hexc('#3a1c0b'), 0.5), 'ses': mat('ses_deligi', hexc('#120604'), 0.9),
         'altin': mat('kakma_altin', hexc('#c9a050'), 0.35, 0.6), 'kemik': mat('kemik', hexc('#efe3c6'), 0.4)}
    parts = {k: Parca(k) for k in ['govde', 'deri', 'kopru', 'teller', 'mandallar', 'burgular']}
    YW = 0.38; XR = 0.47
    xl = lambda y: -0.50 + 0.28*(y/YW)
    prizma(parts['govde'], [(xl(0), 0), (XR, 0), (XR, YW), (xl(YW), YW)], -0.05, 0.0, m['cerceve'], m['kapak'], m['cerceve'])
    kutu(parts['deri'], (0.385, YW/2, 0.0007), (0.15, YW-0.03, 0.0014), m['deri'])
    for x in (0.34, 0.385, 0.43):
        kutu(parts['deri'], (x, YW/2, 0.0016), (0.003, YW-0.03, 0.0006), m['cerceve'])
    for (x, y, r) in [(-0.02, 0.20, 0.035), (-0.2, 0.13, 0.022), (0.16, 0.27, 0.022)]:
        disk(parts['govde'], (x, y, 0.0006), (0, 0, 1), r, m['ses'], n=32)
        disk(parts['govde'], (x, y, 0.0008), (0, 0, 1), r+0.007, m['altin'], n=32, halka=r)
    xb = 0.375; zb = 0.016
    kutu(parts['kopru'], (xb, YW/2, zb-0.002), (0.009, YW-0.04, 0.004), m['kopru'])
    for y in [0.04, 0.12, 0.2, 0.28, 0.34]:
        kutu(parts['kopru'], (xb, y, 0.0075), (0.007, 0.012, 0.013), m['kopru'])
    # sol eşik çubuğu (eğik)
    off_e = 0.075
    a = Vector((xl(0.015)+off_e, 0.015, 0.006)); b = Vector((xl(YW-0.015)+off_e, YW-0.015, 0.006))
    silindir(parts['kopru'], a, b, 0.005, m['kemik'], n=10)
    nk = 26
    teller = []
    pitches = []
    nat = [0, 2, 3, 5, 7, 8, 10]  # La'dan doğal diziler (La Si Do Re Mi Fa Sol)
    for i in range(nk):
        o, d = divmod(i, 7)
        pitches.append(110.0*2**((12*o+nat[d])/12))
    for i in range(nk):
        y = 0.035 + i*(0.31/(nk-1))
        xe = xl(y)+off_e
        pe = Vector((xe, y, 0.011)); pb = Vector((xb, y, zb)); pk = Vector((XR-0.006, y, 0.004))
        for s in range(3):
            dy = (s-1)*0.0024
            r = 0.0006 - 0.00025*i/nk
            silindir(parts['teller'], pk+Vector((0, dy, 0)), pb+Vector((0, dy, 0)), r, m['tel'], n=6, caps=False)
            silindir(parts['teller'], pb+Vector((0, dy, 0)), pe+Vector((0, dy, 0)), r, m['tel'], n=6, caps=False)
            pg = Vector((xl(y)+0.03+s*0.012, y+dy*0.5, 0))
            silindir(parts['teller'], pe+Vector((0, dy, 0)), pg+Vector((0, 0, 0.012)), r, m['tel'], n=6, caps=False)
            silindir(parts['burgular'], pg+Vector((0, 0, -0.002)), pg+Vector((0, 0, 0.02)), 0.0028, m['burgu'], n=8)
        for j in range(3):  # mandallar
            kutu(parts['mandallar'], (xe+0.012+j*0.009, y, 0.0035), (0.006, 0.006, 0.003), m['mandal'])
        hz = pitches[i]; nm = isim(hz)
        nota_pt = Vector((0.30, y, zb-0.0025+0.0015))
        teller.append({'ad': f'{i+1}. kurs', 'akort': nm['ad'], 'hz': round(hz, 2), 'tel_sayisi': 3,
                       'esik': gl(pe), 'kopru': gl(pb),
                       'notalar': [{'perde': 0, 'ad': nm['ad'], 'ek': '', 'koma': False, 'oktav': nm['oktav'], 'hz': round(hz, 2),
                                    'oran': 1.0, 'konum': gl(nota_pt), 't': r5((xb-0.30)/(xb-xe))}]})
    # ayaklar
    for (x, y) in [(xl(0)+0.06, 0.03), (XR-0.04, 0.03), (xl(YW)+0.06, YW-0.03), (XR-0.04, YW-0.03)]:
        silindir(parts['govde'], (x, y, -0.05), (x, y, -0.058), 0.012, m['cerceve'], n=12)
    return parts, {'id': 'kanun', 'ad': 'Kanun', 'aciklama': '26 kurs, her kurs 3 tel. Teller sağdaki deri köprüden soldaki eğik eşiğe uzanır. Kalın teller çalana yakın taraftadır. Akort mandallar düz konumdayken doğal dizi (La\'dan); koma için mandal değerleri uygulamada ayrıca verilmeli.',
                   'perde_sistemi': 'kurs başına tek ses; konum = mızrapla vurulan nokta', 'perdeli': False, 'max_perde': 0,
                   'teller': teller}

def ney():
    m = {'kamis': mat('ney_kamis', hexc('#c8a466'), 0.45), 'bogum': mat('ney_bogum', hexc('#9a7440'), 0.5),
         'baspare': mat('ney_baspare', hexc('#1d1512'), 0.3), 'metal': mat('parazvane', hexc('#c0b28a'), 0.3, 1.0),
         'delik': mat('ses_deligi', hexc('#120604'), 0.9)}
    parts = {k: Parca(k) for k in ['kamis', 'baspare', 'parazvane', 'delikler']}
    Lk = 0.78
    rr = lambda y: 0.0118 - 0.0016*y/Lk
    silindir(parts['kamis'], (0, 0, 0), (0, Lk, 0), rr(0), m['kamis'], n=24, r1=rr(Lk))
    for k in range(1, 8):
        y = k*Lk/8 + (0.004 if k % 2 else -0.004)
        silindir(parts['kamis'], (0, y-0.003, 0), (0, y+0.003, 0), rr(y)+0.0007, m['bogum'], n=24)
    silindir(parts['baspare'], (0, Lk-0.005, 0), (0, Lk+0.035, 0), rr(Lk)+0.0006, m['baspare'], n=24, r1=rr(Lk)+0.0028)
    silindir(parts['parazvane'], (0, Lk-0.02, 0), (0, Lk-0.004, 0), rr(Lk)+0.0009, m['metal'], n=24)
    silindir(parts['parazvane'], (0, -0.002, 0), (0, 0.014, 0), rr(0)+0.0009, m['metal'], n=24)
    # delikler: 6 önde (3+3), 1 arkada (başparmak). Yerler yaklaşık.
    on = [0.140, 0.170, 0.200, 0.265, 0.295, 0.325]
    delikler = []
    for i, y in enumerate(on):
        p = Vector((0, y, rr(y)+0.0003))
        disk(parts['delikler'], p, (0, 0, 1), 0.0042, m['delik'], n=16)
        delikler.append({'ad': f'{i+1}. ön delik (alttan)', 'konum': gl(p), 'yuz': 'on'})
    a = math.radians(-200)
    ya = 0.365
    p = Vector((math.sin(a)*(rr(ya)+0.0003), ya, math.cos(a)*(rr(ya)+0.0003)))
    disk(parts['delikler'], p, (math.sin(a), 0, math.cos(a)), 0.0042, m['delik'], n=16)
    delikler.append({'ad': 'Başparmak deliği (arka)', 'konum': gl(p), 'yuz': 'arka'})
    return parts, {'id': 'ney', 'ad': 'Ney (Mansur boyu)', 'aciklama': 'Yaklaşık 78 cm Mansur ney: 6 ön delik (3+3), arkada 1 başparmak deliği, başpare ve parazvaneler. Delik yerleri yaklaşık; nota-parmak eşlemesi bir neyzenle doğrulanmalı.',
                   'perde_sistemi': 'delik', 'perdeli': False, 'max_perde': 0, 'delikler': delikler, 'teller': [],
                   'not': 'Nota için hangi deliklerin açık olduğunu gösteren parmak tablosu henüz yok.'}

ENSTRUMANLAR = {'baglama': baglama, 'cura': cura, 'ud': ud, 'gitar': gitar, 'kemence': kemence, 'kanun': kanun, 'ney': ney}

# ---------------------------------------------------------------- sahne, render, dışa aktarım
def sifirla():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS.clear()

def render_ayar(objs, yol, yon):
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    sc.cycles.samples = 64
    try:
        sc.cycles.use_denoising = True
    except Exception:
        pass
    sc.render.resolution_x = 1080; sc.render.resolution_y = 1080
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = 'PNG'
    sc.render.image_settings.color_mode = 'RGBA'
    try:
        sc.view_settings.view_transform = 'AgX'
    except Exception:
        pass
    w = bpy.data.worlds.new('dunya'); sc.world = w
    try:
        w.use_nodes = True
    except Exception:
        pass
    bg = w.node_tree.nodes.get('Background')
    if bg:
        bg.inputs[0].default_value = (0.55, 0.45, 0.38, 1); bg.inputs[1].default_value = 0.25
    pts = []
    for o in objs:
        pts += [o.matrix_world @ Vector(c) for c in o.bound_box]
    mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    c = (mn+mx)/2; size = (mx-mn).length
    d = Vector(yon).normalized()
    cam_d = bpy.data.cameras.new('kamera'); cam_d.type = 'ORTHO'
    cam = bpy.data.objects.new('kamera', cam_d); sc.collection.objects.link(cam)
    cam.location = c + d*size*2
    cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
    bpy.context.view_layer.update()
    inv = cam.matrix_world.inverted()
    loc = [inv @ p for p in [Vector((x, y, z)) for x in (mn.x, mx.x) for y in (mn.y, mx.y) for z in (mn.z, mx.z)]]
    ex = max(max(abs(p.x) for p in loc), max(abs(p.y) for p in loc))
    cam_d.ortho_scale = ex*2*1.08
    cam_d.clip_end = size*10
    sc.camera = cam
    def isik(ad, konum, guc, boy):
        l = bpy.data.lights.new(ad, 'AREA'); l.energy = guc; l.size = boy
        o = bpy.data.objects.new(ad, l); sc.collection.objects.link(o)
        o.location = c + Vector(konum)*size
        o.rotation_euler = (c-o.location).to_track_quat('-Z', 'Y').to_euler()
    s2 = size*size
    isik('ana', (0.8, -0.9, 1.4), 60*s2, size*0.8)
    isik('dolgu', (-1.2, -0.3, 0.8), 18*s2, size)
    isik('arka', (-0.3, 1.3, 0.9), 35*s2, size*0.6)
    sc.render.filepath = yol
    bpy.ops.render.render(write_still=True)

def calistir(id_):
    sifirla()
    parts, meta = ENSTRUMANLAR[id_]()
    col = bpy.context.scene.collection
    kok = bpy.data.objects.new(id_, None); col.objects.link(kok)
    objs = []
    for ad, P in parts.items():
        ob = P.yap(col)
        if ob:
            ob.name = f'{id_}_{ad}'; ob.parent = kok; objs.append(ob)
    bpy.context.view_layer.update()
    tris = sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in objs)
    glb = os.path.join(OUT, f'{id_}.glb')
    bpy.ops.export_scene.gltf(filepath=glb, export_format='GLB', use_selection=False, export_apply=True,
                              export_yup=True, export_cameras=False, export_lights=False)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(os.path.join(OUT, f'{id_}.blend')), compress=True)
    yon = {'kanun': (0.15, -0.9, 1.0), 'ney': (0.9, -0.35, 0.9)}.get(id_, (0.55, -0.6, 1.0))
    render_ayar(objs, os.path.abspath(os.path.join(OUT, f'{id_}.png')), yon)
    meta.update({'dosya': f'{id_}.glb', 'onizleme': f'{id_}.png', 'blend': f'{id_}.blend', 'ucgen': tris,
                 'nesneler': [o.name for o in objs]})
    return meta

if __name__ == '__main__':
    ids = SECIM or list(ENSTRUMANLAR)
    tum = {}
    mf = os.path.join(OUT, 'enstrumanlar.json')
    if os.path.exists(mf):
        tum = {e['id']: e for e in json.load(open(mf))['enstrumanlar']}
    for i in ids:
        print('>>', i, flush=True)
        tum[i] = calistir(i)
    sira = [k for k in ENSTRUMANLAR if k in tum]
    man = {'surum': 1, 'birim': 'metre',
           'eksen': 'glTF Y yukarı. Tellerin üst yüzü +Y yönüne bakar. Telli sazlarda teller köprüden (+Z) eşiğe (-Z) uzanır; kanunda teller X ekseni boyuncadır.',
           'konum_aciklama': 'konum = model uzayında [x, y, z], notanın parmakla basıldığı ya da vurulduğu nokta (tel üstünde). t = eşikten köprüye doğru tel boyunun oranı.',
           'enstrumanlar': [tum[k] for k in sira]}
    json.dump(man, open(mf, 'w'), ensure_ascii=False, indent=1)
    print('bitti', flush=True)
