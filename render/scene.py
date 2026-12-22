"""Draait in Blender: bouwt het uitgelezen dorp op met echte sparren, kamers achter de ramen en sneeuw, en rekent het door.

blender -b --factory-startup -P render/scene.py -- <thema> <map> [--stand N] [--maat 1920] [--stralen 256] [--draden N]
Uitkomst in <map>: <thema>_<stand>_<groep>.exr (licht per groep), _basis.exr (kleur van het oppervlak) en _diepte.exr.
"""
import argparse
import json
import math
import random
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.kdtree import KDTree

REPO = Path(__file__).resolve().parent.parent
POLY = REPO / "gereedschap" / "polyhaven"
TEX = REPO / "godot3d" / "texturen"
GROEPEN = ["maan", "ramen", "lantaarns", "lampjes"]
NAAR_B = np.array([[1, 0, 0, 0], [0, 0, -1, 0], [0, 1, 0, 0], [0, 0, 0, 1]], float)      # Godot (y omhoog) naar Blender (z omhoog)

p = argparse.ArgumentParser()
p.add_argument("thema")
p.add_argument("map")
p.add_argument("--stand", type=int, default=1)
p.add_argument("--maat", type=int, default=1920)
p.add_argument("--stralen", type=int, default=256)
p.add_argument("--draden", type=int, default=24)
p.add_argument("--raak", default="")
p.add_argument("--uitsnede", default="", help="x0,y0,x1,y1 van 0 tot 1, voor een snelle blik op een stukje")
p.add_argument("--bewaar", action="store_true")
A = p.parse_args(sys.argv[sys.argv.index("--") + 1:])
MAP = Path(A.map).resolve()
D = json.loads((MAP / f"{A.thema}.json").read_text())
BIN = (MAP / f"{A.thema}.bin").read_bytes()
rng = np.random.default_rng(7)
random.seed(7)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
laag = bpy.context.view_layer


def mat4(l):
    m = np.eye(4)
    m[:3, :4] = np.array(l, float).reshape(3, 4)
    return m


def voeg_toe(ob, groep=None):
    scene.collection.objects.link(ob)
    if groep:
        ob.lightgroup = groep
    return ob


# --- materialen ---------------------------------------------------------------------------------

class Knopen:
    """Klein hulpje om shaders op te schrijven."""

    def __init__(self, naam):
        self.m = bpy.data.materials.new(naam)
        self.m.use_nodes = True
        self.t = self.m.node_tree
        self.t.nodes.clear()
        self.uit = self.t.nodes.new("ShaderNodeOutputMaterial")

    def n(self, soort, _uit=0, **k):
        n = self.t.nodes.new("ShaderNode" + soort)
        for a, w in k.items():
            if a.startswith("i_"):
                s = n.inputs[int(a[2:])] if a[2:].isdigit() else n.inputs[a[2:].replace("_", " ")]
                self.zet(s, w)
            else:
                setattr(n, a, w)
        return n.outputs[_uit]

    def zet(self, s, w):
        if isinstance(w, bpy.types.NodeSocket):
            self.t.links.new(w, s)
        elif isinstance(w, (tuple, list)) and len(w) == 3 and s.type == "RGBA":
            s.default_value = (*w, 1)
        else:
            s.default_value = w

    def reken(self, wat, a, b=0.0, c=0.0, klem=False):
        return self.n("Math", operation=wat, use_clamp=klem, i_0=a, i_1=b, i_2=c)

    def glad(self, x, a, b):
        return self.n("MapRange", interpolation_type="SMOOTHSTEP", i_Value=x, i_1=a, i_2=b, i_3=0.0, i_4=1.0)

    def meng(self, f, a, b, soort="MIX"):
        n = self.t.nodes.new("ShaderNodeMix")
        n.data_type = "RGBA"
        n.blend_type = soort
        self.zet(n.inputs[0], f)
        self.zet(n.inputs[6], a)
        self.zet(n.inputs[7], b)
        return n.outputs[2]

    def ruis(self, schaal, detail=3.0, ruw=0.5, waar=None):
        waar = waar or self.n("NewGeometry")
        return self.n("TexNoise", i_Vector=waar, i_Scale=schaal, i_Detail=detail, i_Roughness=ruw)

    def foto(self, pad, uv, kleur=False):
        b = bpy.data.images.load(str(pad), check_existing=True)
        b.colorspace_settings.name = "sRGB" if kleur else "Non-Color"
        n = self.t.nodes.new("ShaderNodeTexImage")
        n.image = b
        self.zet(n.inputs[0], uv)
        return n.outputs[0]

    def klaar(self, bsdf, hoogte=None):
        self.t.links.new(bsdf, self.uit.inputs[0])
        return self.m


SNEEUWKLEUR = (0.84, 0.88, 0.94)
FOTO = {0: (0, 1.6), 1: (1, 2.7), 2: (2, 1.5), 3: (3, 2.2), 4: (4, 2.6), 11: (8, 1.1), 9: (7, 0.42)}


def attribuut(k, naam, uit=0):
    return k.n("Attribute", attribute_name=naam, _uit=uit)


def sneeuwlaag(k, onder_kleur, onder_ruw, grens=0.5, overal=False):
    """Mengt sneeuw over alles wat omhoog kijkt, met een grillige rand."""
    geo = k.t.nodes.new("ShaderNodeNewGeometry")
    z = k.n("SeparateXYZ", _uit=2, i_0=geo.outputs["Normal"])
    r = k.reken("SUBTRACT", k.ruis(2.4, 4), 0.5)
    r2 = k.reken("SUBTRACT", k.ruis(11.0, 2), 0.5)
    s = k.reken("ADD", k.reken("ADD", z, k.reken("MULTIPLY", r, 0.7)), k.reken("MULTIPLY", r2, 0.35))
    f = k.glad(s, grens - 0.05, grens + 0.06)
    if not overal:
        f = k.reken("MULTIPLY", f, attribuut(k, "sneeuw", 2))
    return k.meng(f, onder_kleur, SNEEUWKLEUR), k.n("Mix", i_0=f, i_2=onder_ruw, i_3=0.75), f


def maak_materiaal(soort):
    k = Knopen(f"soort{soort}")
    kleur = attribuut(k, "kleur")
    geo = k.t.nodes.new("ShaderNodeNewGeometry")
    plek = geo.outputs["Position"]
    if soort == 5:
        return k.klaar(k.n("Emission", i_Color=kleur, i_Strength=1.7))
    if soort == 6:
        bult = k.reken("ADD", k.reken("MULTIPLY", k.ruis(3.5, 5, 0.55, plek), 0.10), k.reken("MULTIPLY", k.ruis(26.0, 3, 0.6, plek), 0.012))
        n = k.n("Bump", i_Strength=0.75, i_Distance=1.0, i_Height=bult)
        tint = k.meng(k.ruis(1.3, 3, 0.5, plek), (0.80, 0.85, 0.93), (0.90, 0.92, 0.96))
        return k.klaar(k.n("BsdfPrincipled", i_Base_Color=tint, i_Roughness=0.72, i_Normal=n, i_Sheen_Weight=0.15,
                           i_Subsurface_Weight=0.25, i_Subsurface_Scale=0.06, i_Subsurface_Radius=(0.6, 0.8, 1.0)))
    uv = k.n("UVMap", uv_map="uv")
    vlek = k.ruis(0.55, 4, 0.55, plek)
    fijn = k.ruis(6.0, 3, 0.55, plek)
    ruw, metaal, normaal = 0.85, 0.0, None
    if soort in FOTO:
        nr, meter = FOTO[soort]
        u = k.n("Mapping", i_Vector=uv, i_Scale=(1 / meter,) * 3)
        f = k.meng(1.0, k.foto(TEX / f"{nr}_kleur.jpg", u, True), (4.0, 4.0, 4.0), "MULTIPLY")
        det = k.t.nodes.new("ShaderNodeSeparateColor")
        k.zet(det.inputs[0], k.foto(TEX / f"{nr}_detail.jpg", u))
        nk = k.n("CombineColor", i_0=det.outputs[0], i_1=det.outputs[1], i_2=1.0)
        normaal = k.n("NormalMap", uv_map="uv", i_Color=nk, i_Strength={1: 1.6, 3: 1.6, 4: 1.5, 2: 1.3}.get(soort, 0.8))
        ruw = det.outputs[2]
        grijs = k.n("RGBToBW", i_0=f)
        if soort in (3, 11):
            f = k.meng(0.6, grijs, f)
        kleur = k.meng(1.0, kleur, f, "MULTIPLY")
        if soort == 1:                                          # steen voor steen een andere tint, en kalk
            cel = k.t.nodes.new("ShaderNodeTexBrick")
            k.zet(cel.inputs["Vector"], uv)
            for a, w in (("Scale", 1.0), ("Brick Width", 0.225), ("Row Height", 0.0755), ("Mortar Size", 0.0)):
                k.zet(cel.inputs[a], w)
            k.zet(cel.inputs["Color1"], (0.55, 0.52, 0.52))
            k.zet(cel.inputs["Color2"], (1.35, 1.28, 1.15))
            kleur = k.meng(0.65, kleur, cel.outputs[0], "MULTIPLY")
            kalk = k.reken("MULTIPLY", k.glad(vlek, 0.52, 0.75), 0.45)
            kleur = k.meng(kalk, kleur, k.meng(0.5, k.n("RGBToBW", i_0=kleur), (0.42, 0.38, 0.33)))
        if soort == 0:
            kleur = k.meng(1.0, kleur, k.n("MapRange", i_Value=vlek, i_1=0.2, i_2=0.8, i_3=0.72, i_4=1.15), "MULTIPLY")
    elif soort == 7:
        ruw, metaal = 0.42, 0.6
    elif soort == 12:                                           # rots
        normaal = k.n("Bump", i_Strength=1.0, i_Distance=1.0, i_Height=k.ruis(0.9, 9, 0.62, plek))
        kleur = k.meng(1.0, kleur, k.n("MapRange", i_Value=k.ruis(0.5, 7, 0.6, plek), i_1=0.25, i_2=0.75, i_3=0.45, i_4=1.6), "MULTIPLY")
    if soort in (0, 1, 2):                                      # nat en vuil onderaan, strepen onder de goten
        hoog = k.n("SeparateXYZ", _uit=2, i_0=plek)
        voet = k.n("MapRange", i_Value=k.reken("ADD", hoog, vlek), i_1=0.1, i_2=1.6, i_3=0.50, i_4=1.0)
        kleur = k.meng(1.0, kleur, voet, "MULTIPLY")
        streep = k.n("TexNoise", i_Vector=k.n("Mapping", i_Vector=plek, i_Scale=(3.0, 3.0, 0.3)), i_Scale=1.0, i_Detail=3.0)
        kleur = k.meng(1.0, kleur, k.n("MapRange", i_Value=streep, i_1=0.3, i_2=0.7, i_3=0.74, i_4=1.12), "MULTIPLY")
    if soort in (0, 2, 7):                                      # afgesleten randen en vlekken
        kleur = k.meng(1.0, kleur, k.n("MapRange", i_Value=fijn, i_1=0.25, i_2=0.75, i_3=0.82, i_4=1.12), "MULTIPLY")
    if soort == 12:
        kleur, ruw, f = sneeuwlaag(k, k.meng(1.0, kleur, (0.45, 0.45, 0.5), "MULTIPLY"), ruw, 0.60, True)
    else:
        kleur, ruw, f = sneeuwlaag(k, kleur, ruw, 0.86 if soort == 4 else 0.62)
    kw = {"i_Normal": normaal} if normaal else {}
    return k.klaar(k.n("BsdfPrincipled", i_Base_Color=kleur, i_Roughness=ruw, i_Metallic=metaal, **kw))


_mats = {}


def materiaal(soort):
    if soort not in _mats:
        _mats[soort] = maak_materiaal(soort)
    return _mats[soort]


def verf(naam, kleur, ruw=0.6, **k):
    if naam not in bpy.data.materials:
        s = Knopen(naam)
        s.klaar(s.n("BsdfPrincipled", i_Base_Color=kleur, i_Roughness=ruw, **k))
    return bpy.data.materials[naam]


def gloei(naam, kleur, sterkte):
    if naam not in bpy.data.materials:
        s = Knopen(naam)
        s.klaar(s.n("Emission", i_Color=kleur, i_Strength=sterkte))
    return bpy.data.materials[naam]


# --- vormen -------------------------------------------------------------------------------------

def vorm(nr):
    i = D["vormen"][nr]
    b, n = i["begin"], i["punten"]
    v = np.frombuffer(BIN, np.float32, n * 3, b).reshape(-1, 3)
    nn = np.frombuffer(BIN, np.float32, n * 3, b + n * 12).reshape(-1, 3)
    idx = np.frombuffer(BIN, np.int32, i["indexen"], b + n * 24).reshape(-1, 3)[:, ::-1]
    kl = uv2 = None
    if i["kleur"]:
        q = b + n * 24 + i["indexen"] * 4
        kl = np.frombuffer(BIN, np.float32, n * 4, q).reshape(-1, 4)
        uv2 = np.frombuffer(BIN, np.float32, n * 2, q + n * 16).reshape(-1, 2)
    return v, nn, idx, kl, uv2


def maak_mesh(naam, v, vlakken, glad_=False):
    m = bpy.data.meshes.new(naam)
    m.from_pydata([tuple(q) for q in v], [], [tuple(f) for f in vlakken])
    if glad_:
        m.polygons.foreach_set("use_smooth", np.ones(len(m.polygons), bool))
    return m


def driehoeken(naam, v, idx):
    m = bpy.data.meshes.new(naam)
    m.vertices.add(len(v))
    m.vertices.foreach_set("co", np.asarray(v, np.float32).ravel())
    m.loops.add(len(idx) * 3)
    m.loops.foreach_set("vertex_index", np.asarray(idx, np.int32).ravel())
    m.polygons.add(len(idx))
    m.polygons.foreach_set("loop_start", np.arange(0, len(idx) * 3, 3, dtype=np.int32))
    m.update(calc_edges=True)
    return m


def snij(tri, vlakken):
    """Driehoek min een bolle balk; vlakken: (normaal naar buiten, afstand). Geeft de veelhoeken die overblijven (barycentrisch)."""
    over, rest = [], np.hstack([tri, np.eye(3)])
    for n, d in vlakken:
        s = rest[:, :3] @ n - d
        if (s >= -1e-6).all():
            over.append(rest)
            return over
        if (s <= 1e-6).all():
            continue
        binnen, buiten = [], []
        for i in range(len(rest)):
            a, b, sa, sb = rest[i], rest[(i + 1) % len(rest)], s[i], s[(i + 1) % len(rest)]
            (buiten if sa > 0 else binnen).append(a)
            if sa * sb < 0:
                m = a + (b - a) * sa / (sa - sb)
                binnen.append(m)
                buiten.append(m)
        if len(buiten) >= 3:
            over.append(np.array(buiten))
        if len(binnen) < 3:
            return over
        rest = np.array(binnen)
    return over


def omtrek_raam(r):
    m = mat4(r["xf"])
    mw, mh = np.linalg.norm(m[:3, 0]), np.linalg.norm(m[:3, 1])
    draai = m.copy()
    draai[:3, 0] /= mw
    draai[:3, 1] /= mh
    if r["vorm"] < 0:
        o = np.array([[-mw / 2, -mh / 2], [mw / 2, -mh / 2], [mw / 2, mh / 2], [-mw / 2, mh / 2]])
    else:
        v = vorm(int(r["vorm"]))[0][:, :2]
        v = np.unique(np.round(v, 4), axis=0) * [mw, mh]
        c = v.mean(0)
        o = v[np.argsort(np.arctan2(v[:, 1] - c[1], v[:, 0] - c[0]))]
    return draai, o, mw, mh


RAMEN = [(r, *omtrek_raam(r)) for r in D["ramen"]]


def gebouw(g, nr):
    v, nn, idx, kl, uv2 = vorm(int(g["vorm"]))
    xf = mat4(g["xf"])
    soort = np.round(uv2[idx[:, 0], 0]).astype(int)
    ok = np.linalg.norm(np.cross(v[idx[:, 1]] - v[idx[:, 0]], v[idx[:, 2]] - v[idx[:, 0]]), axis=1) > 1e-9
    idx, soort = idx[ok], soort[ok]
    P = v[idx].astype(float)                                    # driehoeken x 3 x 3
    N = nn[idx].astype(float)
    K = kl[idx][:, :, :3].astype(float)
    S = uv2[idx][:, :, 1].astype(float)
    wereld = P @ xf[:3, :3].T + xf[:3, 3]
    for r, W, o, mw, mh in RAMEN:                               # gaten zagen waar de ramen zitten
        wi = np.linalg.inv(W)
        q = wereld @ wi[:3, :3].T + wi[:3, 3]
        lo, hi = q.min(1), q.max(1)
        raak = np.where((lo[:, 0] < mw / 2) & (hi[:, 0] > -mw / 2) & (lo[:, 1] < o[:, 1].max()) & (hi[:, 1] > o[:, 1].min()) & (lo[:, 2] < 0.004) & (hi[:, 2] > -0.75))[0]
        if not len(raak):
            continue
        vl = []
        for i in range(len(o)):
            a, b = o[i], o[(i + 1) % len(o)]
            if np.linalg.norm(b - a) < 1e-5:
                continue
            n = np.array([b[1] - a[1], a[0] - b[0], 0.0]) / np.linalg.norm(b - a)
            vl.append((n, n[0] * a[0] + n[1] * a[1]))
        vl += [(np.array([0, 0, 1.0]), 0.004), (np.array([0, 0, -1.0]), 0.75)]
        nieuw = []
        for i in raak:
            for stuk in snij(q[i], vl):
                bar = stuk[:, 3:]
                for j in range(1, len(bar) - 1):
                    nieuw.append((i, bar[[0, j, j + 1]]))
        blijf = np.ones(len(P), bool)
        blijf[raak] = False
        if nieuw:
            wie = np.array([a for a, _ in nieuw])
            B = np.array([b for _, b in nieuw])
        else:
            wie, B = np.zeros(0, int), np.zeros((0, 3, 3))
        P, N, K = [np.concatenate([X[blijf], np.einsum("nij,njk->nik", B, X[wie])]) for X in (P, N, K)]
        S = np.concatenate([S[blijf], S[wie]])
        soort = np.concatenate([soort[blijf], soort[wie]])
        wereld = np.concatenate([wereld[blijf], np.einsum("nij,njk->nik", B, wereld[wie])])
    wit = soort == 6
    if wit.any():                                               # sneeuw apart: naden dicht en rond geslepen
        import bmesh
        q = driehoeken(f"sneeuw{nr}", P[wit].reshape(-1, 3), np.arange(wit.sum() * 3).reshape(-1, 3))
        bm = bmesh.new()
        bm.from_mesh(q)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.002)
        bmesh.ops.smooth_vert(bm, verts=bm.verts, factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
        bm.to_mesh(q)
        bm.free()
        q.polygons.foreach_set("use_smooth", np.ones(len(q.polygons), bool))
        q.materials.append(materiaal(6))
        so = bpy.data.objects.new(f"sneeuw{nr}", q)
        so.matrix_world = Matrix(NAAR_B @ xf)
        sub = so.modifiers.new("rond", "SUBSURF")
        sub.levels = sub.render_levels = 2
        voeg_toe(so)
        P, N, K, S, soort = P[~wit], N[~wit], K[~wit], S[~wit], soort[~wit]
        if not len(P):
            return None
    m = driehoeken(f"g{nr}", P.reshape(-1, 3), np.arange(len(P) * 3).reshape(-1, 3))
    # uv in meters, plat op het vlak (zoals gebouw.gdshader)
    n = N.mean(1)
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
    dak = np.isin(soort, (3, 4))
    plat = np.abs(n[:, 1]) > np.where(dak, 0.97, 0.8)
    voor = np.abs(n[:, 2]) > np.abs(n[:, 0])
    u = np.where((plat | voor)[:, None], P[:, :, 0], P[:, :, 2])
    w = np.where(plat[:, None], P[:, :, 2], P[:, :, 1] / np.where(dak, np.maximum(0.25, np.sqrt(np.maximum(0, 1 - n[:, 1] ** 2))), 1.0)[:, None])
    uv = m.uv_layers.new(name="uv")
    uv.uv.foreach_set("vector", np.stack([u, w], -1).astype(np.float32).ravel())
    k = m.attributes.new("kleur", "FLOAT_COLOR", "POINT")
    k.data.foreach_set("color", np.concatenate([np.maximum(K, 0) ** 2.2, np.ones((*K.shape[:2], 1))], -1).astype(np.float32).ravel())
    s = m.attributes.new("sneeuw", "FLOAT", "POINT")
    s.data.foreach_set("value", S.astype(np.float32).ravel())
    lijst = sorted(set(soort.tolist()))
    for q in lijst:
        m.materials.append(materiaal(q))
    m.polygons.foreach_set("material_index", np.searchsorted(lijst, soort).astype(np.int32))
    m.polygons.foreach_set("use_smooth", np.ones(len(m.polygons), bool))
    m.normals_split_custom_set_from_vertices((N / (np.linalg.norm(N, axis=2, keepdims=True) + 1e-9)).reshape(-1, 3).tolist())
    ob = bpy.data.objects.new(f"g{nr}", m)
    ob.matrix_world = Matrix(NAAR_B @ xf)
    return voeg_toe(ob, "lantaarns")


# --- kamers achter de ramen ----------------------------------------------------------------------

def doos(vl, a, b):
    """Vlakken van een doos van a naar b in raamruimte (x, y omhoog, z naar buiten)."""
    v, f = vl
    i = len(v)
    for x in (a[0], b[0]):
        for y in (a[1], b[1]):
            for z in (a[2], b[2]):
                v.append((x, y, z))
    f += [tuple(i + j for j in q) for q in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3))]


def stuk(naam, vl, mat, W, glad_=False, groep=None):
    m = maak_mesh(naam, vl[0], vl[1], glad_)
    m.materials.append(mat)
    ob = bpy.data.objects.new(naam, m)
    ob.matrix_world = Matrix(NAAR_B @ W)
    return voeg_toe(ob, groep)


def kamerwand(naam, kleur, streep):
    if naam in bpy.data.materials:
        return bpy.data.materials[naam]
    k = Knopen(naam)
    geo = k.t.nodes.new("ShaderNodeNewGeometry")
    c = kleur
    if streep:
        g = k.n("TexWave", i_Vector=k.n("TexCoord", _uit=3), i_Scale=2.6)
        c = k.meng(k.glad(g, 0.45, 0.55), kleur, tuple(x * 0.72 for x in kleur))
    b = k.n("BsdfPrincipled", i_Base_Color=c, i_Roughness=0.9)
    return k.klaar(k.n("MixShader", i_0=geo.outputs["Backfacing"], i_1=b, i_2=k.n("BsdfTransparent")))


def glasmateriaal():
    if "glas" in bpy.data.materials:
        return bpy.data.materials["glas"]
    k = Knopen("glas")
    f = k.n("Fresnel", i_IOR=1.45)
    n = k.n("Bump", i_Strength=0.05, i_Distance=0.5, i_Height=k.ruis(1.7, 1))
    pad = k.t.nodes.new("ShaderNodeLightPath")
    f = k.reken("MULTIPLY", f, pad.outputs["Is Camera Ray"])
    return k.klaar(k.n("MixShader", i_0=f, i_1=k.n("BsdfTransparent", i_Color=(0.95, 0.94, 0.90)), i_2=k.n("BsdfGlossy", i_Color=(1, 1, 1), i_Roughness=0.03, i_Normal=n)))


def stofmat(naam, kleur):
    if naam in bpy.data.materials:
        return bpy.data.materials[naam]
    k = Knopen(naam)
    return k.klaar(k.n("MixShader", i_0=0.45, i_1=k.n("BsdfDiffuse", i_Color=kleur), i_2=k.n("BsdfTranslucent", i_Color=kleur)))


def punt(naam, plek, kleur, watt, straal, groep):
    l = bpy.data.lights.new(naam, "POINT")
    l.color = kleur
    l.energy = watt
    l.shadow_soft_size = straal
    ob = bpy.data.objects.new(naam, l)
    ob.location = NAAR_B[:3, :3] @ np.asarray(plek)[:3]
    return voeg_toe(ob, groep)


def kamer(i, r, W, o, mw, mh):
    z = (r["zaad"] * 1.37) % 1.0
    z2 = (r["zaad"] * 2.91) % 1.0
    onder, boven = o[:, 1].min(), o[:, 1].max()
    lijst = verf("lijst", (0.62, 0.55, 0.43), 0.6)
    # dagkant
    v, f = [], []
    n = len(o)
    for a, b in o:
        v += [(a, b, 0.004), (a, b, -0.22)]
    f = [(2 * j, 2 * ((j + 1) % n), 2 * ((j + 1) % n) + 1, 2 * j + 1) for j in range(n)]
    stuk("dagkant", (v, f), lijst, W)
    # roedes en lijst
    vl = ([], [])
    rx, ry = int(r["ruiten"][0]), int(r["ruiten"][1])
    for j in range(1, rx):
        x = -mw / 2 + mw * j / rx
        doos(vl, (x - 0.018, onder, -0.115), (x + 0.018, boven, -0.075))
    for j in range(1, ry):
        y = onder + (boven - onder) * j / ry
        doos(vl, (-mw / 2, y - 0.018, -0.115), (mw / 2, y + 0.018, -0.075))
    for a, b in (((-mw / 2, onder), (-mw / 2 + 0.05, boven)), ((mw / 2 - 0.05, onder), (mw / 2, boven)), ((-mw / 2, onder), (mw / 2, onder + 0.06)), ((-mw / 2, boven - 0.05), (mw / 2, boven))):
        doos(vl, (*a, -0.13), (*b, -0.07))
    stuk("roedes", vl, lijst, W)
    stuk("glas", ([(a, b, -0.1) for a, b in o], [tuple(range(n))]), glasmateriaal(), W)
    # de kamer zelf
    zolder = mw < 0.82 and r["vorm"] < 0
    diep = 0.95 if zolder else 1.9
    x0, x1 = -mw / 2 - 0.2, mw / 2 + 0.2
    y0, y1 = onder - (0.25 if zolder else 0.55), boven + (0.05 if zolder else 0.18)
    z0, z1 = -0.22 - diep, -0.225
    muren = [(0.62, 0.40, 0.24), (0.36, 0.46, 0.32), (0.60, 0.24, 0.16), (0.66, 0.56, 0.40)]
    w = int(z * 4)
    hk = [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0), (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]
    stuk("wand", (hk, [(0, 1, 2, 3), (4, 0, 3, 7), (1, 5, 6, 2)]), kamerwand(f"wand{w}", muren[w], w != 3), W)
    stuk("vloer", (hk, [(4, 5, 1, 0)]), kamerwand("vloer", (0.22, 0.11, 0.05), False), W)
    stuk("plafond", (hk, [(3, 2, 6, 7)]), kamerwand("plafond", (0.62, 0.52, 0.38), False), W)
    if not zolder:                                              # kast, schilderij, tafel
        donker = verf("kast", (0.10, 0.045, 0.02), 0.5)
        k = ([], [])
        kx = (-1 if z2 < 0.5 else 1) * mw * 0.32
        doos(k, (kx - 0.32, y0, z0 + 0.02), (kx + 0.32, onder + (boven - onder) * 0.62, z0 + 0.35))
        doos(k, (-0.3 - kx * 0.4, y0, -1.35), (0.3 - kx * 0.4, onder + 0.12, -0.95))
        stuk("kast", k, donker, W)
        k = ([], [])
        doos(k, (-kx - 0.24, onder + (boven - onder) * 0.5, z0 + 0.01), (-kx + 0.24, onder + (boven - onder) * 0.82, z0 + 0.05))
        stuk("lijstje", k, verf("goud", (0.55, 0.33, 0.08), 0.35, i_Metallic=0.8), W)
    wat = int(round(r["inhoud"]))
    if r["aan"] > 0.5:
        kl = np.array(r["licht"]) ** 2.2
        kl = kl / kl.max() * np.array([1.0, 0.92, 0.80])
        sterk = (0.75 + 0.6 * z2) * (26 if zolder else 60) * (1.5 if wat == 2 else 1.0) * (1.0 + 0.55 * max(0, mw * mh - 1.4))
        plek = W @ np.array([(z - 0.5) * mw * 0.5, y1 - 0.24, -0.22 - diep * 0.45, 1])
        punt("kamerlamp", plek, kl, sterk, 0.07, "ramen")
    # wat er in de vensterbank staat
    if wat == 1:
        t = bpy.data.objects.new("boompje", KERSTBOOMPJE)
        h = (boven - onder) * 0.72
        t.matrix_world = Matrix(NAAR_B @ W @ np.array([[h, 0, 0, 0.16 * mw * math.sin(r["zaad"])], [0, h, 0, onder + 0.02], [0, 0, h, -0.42], [0, 0, 0, 1]]))
        voeg_toe(t, "ramen")
    elif wat == 2:                                              # winkel: schappen met koopwaar
        planken, spul = ([], []), {}
        for q in range(3):
            y = onder + 0.10 + q * (boven - onder) * 0.29
            doos(planken, (x0, y - 0.03, -0.62), (x1, y, -0.34))
            x = -mw / 2 + 0.08
            while x < mw / 2 - 0.05:
                b = rng.uniform(0.09, 0.22)
                h = rng.uniform(0.10, (boven - onder) * 0.21)
                doos(spul.setdefault(int(rng.integers(5)), ([], [])), (x, y, -0.55 + rng.uniform(0, 0.08)), (x + b, y + h, -0.40))
                x += b + rng.uniform(0.02, 0.09)
        stuk("schap", planken, verf("kast", (0.10, 0.045, 0.02), 0.5), W)
        for q, vl in spul.items():
            stuk("waar", vl, verf(f"waar{q}", [(0.50, 0.05, 0.03), (0.06, 0.18, 0.07), (0.62, 0.36, 0.08), (0.07, 0.12, 0.30), (0.70, 0.60, 0.45)][q], 0.5), W)
    elif wat == 3:                                              # kaarsenboog
        hout, vlam = ([], []), ([], [])
        s = min(1.0, mw / 0.9)
        doos(hout, (-0.34 * s, onder + 0.02, -0.33), (0.34 * s, onder + 0.06, -0.27))
        for q in range(7):
            f_ = q - 3
            y = onder + 0.06 + 0.30 * s * (1 - (abs(f_) / 3.6) ** 2)
            doos(hout, (f_ * 0.1 * s - 0.012, onder + 0.05, -0.312), (f_ * 0.1 * s + 0.012, y, -0.288))
            doos(vlam, (f_ * 0.1 * s - 0.013, y + 0.01, -0.313), (f_ * 0.1 * s + 0.013, y + 0.065, -0.287))
        stuk("boog", hout, verf("kast", (0.10, 0.045, 0.02), 0.5), W)
        stuk("vlam", vlam, gloei("vlam", (1.0, 0.55, 0.18), 30.0), W, groep="ramen")
    elif wat == 4:                                              # iemand kijkt naar buiten
        a = bpy.data.objects.new("kijker", KIJKER)
        a.matrix_world = Matrix(NAAR_B @ W @ np.array([[1, 0, 0, 0.14 * math.sin(r["zaad"] * 3)], [0, 1, 0, onder - 0.12], [0, 0, 1, -0.55], [0, 0, 0, 1]]))
        voeg_toe(a)
    if wat != 2:                                                # gordijnen
        kleur = [(0.52, 0.06, 0.035), (0.66, 0.52, 0.34), (0.60, 0.55, 0.45)][int(z * 3)]
        for kant in (-1, 1):
            v, f = [], []
            nu, nv = 26, 9
            for b in range(nv):
                t = b / (nv - 1)
                breed = mw * (0.30 - 0.15 * math.exp(-((t - 0.38) / 0.22) ** 2))
                for a in range(nu):
                    s = a / (nu - 1)
                    x = kant * (mw / 2 + 0.03 - breed * s)
                    v.append((x, onder + (boven - onder) * t, -0.19 + 0.022 * math.sin(s * 30 + t * 2 + z * 9)))
            for b in range(nv - 1):
                for a in range(nu - 1):
                    q = b * nu + a
                    f.append((q, q + 1, q + nu + 1, q + nu))
            stuk("gordijn", (v, f), stofmat(f"gordijn{int(z * 3)}", kleur), W, True)


def klein_goed():
    """Vormen die in veel ramen terugkomen: een kerstboompje en iemand die kijkt."""
    global KERSTBOOMPJE, KIJKER
    v, f = [], []
    r = random.Random(3)
    for l in range(9):
        t = l / 8
        for a in range(16 - l):
            h = a * 2 * math.pi / (16 - l) + l
            lang = 0.33 * (1 - t) + 0.03
            i = len(v)
            y = 0.12 + 0.82 * t
            d = np.array([math.cos(h), 0, math.sin(h)])
            zij = np.array([-math.sin(h), 0, math.cos(h)]) * 0.06
            top = np.array([0, y + 0.07, 0])
            for q in (top, d * lang * 0.6 + [0, y + 0.02, 0] + zij, d * lang + [0, y - 0.05 * r.random(), 0], d * lang * 0.6 + [0, y + 0.02, 0] - zij):
                v.append(tuple(q))
            f.append((i, i + 1, i + 2, i + 3))
    groen = len(f)
    for l in range(38):
        t = l / 38
        h = l * 2.4
        q = np.array([math.cos(h) * (0.34 * (1 - t) + 0.02), 0.12 + 0.82 * t, math.sin(h) * (0.34 * (1 - t) + 0.02)])
        vl = (v, f)
        doos(vl, tuple(q - 0.010), tuple(q + 0.010))
    KERSTBOOMPJE = maak_mesh("boompje", v, f)
    KERSTBOOMPJE.materials.append(verf("groen", (0.03, 0.10, 0.035), 0.8))
    KERSTBOOMPJE.materials.append(gloei("lampje_binnen", (1.0, 0.6, 0.2), 22.0))
    KERSTBOOMPJE.polygons.foreach_set("material_index", np.array([0] * groen + [1] * (len(f) - groen), np.int32))
    v, f = [], []
    for schijf in ((0.0, 0.24, 0.15), (0.35, 0.23, 0.15), (0.52, 0.19, 0.12), (0.58, 0.06, 0.06), (0.63, 0.055, 0.06), (0.67, 0.085, 0.095), (0.74, 0.10, 0.115), (0.82, 0.095, 0.11), (0.88, 0.05, 0.06), (0.90, 0.005, 0.005)):
        for a in range(18):
            h = a * math.pi / 9
            v.append((math.cos(h) * schijf[1], schijf[0], math.sin(h) * schijf[2]))
    for l in range(9):
        for a in range(18):
            f.append((l * 18 + a, l * 18 + (a + 1) % 18, l * 18 + 18 + (a + 1) % 18, l * 18 + 18 + a))
    KIJKER = maak_mesh("kijker", v, f, True)
    KIJKER.materials.append(verf("jurk", (0.16, 0.05, 0.05), 0.9))
    KIJKER.materials.append(verf("gezicht", (0.52, 0.30, 0.20), 0.6))
    KIJKER.materials.append(verf("haar", (0.07, 0.035, 0.02), 0.7))
    KIJKER.polygons.foreach_set("material_index", np.array([0] * 54 + [1] * 72 + [2] * 36, np.int32))


# --- bomen -------------------------------------------------------------------------------------

def haal(naam, namen):
    with bpy.data.libraries.load(str(POLY / naam / f"{naam}.blend"), link=False) as (van, naar):
        naar.objects = [n for n in van.objects if n in namen]
    return [o for o in naar.objects]


def sneeuw_op_takken(m):
    """Laat een sparrenmateriaal van boven wit worden."""
    t = m.node_tree
    uit = next(n for n in t.nodes if n.type == "OUTPUT_MATERIAL" and n.is_active_output)
    if not uit.inputs[0].links:
        return
    oud = uit.inputs[0].links[0].from_socket
    k = Knopen.__new__(Knopen)
    k.m, k.t = m, t
    geo = t.nodes.new("ShaderNodeNewGeometry")
    z = k.reken("ABSOLUTE", k.n("SeparateXYZ", _uit=2, i_0=geo.outputs["Normal"]))
    r = k.ruis(2.2, 3, 0.6, geo.outputs["Position"])
    f = k.reken("MULTIPLY", k.glad(k.reken("ADD", k.reken("MULTIPLY", z, 0.35), r), 0.62, 0.82), 0.45)
    # de naaldkaarten zijn doorzichtig: de sneeuw krijgt dezelfde alfa
    alfa = None
    for n in t.nodes:
        if n.type == "BSDF_PRINCIPLED" and n.inputs["Alpha"].links:
            alfa = n.inputs["Alpha"].links[0].from_socket
    wit = k.n("BsdfDiffuse", i_Color=SNEEUWKLEUR)
    if alfa:
        wit = k.n("MixShader", i_0=alfa, i_1=k.n("BsdfTransparent"), i_2=wit)
    t.links.new(k.n("MixShader", i_0=f, i_1=oud, i_2=wit), uit.inputs[0])


def bol_vorm(delen=1):
    import bmesh
    b = bmesh.new()
    bmesh.ops.create_icosphere(b, subdivisions=delen, radius=1.0)
    v = np.array([q.co[:] for q in b.verts])
    f = np.array([[q.index for q in g.verts] for g in b.faces])
    b.free()
    return v, f


TWIJG = {}


def twijgen():
    """De losse twijgen van de ingescande spar, met al hun naalden: steel in de oorsprong, punt naar +y."""
    namen = ["fir_sapling_medium_twigs_a_LOD0", "fir_sapling_medium_twigs_c_LOD0", "fir_sapling_medium_twigs_b_LOD0", "fir_sapling_medium_twigs_tips_d_LOD0"]
    obs = haal("fir_sapling_medium", namen)
    for o in obs:
        scene.collection.objects.link(o)
    laag.update()
    dg = bpy.context.evaluated_depsgraph_get()
    for i, o in enumerate(obs):
        m = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
        m.calc_loop_triangles()
        v = np.empty(len(m.vertices) * 3, np.float32)
        m.vertices.foreach_get("co", v)
        t = np.empty(len(m.loop_triangles) * 3, np.int32)
        m.loop_triangles.foreach_get("vertices", t)
        l = np.empty(len(m.loop_triangles) * 3, np.int32)
        m.loop_triangles.foreach_get("loops", l)
        uv = np.empty(len(m.loops) * 2, np.float32)
        m.uv_layers[0].uv.foreach_get("vector", uv)
        TWIJG[i] = (v.reshape(-1, 3), t.reshape(-1, 3), uv.reshape(-1, 2)[l], m.uv_layers[0].name)
        mat = m.materials[0]
    for o in obs:
        scene.collection.objects.unlink(o)
    sneeuw_op_takken(mat)
    TWIJG["mat"] = mat


def draai_naar(hoek, helling, rol):
    """Basis met y langs de tak naar buiten en z omhoog."""
    y = np.array([math.cos(hoek) * math.cos(helling), math.sin(hoek) * math.cos(helling), math.sin(helling)])
    x = np.array([math.sin(hoek), -math.cos(hoek), 0.0])
    z = np.cross(x, y)
    return np.stack([x * math.cos(rol) + z * math.sin(rol), y, z * math.cos(rol) - x * math.sin(rol)], 1)


def maak_spar(h, r, lagen, takken, sneeuw, seed):
    """Een volle spar uit losse twijgen, met kussens sneeuw op de takken. Geeft (takken, sneeuw, hoogte)."""
    g = np.random.default_rng(seed)
    V, T, U, SV, SF = [], [], [], [], []
    nv = ns = 0
    bv, bf = bol_vorm(2)
    for l in range(lagen):
        t = l / (lagen - 1)
        straal = r * (1.0 - t) ** 0.86 * g.uniform(0.92, 1.08) + 0.16
        y = h * (0.07 + 0.90 * t)
        n = max(5, int(round(takken * (0.30 + 0.70 * (1 - t)))))
        for k in range(n):
            hoek = (k + 0.5 * (l % 2) + g.uniform(-0.28, 0.28)) * 2 * math.pi / n
            lang = straal * g.uniform(0.84, 1.10)
            helling = -0.30 * (1 - t) + 0.55 * t ** 1.6 + g.uniform(-0.09, 0.09)
            stukken = [(0.0, 1.0)] if lang < 1.3 else ([(0.0, 0.62), (0.42, 0.60)] if lang < 2.2 else [(0.10, 0.45), (0.33, 0.45), (0.58, 0.44)])
            for van, deel in stukken:
                for zij in ((0.0,) if deel > 0.9 or van < 0.2 else (-0.42, 0.36)):
                    q = int(g.integers(4))
                    tv, tt, tu, _ = TWIJG[q]
                    lengte = lang * deel * g.uniform(0.92, 1.12)
                    s = lengte / 2.1 * (1.35 if q == 2 else 1.0)
                    B = draai_naar(hoek + zij + g.uniform(-0.08, 0.08), helling - 0.10 * van, g.uniform(-0.25, 0.25))
                    buig = helling * lang * van
                    m = np.array([math.cos(hoek) * lang * van * math.cos(helling), math.sin(hoek) * lang * van * math.cos(helling), y + buig])
                    V.append((tv * [s, s, s] @ B.T + m).astype(np.float32))
                    T.append(tt + nv)
                    U.append(tu)
                    nv += len(tv)
                    if sneeuw and g.random() < sneeuw:         # een kussen op de twijg, dikker naar de punt
                        for j in range(int(g.integers(3, 6))):
                            u = g.uniform(0.25, 0.95)
                            br = 0.30 * s * (1.05 - 0.65 * u) * g.uniform(0.6, 1.15)
                            c = np.array([g.uniform(-0.45, 0.45) * s * (1 - 0.5 * u), u * 2.0 * s, 0.05 * s - 0.17 * s * u * u])
                            e = bv * [br * 0.85, br * 1.5, br * 0.36]
                            SV.append(((e + c) @ B.T + m).astype(np.float32))
                            SF.append(bf + ns)
                            ns += len(bv)
    m1 = driehoeken("spartakken", np.concatenate(V), np.concatenate(T))
    m1.uv_layers.new(name=TWIJG[0][3]).uv.foreach_set("vector", np.concatenate(U).ravel())
    m1.materials.append(TWIJG["mat"])
    st, sf = [], []
    for a in range(10):
        st += [(math.cos(a * 0.628) * r * 0.045, math.sin(a * 0.628) * r * 0.045, 0), (math.cos(a * 0.628) * 0.01, math.sin(a * 0.628) * 0.01, h * 0.97)]
        sf.append((2 * a, (2 * a + 2) % 20, (2 * a + 3) % 20, 2 * a + 1))
    stam = maak_mesh("stam", st, sf, True)
    stam.materials.append(verf("bast", (0.055, 0.035, 0.022), 0.95))
    delen = [m1, stam]
    if SV:
        m2 = driehoeken("klodders", np.concatenate(SV), np.concatenate(SF))
        m2.polygons.foreach_set("use_smooth", np.ones(len(m2.polygons), bool))
        m2.materials.append(materiaal(6))
        delen.append(m2)
    return delen


def bomen():
    twijgen()
    bos = [maak_spar(9.0, r, 30, 13, 0.80, 40 + i) for i, r in enumerate((1.55, 1.85, 2.15, 1.7, 2.4))]

    def zet(delen, xf, schaal):
        for m in delen:
            ob = bpy.data.objects.new("spar", m)
            ob.matrix_world = Matrix(NAAR_B @ xf @ np.linalg.inv(NAAR_B)) @ Matrix.Diagonal((*schaal, 1))
            voeg_toe(ob)

    r = np.random.default_rng(5)
    for g in D["dingen"]:
        xf = mat4(g["xf"])
        if g["soort"] == "bos":
            b = r.uniform(0.95, 1.25) / 9
            zet(bos[int(r.integers(len(bos)))], xf, (b, b, 1 / 9))
        elif g["soort"] == "kerstboom":
            h, straal = g["maat"]
            zet(maak_spar(h * 1.03, straal * 1.02, 27 if h > 5 else 15, 17 if h > 5 else 9, 0.30, int(h * 100)), xf, (1, 1, 1))
    laag.update()


# --- losse spullen, grond, ijs, licht ---------------------------------------------------------------

def spullen():
    ding = {}
    for naam in ("wine_barrel_01", "wooden_crate_01", "wooden_crate_02", "wicker_basket_01", "painted_wooden_bench", "food_apple_01"):
        with bpy.data.libraries.load(str(POLY / naam / f"{naam}.blend"), link=False) as (van, naar):
            naar.objects = list(van.objects)
        ding[naam] = [o for o in naar.objects if o and o.type == "MESH" and not o.name.endswith(("LOD1", "LOD2"))]
    kap = maak_mesh("kap", *[a.tolist() for a in bol_vorm(3)], True)
    kap.materials.append(materiaal(6))

    def zet(naam, xf, plek, hoog, draai=0.0, sneeuw=None):
        delen = ding[naam]
        hoeken = np.array([(o.matrix_basis @ Vector(q))[:] for o in delen for q in o.bound_box])
        lo, hi = hoeken.min(0), hoeken.max(0)
        s = hoog / (hi[2] - lo[2])
        basis = Matrix(NAAR_B @ xf @ np.linalg.inv(NAAR_B)) @ Matrix.Translation(plek) @ Matrix.Rotation(draai, 4, "Z") @ Matrix.Scale(s, 4)
        for o in delen:
            ob = bpy.data.objects.new(naam, o.data)
            ob.matrix_world = basis @ Matrix.Translation((-(lo[0] + hi[0]) / 2, -(lo[1] + hi[1]) / 2, -lo[2])) @ o.matrix_basis
            voeg_toe(ob)
        if sneeuw:
            k = bpy.data.objects.new("kap", kap)
            k.matrix_world = basis @ Matrix.Translation((0, 0, hi[2] - lo[2])) @ Matrix.Diagonal(((hi[0] - lo[0]) * sneeuw, (hi[1] - lo[1]) * sneeuw, 0.11 / s, 1))
            voeg_toe(k)

    r = np.random.default_rng(11)
    for wat, xf in D["spullen"]:
        xf = mat4(xf)
        if wat == "ton":
            zet("wine_barrel_01", xf, (-0.25, 0, 0), 0.95, r.uniform(0, 6), 0.40)
            zet("wine_barrel_01", xf, (0.5, -0.15, 0), 0.95, r.uniform(0, 6), 0.40)
        elif wat == "bank":
            zet("painted_wooden_bench", xf, (0, 0, 0), 0.95, 0.0)
        elif wat == "kist":
            zet("wooden_crate_01", xf, (-0.36, 0, 0), 0.42, 0.1)
            zet("wooden_crate_02", xf, (0.36, 0, 0), 0.42, -0.15, 0.40)
            zet("wooden_crate_01", xf, (-0.2, 0.02, 0.42), 0.40, 0.4, 0.40)
        elif wat == "mand":
            for x in (-0.28, 0.34):
                zet("wicker_basket_01", xf, (x, 0, 0), 0.42, r.uniform(0, 6))
                for j in range(16):
                    a, d = j * 2.4, 0.17 * math.sqrt(j / 16)
                    zet("food_apple_01", xf, (x + math.cos(a) * d, math.sin(a) * d, 0.27 + 0.05 * (1 - j / 16)), 0.105, r.uniform(0, 6))


def grondmateriaal():
    k = Knopen("grond")
    geo = k.t.nodes.new("ShaderNodeNewGeometry")
    plek = geo.outputs["Position"]
    open_, vuil = attribuut(k, "open", 2), attribuut(k, "vuil", 2)
    wit = k.meng(k.ruis(0.35, 4, 0.5, plek), (0.80, 0.85, 0.93), (0.90, 0.92, 0.96))
    wit = k.meng(k.reken("MULTIPLY", vuil, 0.75), wit, k.meng(k.ruis(3.0, 4, 0.6, plek), (0.30, 0.29, 0.29), (0.60, 0.61, 0.64)))
    u = k.n("Mapping", i_Vector=plek, i_Scale=(1 / 2.6, 1 / 2.6, 1))
    kei = k.meng(1.0, k.foto(TEX / "6_kleur.jpg", u, True), (0.52, 0.50, 0.49), "MULTIPLY")
    kleur = k.meng(open_, wit, kei)
    ruw = k.n("Mix", i_0=open_, i_2=0.72, i_3=k.n("MapRange", i_Value=k.ruis(1.1, 2, 0.5, plek), i_1=0.35, i_2=0.65, i_3=0.16, i_4=0.55))
    bult = k.reken("ADD", k.reken("MULTIPLY", k.ruis(9.0, 4, 0.6, plek), 0.022), k.reken("MULTIPLY", k.ruis(38.0, 2, 0.6, plek), 0.004))
    n = k.n("Bump", i_Strength=0.8, i_Distance=1.0, i_Height=bult)
    return k.klaar(k.n("BsdfPrincipled", i_Base_Color=kleur, i_Roughness=ruw, i_Normal=n, i_Sheen_Weight=0.1))


def raster(naam, x, z, hoogte, extra=None):
    nz, nx = hoogte.shape
    v = np.empty((nz, nx, 3), np.float32)
    v[..., 0], v[..., 1], v[..., 2] = x[None, :], -z[:, None], hoogte
    a = (np.arange(nz - 1)[:, None] * nx + np.arange(nx - 1)[None, :]).ravel()
    q = np.stack([a, a + nx, a + nx + 1, a + 1], 1).astype(np.int32)
    m = bpy.data.meshes.new(naam)
    m.vertices.add(nz * nx)
    m.vertices.foreach_set("co", v.ravel())
    m.loops.add(len(q) * 4)
    m.loops.foreach_set("vertex_index", q.ravel())
    m.polygons.add(len(q))
    m.polygons.foreach_set("loop_start", np.arange(0, len(q) * 4, 4, dtype=np.int32))
    m.update(calc_edges=True)
    m.polygons.foreach_set("use_smooth", np.ones(len(q), bool))
    for w, d in (extra or {}).items():
        m.attributes.new(w, "FLOAT", "POINT").data.foreach_set("value", d.astype(np.float32).ravel())
    m.materials.append(grondmateriaal() if "grond" not in bpy.data.materials else bpy.data.materials["grond"])
    return voeg_toe(bpy.data.objects.new(naam, m))


def grond():
    g = np.load(MAP / f"{A.thema}_grond.npz")
    h = g["hoogte"]
    x0, z0, stap = g["rand"]
    x, z = x0 + np.arange(h.shape[1]) * stap, z0 + np.arange(h.shape[0]) * stap
    raster("grond", x, z, h, {"open": g["open"], "vuil": g["vuil"]})
    # de heuvels verderop, grover
    x, z = np.linspace(-85, 85, 680), np.linspace(-75, 45, 480)
    X, Z = np.meshgrid(x, z)

    def glad(a, b, t):
        t = np.clip((t - a) / (b - a), 0, 1)
        return t * t * (3 - 2 * t)
    r = glad(20, 34, np.abs(X)) * 2.2 + glad(D.get("vlak", 9.0), D.get("vlak", 9.0) + 15, -Z) * 5.0 + glad(18.5, 24, Z) * 0.5
    H = r * (0.75 + 0.35 * np.sin(X * 0.17 + 1.0) * np.cos(Z * 0.13)) + 0.06
    for s, a in ((0.31, 0.35), (0.83, 0.16), (1.9, 0.05)):
        H += a * np.sin(X * s + 3 * np.sin(Z * s * 0.7)) * np.cos(Z * s * 1.1 + 2 * np.sin(X * s * 0.6))
    binnen = (X > x0 + 0.4) & (X < -x0 - 0.4) & (Z > z0 + 0.4) & (Z < z0 + (h.shape[0] - 10) * stap)
    H = np.where(binnen, -3.0, H)
    raster("heuvels", x, z, H)


def ijsmateriaal():
    k = Knopen("ijs")
    geo = k.t.nodes.new("ShaderNodeNewGeometry")
    plek = geo.outputs["Position"]
    krom = k.n("VectorMath", operation="ADD", i_0=plek, i_1=k.n("VectorMath", operation="SCALE", i_0=k.n("TexNoise", _uit=1, i_Vector=plek, i_Scale=0.7), i_Scale=1.5))
    barst = k.n("TexVoronoi", feature="DISTANCE_TO_EDGE", i_Vector=krom, i_Scale=0.33)
    barst2 = k.n("TexVoronoi", feature="DISTANCE_TO_EDGE", i_Vector=krom, i_Scale=1.1)
    lijn = k.reken("MAXIMUM", k.glad(barst, 0.012, 0.0), k.reken("MULTIPLY", k.glad(barst2, 0.012, 0.0), k.glad(k.ruis(0.5, 2, 0.5, plek), 0.5, 0.65)))
    diep = k.meng(k.ruis(0.5, 4, 0.55, plek), (0.012, 0.045, 0.07), (0.05, 0.13, 0.17))
    kleur = k.meng(k.reken("MULTIPLY", lijn, 0.6), diep, (0.55, 0.68, 0.74))
    # krassen van de schaatsen: grote gebogen lijnen
    kras = None
    krom2 = k.n("VectorMath", operation="ADD", i_0=plek, i_1=k.n("VectorMath", operation="SCALE", i_0=k.n("TexNoise", _uit=1, i_Vector=plek, i_Scale=0.35), i_Scale=2.5))
    for i in range(3):
        c = k.n("VectorMath", operation="ADD", i_0=krom2, i_1=(7.0 * math.cos(i * 1.7), 5.0 * math.sin(i * 2.3), 0.27))
        r = k.n("VectorMath", operation="LENGTH", _uit=1, i_0=c)
        l = k.reken("PINGPONG", k.reken("MULTIPLY", r, 0.7 + 0.22 * i), 0.5)
        l = k.reken("MULTIPLY", k.glad(l, 0.016, 0.003), k.glad(k.ruis(0.8 + 0.1 * i, 2, 0.5, plek), 0.48, 0.60))
        kras = l if kras is None else k.reken("MAXIMUM", kras, l)
    stuif = k.glad(k.n("TexNoise", i_Vector=k.n("Mapping", i_Vector=plek, i_Scale=(0.28, 0.9, 1)), i_Scale=1.0, i_Detail=5.0, i_Roughness=0.62), 0.50, 0.68)
    wit = k.reken("MAXIMUM", k.reken("MULTIPLY", kras, 0.40), k.reken("MULTIPLY", stuif, 0.92))
    n = k.n("Bump", i_Strength=0.15, i_Distance=0.3, i_Height=k.ruis(1.4, 3, 0.5, plek))
    return k.klaar(k.n("BsdfPrincipled", i_Base_Color=k.meng(wit, kleur, SNEEUWKLEUR), i_Roughness=k.n("Mix", i_0=wit, i_2=0.09, i_3=0.8), i_Normal=n, i_IOR=1.33))


def watermateriaal():
    """Open water in de haven: bijna zwart, met kleine golfjes die de lampjes uitrekken."""
    k = Knopen("water")
    geo = k.t.nodes.new("ShaderNodeNewGeometry")
    plek = geo.outputs["Position"]
    plat = k.n("Mapping", i_Vector=plek, i_Scale=(0.55, 1.5, 1.0))
    golf = k.reken("ADD", k.reken("MULTIPLY", k.ruis(1.1, 3, 0.55, plat), 0.10), k.reken("MULTIPLY", k.ruis(4.2, 2, 0.5, plat), 0.018))
    n = k.n("Bump", i_Strength=0.55, i_Distance=1.0, i_Height=golf)
    return k.klaar(k.n("BsdfPrincipled", i_Base_Color=(0.006, 0.022, 0.034), i_Roughness=0.05, i_Normal=n, i_IOR=1.33, i_Specular_IOR_Level=0.9))


def licht():
    w = bpy.data.worlds.new("nacht")
    scene.world = w
    w.use_nodes = True
    t = w.node_tree
    t.nodes.clear()
    g = t.nodes.new("ShaderNodeTexGradient")
    c, s, r, b, o = (t.nodes.new("ShaderNode" + x) for x in ("TexCoord", "SeparateXYZ", "ValToRGB", "Background", "OutputWorld"))
    t.nodes.remove(g)
    t.links.new(c.outputs["Generated"], s.inputs[0])
    t.links.new(s.outputs[2], r.inputs[0])
    r.color_ramp.elements[0].color = (0.060, 0.092, 0.175, 1)
    r.color_ramp.elements[1].color = (0.020, 0.036, 0.095, 1)
    r.color_ramp.elements[1].position = 0.7
    b.inputs[1].default_value = 1.35
    t.links.new(r.outputs[0], b.inputs[0])
    t.links.new(b.outputs[0], o.inputs[0])
    w.lightgroup = "maan"

    def zon(naam, van, kleur, sterk, graden):
        l = bpy.data.lights.new(naam, "SUN")
        l.color, l.energy, l.angle = kleur, sterk, math.radians(graden)
        ob = bpy.data.objects.new(naam, l)
        richting = Vector(NAAR_B[:3, :3] @ -np.array(van, float))
        ob.rotation_euler = richting.to_track_quat("-Z", "Y").to_euler()
        voeg_toe(ob, "maan")
    zon("maan", (20, 17, -7), (0.55, 0.72, 1.0), 1.5, 1.2)
    zon("vul", (-14, 16, 24), (0.55, 0.68, 1.0), 0.30, 25)
    for l in D["lampen"]:
        k = np.array(l["kleur"]) ** 2.2
        if l["lantaarn"] >= 0:
            punt("lantaarn", l["plek"], k, 800.0, 0.09, "lantaarns")
        elif "watt" in l:                                                             # kampvuur, vuurtoren
            punt("vuur", l["plek"], k, l["watt"], 0.35, "lantaarns")
        elif l["energie"] < 3.0 and l["energie"] != 1.8 and l["bereik"] != 5.0:      # kramen, orgel, tent; gevels en boom krijgen echt licht
            punt("kraamlamp", l["plek"], k, 90.0, 0.08, "lantaarns")


def lampjes(takken):
    """Lampjes aan de slingers en in de bomen; die in een boom schuiven naar de dichtstbijzijnde takpunt."""
    plek = np.array([l[0] for l in D["lampjes"]])
    kleur = np.array([l[1] for l in D["lampjes"]]) ** 2.2
    for i, q in enumerate(plek):
        plek[i] = takken(q)
    bv, bf = bol_vorm(1)
    groepen = {}
    for q, k in zip(plek, kleur):
        groepen.setdefault(tuple(np.round(k, 3)), []).append(q)
    for j, (k, lijst) in enumerate(groepen.items()):
        c = np.array(lijst)
        c = np.stack([c[:, 0], -c[:, 2], c[:, 1]], 1)
        v = (bv[None] * 0.042 + c[:, None]).reshape(-1, 3)
        f = (bf[None] + (np.arange(len(c)) * len(bv))[:, None, None]).reshape(-1, 3)
        m = driehoeken("lampjes", v, f)
        m.materials.append(gloei(f"lampje{j}", tuple(float(x) for x in k), 42.0))
        voeg_toe(bpy.data.objects.new("lampjes", m), "lampjes")
    (MAP / f"{A.thema}_lampjes.json").write_text(json.dumps([[round(float(x), 3) for x in q] for q in plek]))


def takpunten():
    """Geeft een functie die een punt naar de buitenkant van de kerstboom schuift waar het bij hoort."""
    bomen_ = []
    for g in D["dingen"]:
        if g["soort"] != "kerstboom":
            continue
        xf = mat4(g["xf"])
        midden = xf[:3, 3]
        punten = []
        for ob in scene.objects:
            if ob.name.startswith("spar") and (Vector(ob.matrix_world.translation) - Vector(NAAR_B[:3, :3] @ midden)).length < 0.05 and ob.data.name.startswith("spartakken"):
                v = np.empty(len(ob.data.vertices) * 3, np.float32)
                ob.data.vertices.foreach_get("co", v)
                v = v.reshape(-1, 3)[::7]
                M = np.array(ob.matrix_world)
                punten.append(v @ M[:3, :3].T + M[:3, 3])
        q = np.concatenate(punten)
        q = np.stack([q[:, 0], q[:, 2], -q[:, 1]], 1)            # terug naar Godot
        d = q - midden
        straal, hoek, hoog = np.hypot(d[:, 0], d[:, 2]), np.arctan2(d[:, 2], d[:, 0]), d[:, 1]
        bomen_.append((midden, g["maat"], q, straal, hoek, hoog))

    def schuif(p):
        for midden, (h, r), q, straal, hoek, hoog in bomen_:
            d = p - midden
            if math.hypot(d[0], d[2]) > r * 1.05 or d[1] > h * 1.02 or d[1] < 0.2:
                continue
            a = math.atan2(d[2], d[0])
            dh = np.abs((hoek - a + np.pi) % (2 * np.pi) - np.pi) * max(0.35, math.hypot(d[0], d[2]))
            bij = (dh < 0.22) & (np.abs(hoog - d[1]) < 0.22)
            if bij.any():
                k = np.where(bij)[0]
                j = k[np.argsort(straal[k])[int(len(k) * 0.97)]]
                uit = q[j] + (q[j] - midden) * [1, 0, 1] / (straal[j] + 1e-6) * 0.05
                return uit
        return p
    return schuif


def ballen(g, schuif):
    """De kerstballen en de ster los, zodat de ballen aan de takken komen te hangen."""
    v, nn, idx, kl, uv2 = vorm(int(g["vorm"]))
    xf = mat4(g["xf"])
    w = v @ xf[:3, :3].T + xf[:3, 3]
    ster = np.round(uv2[:, 0]).astype(int) == 5
    s_idx = idx[ster[idx[:, 0]]]
    if len(s_idx):
        b = w[:, [0, 2, 1]] * [1, -1, 1]
        gebruikt = np.unique(s_idx)
        m = driehoeken("ster", b[gebruikt], np.searchsorted(gebruikt, s_idx))
        m.materials.append(gloei("ster", (1.0, 0.62, 0.22), 9.0))
        voeg_toe(bpy.data.objects.new("ster", m), "lampjes")
    per = 0
    bol = np.where(~ster)[0]
    if not len(bol):
        return
    n = (20 + 1) * (11 + 2)                                       # punten per SphereMesh
    if len(bol) % n:
        n = len(bol)
    for i in range(0, len(bol), n):
        stukje = bol[i:i + n]
        c = schuif(w[stukje].mean(0))
        k = kl[stukje[0], :3] ** 2.2
        naam = "bal%d" % round(float(k.sum()) * 1000)
        if naam not in bpy.data.meshes:
            m = maak_mesh(naam, *[a.tolist() for a in bol_vorm(3)], True)
            m.materials.append(verf(naam, tuple(float(x) for x in k), 0.12, i_Metallic=0.75, i_Coat_Weight=0.6))
        ob = bpy.data.objects.new("bal", bpy.data.meshes[naam])
        ob.location = (c[0], -c[2], c[1] - 0.08)
        ob.scale = (0.125,) * 3
        voeg_toe(ob)


# --- bouwen en doorrekenen -------------------------------------------------------------------------

for naam in GROEPEN:
    laag.lightgroups.add(name=naam)
klein_goed()
bomen()
schuif = takpunten()
for i, g in enumerate(D["dingen"]):
    if g["soort"] == "gebouw":
        gebouw(g, i)
    elif g["soort"] == "ballen":
        ballen(g, schuif)
    elif g["soort"] == "lantaarnglas":
        v, nn, idx, kl, uv2 = vorm(int(g["vorm"]))
        m = driehoeken("lantaarnglas", v, idx)
        m.materials.append(gloei("lantaarnglas", (1.0, 0.50, 0.15), 7.0))
        ob = bpy.data.objects.new("lantaarnglas", m)
        ob.matrix_world = Matrix(NAAR_B @ mat4(g["xf"]))
        ob.visible_shadow = ob.visible_diffuse = False
        voeg_toe(ob, "lantaarns")
    elif g["soort"] == "ijs":
        xf = mat4(g["xf"])
        if D.get("eilanden"):
            v = [(-46, -19, 0), (46, -19, 0), (46, 19, 0), (-46, 19, 0)]
        else:
            rx, rz = xf[0, 0] * 1.12, xf[2, 2] * 1.12
            v = [(math.cos(a) * rx, math.sin(a) * rz, 0) for a in np.linspace(0, 2 * np.pi, 64, endpoint=False)]
        m = maak_mesh("ijs", v, [tuple(range(len(v)))])
        m.materials.append(watermateriaal() if D.get("open_water") else ijsmateriaal())
        ob = bpy.data.objects.new("ijs", m)
        ob.location = (xf[0, 3], -xf[2, 3], xf[1, 3])
        voeg_toe(ob)
for i, r in enumerate(RAMEN):
    kamer(i, *r)
spullen()
grond()
licht()
lampjes(schuif)

van, naar, hoek = D["standen"][A.stand - 1]
cam = bpy.data.cameras.new("cam")
cam.sensor_fit = "VERTICAL"
cam.angle = math.radians(hoek)
cam.clip_end = 400
co = bpy.data.objects.new("cam", cam)
a, b = (Vector(NAAR_B[:3, :3] @ np.array(q)) for q in (van, naar))
co.location = a
co.rotation_euler = (b - a).to_track_quat("-Z", "Y").to_euler()
voeg_toe(co)
scene.camera = co

scene.render.engine = "CYCLES"
c = scene.cycles
c.device = "CPU"
c.samples = A.stralen
c.use_adaptive_sampling = True
c.adaptive_threshold = 0.012
c.use_denoising = False
c.max_bounces, c.diffuse_bounces, c.glossy_bounces, c.transmission_bounces, c.transparent_max_bounces = 7, 4, 3, 3, 24
c.sample_clamp_indirect = 4.0
c.sample_clamp_direct = 0.0
c.caustics_reflective = c.caustics_refractive = False
c.use_light_tree = True
r = scene.render
r.resolution_x, r.resolution_y, r.resolution_percentage = A.maat, A.maat * 9 // 16, 100
r.film_transparent = True
r.threads_mode, r.threads = "FIXED", A.draden
r.use_persistent_data = False
laag.use_pass_z = True
laag.use_pass_diffuse_color = True
laag.use_pass_normal = True
laag.cycles.denoising_store_passes = True
r.filepath = str(MAP / f"{A.thema}_{A.stand}_klad.png")


if A.uitsnede:
    x0, y0, x1, y1 = (float(w) for w in A.uitsnede.split(","))
    r.use_border = r.use_crop_to_border = True
    r.border_min_x, r.border_max_x, r.border_min_y, r.border_max_y = x0, x1, 1 - y1, 1 - y0


def ruisfilter():
    """Elke lichtgroep apart ontkorrelen en alles in een exr met lagen bewaren."""
    ng = bpy.data.node_groups.new("na", "CompositorNodeTree")
    scene.compositing_node_group = ng
    rl = ng.nodes.new("CompositorNodeRLayers")
    rl.scene = scene
    f = ng.nodes.new("CompositorNodeOutputFile")
    f.directory = str(MAP)
    f.file_name = f"{A.thema}_{A.stand}_" + ("stuk" if A.uitsnede else "ruw")
    f.format.media_type = "MULTI_LAYER_IMAGE"
    f.format.file_format = "OPEN_EXR_MULTILAYER"
    f.format.color_depth = "16"
    for n in GROEPEN:
        d = ng.nodes.new("CompositorNodeDenoise")
        ng.links.new(rl.outputs["Combined_" + n], d.inputs["Image"])
        ng.links.new(rl.outputs["Denoising Albedo"], d.inputs["Albedo"])
        ng.links.new(rl.outputs["Denoising Normal"], d.inputs["Normal"])
        f.file_output_items.new("RGBA", n)
        ng.links.new(d.outputs[0], f.inputs[n])
    for n, soort, van in (("alfa", "FLOAT", "Alpha"), ("diepte", "FLOAT", "Depth"), ("basis", "RGBA", "Diffuse Color"), ("normaal", "VECTOR", "Normal")):
        f.file_output_items.new(soort, n)
        ng.links.new(rl.outputs[van], f.inputs[n])


ruisfilter()
if A.raak:                                                      # wat staat er op deze plek in beeld?
    laag.update()
    dg = bpy.context.evaluated_depsgraph_get()
    for q in A.raak.split(";"):
        fx, fy = (float(w) for w in q.split(","))
        t = math.tan(cam.angle / 2)
        d = co.matrix_world.to_3x3() @ Vector(((fx * 2 - 1) * t * 16 / 9, (1 - fy * 2) * t, -1))
        ok, plek, _, _, ob, _ = scene.ray_cast(dg, co.matrix_world.translation, d.normalized())
        print("RAAK", q, ob.name if ok else None, tuple(round(w, 2) for w in plek))
    sys.exit()
if A.bewaar:
    bpy.ops.wm.save_as_mainfile(filepath=str(MAP / f"{A.thema}.blend"))
bpy.ops.render.render(write_still=True)
print("KLAAR", A.thema)
