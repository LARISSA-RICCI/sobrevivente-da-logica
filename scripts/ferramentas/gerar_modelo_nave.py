#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Gera o modelo 3D da nave da Lex (casco esculpido em low-poly, não caixas).

Saída (pronta para o Godot importar):
  assets/modelos/nave/nave_lex.obj
  assets/modelos/nave/nave_lex.mtl
  assets/modelos/nave/nave_casco.png      (painéis / rebites)
  assets/modelos/nave/nave_capota.obj     (bolha de vidro, malha à parte)
  assets/modelos/nave/anexos.json         (posições: Lex, motores, canhão)
  assets/modelos/nave/chama_motor.png     (textura da chama)

Uso:
  python3 scripts/ferramentas/gerar_modelo_nave.py
"""
from __future__ import annotations

import json
import math
from dataclasses import dataclass, field
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RAIZ = Path(__file__).resolve().parents[2]
PASTA = RAIZ / "assets" / "modelos" / "nave"

PI = math.pi
TAU = 2 * PI


def V(*a):
    return np.array(a, dtype=np.float64)


def norm(v):
    n = np.linalg.norm(v)
    return v if n < 1e-12 else v / n


def lerp(a, b, t):
    return a * (1.0 - t) + b * t


# ---------------------------------------------------------------------------
# Construtor de malha
# ---------------------------------------------------------------------------
@dataclass
class Malha:
    nome: str
    material: str
    verts: list = field(default_factory=list)
    uvs: list = field(default_factory=list)
    faces: list = field(default_factory=list)  # triples of vert indices

    def add(self, p, uv=(0.0, 0.0)) -> int:
        self.verts.append(np.array(p, dtype=np.float64))
        self.uvs.append((float(uv[0]), float(uv[1])))
        return len(self.verts) - 1

    def add_many(self, pts, uvs=None) -> list:
        idx = []
        for i, p in enumerate(pts):
            uv = uvs[i] if uvs is not None else (0.0, 0.0)
            idx.append(self.add(p, uv))
        return idx

    def tri(self, a, b, c):
        self.faces.append((a, b, c))

    def quad(self, a, b, c, d):
        # a-b-c-d, CCW visto de fora
        self.tri(a, b, c)
        self.tri(a, c, d)

    def fan(self, centro, anel, fechar=True, invertido=False):
        n = len(anel)
        fim = n if fechar else n - 1
        for i in range(fim):
            a, b = anel[i], anel[(i + 1) % n]
            if invertido:
                self.tri(centro, b, a)
            else:
                self.tri(centro, a, b)

    def loft(self, aneis: list, fechado=True):
        """aneis: lista de listas de índices, todos do mesmo tamanho."""
        n = len(aneis[0])
        for s in range(len(aneis) - 1):
            a, b = aneis[s], aneis[s + 1]
            for i in range(n if fechado else n - 1):
                i2 = (i + 1) % n
                self.quad(a[i], a[i2], b[i2], b[i])

    def normals(self):
        nrm = [V(0, 0, 0) for _ in self.verts]
        for a, b, c in self.faces:
            fn = np.cross(self.verts[b] - self.verts[a], self.verts[c] - self.verts[a])
            nrm[a] += fn
            nrm[b] += fn
            nrm[c] += fn
        return [norm(n) for n in nrm]


# ---------------------------------------------------------------------------
# Seção da fuselagem (elipse com barriga achatada e dorso um pouco em crista)
# ---------------------------------------------------------------------------
def secao(half_w, half_h, y0, z, n=24, poço=0.0):
    """poço: 0..1, afunda o dorso para o cockpit."""
    pts, uvs = [], []
    for i in range(n):
        t = TAU * i / n  # 0 = +X, CCW
        c, s = math.cos(t), math.sin(t)
        # barriga mais achatada
        if s < 0:
            s = s * 0.78
        x = half_w * c
        y = half_h * s
        # crista suave no dorso
        if s > 0:
            y += 0.12 * half_h * (s ** 2)
            if poço > 0:
                # afunda o topo (perto de s=1) formando o poço do cockpit
                w = max(0.0, s) ** 2
                y -= poço * half_h * 1.35 * w
        pts.append(V(x, y0 + y, z))
        uvs.append((i / n, (z + 1.3) / 2.6))
    return pts, uvs


def tubo(malha: Malha, centros, raios, n=14, u_tile=1.0, cap_ini=False, cap_fim=False, v0=0.0, v1=1.0):
    """Tubo ao longo de uma lista de centros (e raios)."""
    aneis = []
    m = len(centros)
    # eixos
    for i, (c, r) in enumerate(zip(centros, raios)):
        if i < m - 1:
            eixo = norm(centros[i + 1] - c)
        else:
            eixo = norm(c - centros[i - 1])
        # referencial
        aux = V(0, 1, 0) if abs(eixo[1]) < 0.9 else V(1, 0, 0)
        lado = norm(np.cross(eixo, aux))
        cima = norm(np.cross(lado, eixo))
        pts, uvs = [], []
        v = lerp(v0, v1, i / max(m - 1, 1))
        for k in range(n):
            ang = TAU * k / n
            p = c + r * (math.cos(ang) * lado + math.sin(ang) * cima)
            pts.append(p)
            uvs.append((k / n * u_tile, v))
        aneis.append(malha.add_many(pts, uvs))
    malha.loft(aneis, fechado=True)
    if cap_ini:
        c0 = malha.add(centros[0], (0.5, 0.5))
        malha.fan(c0, aneis[0], invertido=True)
    if cap_fim:
        c1 = malha.add(centros[-1], (0.5, 0.5))
        malha.fan(c1, aneis[-1], invertido=False)
    return aneis


def grade_asa(malha: Malha, cantos, espessuras, nu=8, nv=5, uv_rect=(0, 0, 1, 1)):
    """
    cantos: 4 pontos do plano da asa (raiz-leading, tip-leading, tip-trailing, raiz-trailing).
    espessuras: (raiz, ponta) — a seção é uma gota achatada.
    """
    rl, tl, tt, rt = [np.array(p, dtype=np.float64) for p in cantos]
    er, et = espessuras
    # direção "cima" da asa: normal do planform
    nrm = norm(np.cross(tl - rl, rt - rl))
    # grade: u 0=raiz -> 1=ponta, v 0=leading -> 1=trailing
    # cada estação v tem um aerofólio de 2*nv pontos? Mais simples: extrusão
    # de um aerofólio fino (cima e baixo) ao longo da envergadura.
    # aerofólio: elipse achatada no sentido da corda.
    aneis = []
    for i in range(nu + 1):
        tu = i / nu
        leading = lerp(rl, tl, tu)
        trailing = lerp(rt, tt, tu)
        e = lerp(er, et, tu)
        corda = trailing - leading
        # anel: pontos no aerofólio (começa no bordo de ataque, vai pelo extradorso,
        # volta pelo intradorso)
        nsec = 12
        pts, uvs = [], []
        for k in range(nsec):
            a = TAU * k / nsec
            # x local: 0 no leading, 1 no trailing  (cos de 0 está em leading)
            # usamos um aerofólio tipo "gota": mais grosso a 25% da corda
            ca = (1 - math.cos(a)) * 0.5  # 0..1..0  (0 e 0.5? cos 0=1 -> 0, cos pi=-1 -> 1)
            # a=0: leading, a=pi: trailing, a=0..pi: cima (sin>=0), a=pi..2pi: baixo
            slim = math.sin(a)
            # perfil um pouco mais grosso atrás do bordo de ataque
            thick = e * math.sin(ca * PI)  # 0 nas pontas da corda
            p = leading + corda * ca + nrm * (slim * thick)
            u0, v0, u1, v1 = uv_rect
            pts.append(p)
            uvs.append((lerp(u0, u1, tu), lerp(v0, v1, ca if slim >= 0 else 1.0 - ca)))
        aneis.append(malha.add_many(pts, uvs))
    malha.loft(aneis, fechado=True)
    return aneis


def elipsoide_faixa(malha: Malha, centro, raios, nu=16, nv=10, phi0=0.0, phi1=PI, fechar_polos=True):
    """Faixa de elipsoide. phi 0 = +Y (topo), PI = -Y."""
    cx, cy, cz = centro
    rx, ry, rz = raios
    aneis = []
    for j in range(nv + 1):
        t = j / nv
        phi = lerp(phi0, phi1, t)
        sp, cp = math.sin(phi), math.cos(phi)
        pts, uvs = [], []
        for i in range(nu):
            th = TAU * i / nu
            x = cx + rx * sp * math.cos(th)
            y = cy + ry * cp
            z = cz + rz * sp * math.sin(th)
            pts.append(V(x, y, z))
            uvs.append((i / nu, t))
        aneis.append(malha.add_many(pts, uvs))
    malha.loft(aneis, fechado=True)
    if fechar_polos:
        if abs(phi0) < 1e-4:
            polo = malha.add(V(cx, cy + ry, cz), (0.5, 0.0))
            malha.fan(polo, aneis[0], invertido=True)
        if abs(phi1 - PI) < 1e-4:
            polo = malha.add(V(cx, cy - ry, cz), (0.5, 1.0))
            malha.fan(polo, aneis[-1], invertido=False)
    return aneis


# ---------------------------------------------------------------------------
# Textura de painéis
# ---------------------------------------------------------------------------
def gerar_textura_casco(caminho: Path):
    n = 512
    img = Image.new("RGB", (n, n), (62, 36, 98))
    d = ImageDraw.Draw(img)
    # variação suave de painéis
    rng = np.random.RandomState(77)
    for gy in range(0, n, 32):
        for gx in range(0, n, 64):
            tom = 54 + int(rng.randint(0, 28))
            d.rectangle([gx + 1, gy + 1, gx + 62, gy + 30], fill=(tom, int(tom * 0.58), int(tom * 1.15)))
    # linhas de painel (escuras)
    linha = (28, 16, 44)
    for y in range(0, n, 32):
        d.line([(0, y), (n, y)], fill=linha, width=2)
    for x in range(0, n, 64):
        d.line([(x, 0), (x, n)], fill=linha, width=2)
    # alguns filetes dourados horizontais
    ouro = (200, 154, 58)
    for y in (96, 256, 416):
        d.line([(0, y), (n, y)], fill=ouro, width=2)
    # rebites
    rebite = (90, 62, 120)
    for y in range(16, n, 32):
        for x in range(16, n, 16):
            d.ellipse([x - 1, y - 1, x + 1, y + 1], fill=rebite)
    # vinheta leve
    img = img.filter(ImageFilter.SMOOTH)
    img.save(caminho)


def gerar_textura_chama(caminho: Path):
    n = 128
    img = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    px = img.load()
    cx = cy = (n - 1) * 0.5
    for y in range(n):
        for x in range(n):
            dx = (x - cx) / cx
            dy = (y - cy) / cy
            # alongado no Y (a chama no quad)
            r = math.sqrt(dx * dx + dy * dy * 0.45)
            a = max(0.0, 1.0 - r)
            a = a * a
            # núcleo ciano-branco, borda laranja
            if r < 0.25:
                c = (255, 250, 230)
            elif r < 0.55:
                t = (r - 0.25) / 0.3
                c = (
                    int(lerp(255, 255, t)),
                    int(lerp(250, 140, t)),
                    int(lerp(230, 40, t)),
                )
            else:
                c = (255, 90, 30)
            px[x, y] = (c[0], c[1], c[2], int(255 * a))
    img.save(caminho)


# ---------------------------------------------------------------------------
# A nave
# ---------------------------------------------------------------------------
def construir():
    casco = Malha("Casco", "casco")
    escuro = Malha("Escuro", "escuro")
    dourado = Malha("Dourado", "dourado")
    ciano = Malha("Ciano", "ciano")
    motor_aro = Malha("MotorAro", "motor_aro")
    motor_glow = Malha("MotorGlow", "motor_glow")
    assento = Malha("Assento", "assento")
    capota = Malha("Capota", "vidro")
    aro_cockpit = Malha("AroCockpit", "dourado")

    N = 24

    # ---- fuselagem loftada (nariz afiado → corpo → cauda) ----
    # z de -1.28 (nariz, -Z = frente) a +1.12 (cauda)
    # poço do cockpit entre z ~ -0.48 e +0.12
    estacoes = [
        # z,    hw,    hh,    y0,   poco
        (-1.28, 0.012, 0.010, 0.20, 0.0),
        (-1.16, 0.055, 0.042, 0.195, 0.0),
        (-1.00, 0.10,  0.075, 0.19, 0.0),
        (-0.82, 0.145, 0.105, 0.195, 0.0),
        (-0.62, 0.185, 0.125, 0.205, 0.05),
        (-0.42, 0.215, 0.135, 0.21, 0.55),
        (-0.22, 0.240, 0.142, 0.215, 0.85),
        (-0.04, 0.255, 0.148, 0.215, 0.80),
        ( 0.16, 0.265, 0.150, 0.21, 0.40),
        ( 0.36, 0.258, 0.142, 0.205, 0.05),
        ( 0.56, 0.240, 0.132, 0.20, 0.0),
        ( 0.76, 0.215, 0.120, 0.195, 0.0),
        ( 0.94, 0.185, 0.108, 0.19, 0.0),
        ( 1.10, 0.155, 0.095, 0.185, 0.0),
    ]
    aneis = []
    for z, hw, hh, y0, poco in estacoes:
        pts, uvs = secao(hw, hh, y0, z, n=N, poço=poco)
        aneis.append(casco.add_many(pts, uvs))
    casco.loft(aneis, fechado=True)
    # tampa do nariz
    nariz = casco.add(V(0.0, 0.20, -1.32), (0.5, 0.0))
    casco.fan(nariz, aneis[0], invertido=True)
    # tampa da cauda (um pouco recuada, os motores saem daqui)
    cauda = escuro.add(V(0.0, 0.185, 1.12), (0.5, 1.0))
    # replica o último anel no material escuro para fechar
    ultimo_pts = [casco.verts[i] for i in aneis[-1]]
    ultimo_uvs = [casco.uvs[i] for i in aneis[-1]]
    anel_fim = escuro.add_many(ultimo_pts, ultimo_uvs)
    escuro.fan(cauda, anel_fim, invertido=False)

    # filete dourado no dorso (uma fita estreita do nariz à cauda)
    # usamos os vértices "do topo" (índice que aponta +Y ≈ N/4)
    # mais fácil: um tubo fino no dorso
    topo = []
    for z, hw, hh, y0, poco in estacoes[1:-1]:
        y_topo = y0 + hh * (0.78 if poco < 0.3 else 0.45)
        if poco > 0.4:
            continue  # interrompe no cockpit
        topo.append(V(0.0, y_topo + 0.01, z))
    if len(topo) >= 2:
        tubo(dourado, topo, [0.012] * len(topo), n=8, cap_ini=True, cap_fim=True)

    # ---- canhão / nariz dourado ----
    canhao_z0, canhao_z1 = -1.18, -1.38
    tubo(
        dourado,
        [V(0.0, 0.155, canhao_z0), V(0.0, 0.150, canhao_z1)],
        [0.035, 0.022],
        n=10,
        cap_ini=False,
        cap_fim=True,
    )
    # anel ciano na boca do canhão
    tubo(
        ciano,
        [V(0.0, 0.150, canhao_z1 - 0.01), V(0.0, 0.150, canhao_z1 - 0.03)],
        [0.024, 0.018],
        n=10,
        cap_ini=False,
        cap_fim=True,
    )

    # ---- tomadas de ar laterais (escapas esculpidas) ----
    for sinal in (-1.0, 1.0):
        centros = [
            V(sinal * 0.20, 0.16, -0.15),
            V(sinal * 0.28, 0.15, 0.15),
            V(sinal * 0.26, 0.14, 0.45),
        ]
        tubo(escuro, centros, [0.055, 0.070, 0.048], n=10, cap_ini=True, cap_fim=True)

    # ---- asas em flecha (cranked), com diedro leve ----
    diedro = math.radians(9)
    def p_asa(x, y, z):
        # aplica diedro em torno de Z
        cy, cz = y, z
        # rotaciona (y,x) ... diedro: sobe a ponta
        ang = diedro * (1 if x > 0 else -1)
        # na verdade diedro é rotação em torno de Z: (x,y) -> ...
        # mais simples: adiciona y proporcional a |x|
        return V(x, y + math.tan(diedro) * abs(x), z)

    # asa esquerda e direita
    for sinal in (-1.0, 1.0):
        # planform (metros)
        raiz_l = p_asa(sinal * 0.20, 0.20, -0.08)   # leading root
        ponta_l = p_asa(sinal * 1.28, 0.18, 0.38)    # leading tip (flecha)
        ponta_t = p_asa(sinal * 1.26, 0.18, 0.72)    # trailing tip
        raiz_t = p_asa(sinal * 0.20, 0.19, 0.58)     # trailing root
        if sinal < 0:
            # lado esquerdo: inverter a ordem para normal apontar para cima
            grade_asa(casco, [raiz_l, ponta_l, ponta_t, raiz_t], (0.045, 0.014), nu=9, nv=5,
                      uv_rect=(0.0, 0.0, 1.0, 0.5))
        else:
            grade_asa(casco, [raiz_l, ponta_l, ponta_t, raiz_t], (0.045, 0.014), nu=9, nv=5,
                      uv_rect=(0.0, 0.5, 1.0, 1.0))
        # bordo de ataque dourado (tubo fino)
        tubo(
            dourado,
            [raiz_l, lerp(raiz_l, ponta_l, 0.45), ponta_l],
            [0.016, 0.014, 0.010],
            n=8,
            cap_ini=True,
            cap_fim=True,
        )
        # luz de ponta ciano
        elipsoide_faixa(ciano, ponta_l + V(sinal * 0.03, 0.0, 0.0), (0.035, 0.028, 0.040), nu=10, nv=6)
        # filete dourado no extradorso (faixa)
        tubo(
            dourado,
            [
                lerp(raiz_l, raiz_t, 0.35) + V(0, 0.02, 0),
                lerp(ponta_l, ponta_t, 0.35) + V(0, 0.015, 0),
            ],
            [0.010, 0.007],
            n=6,
            cap_ini=True,
            cap_fim=True,
        )

    # small canards perto do nariz, para a silhueta ficar mais "nave de verdade"
    for sinal in (-1.0, 1.0):
        rl = V(sinal * 0.10, 0.20, -0.85)
        tl = V(sinal * 0.42, 0.22, -0.72)
        tt = V(sinal * 0.40, 0.22, -0.55)
        rt = V(sinal * 0.10, 0.20, -0.62)
        grade_asa(casco, [rl, tl, tt, rt], (0.018, 0.008), nu=5)
        tubo(dourado, [rl, tl], [0.008, 0.006], n=6, cap_ini=True, cap_fim=True)

    # ---- estabilizador vertical ----
    # placa esculpida (não um box): seção em gota, afina na ponta
    raiz_frente = V(0.0, 0.28, 0.55)
    raiz_tras = V(0.0, 0.26, 0.95)
    ponta_frente = V(0.0, 0.62, 0.78)
    ponta_tras = V(0.0, 0.60, 0.98)
    # duas faces (esquerda/direita) com espessura
    e0, e1 = 0.018, 0.008
    def estab(malha, sinal):
        a = raiz_frente + V(sinal * e0, 0, 0)
        b = ponta_frente + V(sinal * e1, 0, 0)
        c = ponta_tras + V(sinal * e1, 0, 0)
        d = raiz_tras + V(sinal * e0, 0, 0)
        ia, ib, ic, id_ = malha.add(a, (0, 0)), malha.add(b, (1, 0)), malha.add(c, (1, 1)), malha.add(d, (0, 1))
        if sinal > 0:
            malha.quad(ia, ib, ic, id_)
        else:
            malha.quad(ia, id_, ic, ib)
    estab(escuro, 1.0)
    estab(escuro, -1.0)
    # bordas (fechar a placa)
    pares = [
        (raiz_frente, ponta_frente, e0, e1),
        (ponta_frente, ponta_tras, e1, e1),
        (ponta_tras, raiz_tras, e1, e0),
        (raiz_tras, raiz_frente, e0, e0),
    ]
    for p0, p1, ra, rb in pares:
        a = escuro.add(p0 + V(ra, 0, 0), (0, 0))
        b = escuro.add(p0 + V(-ra, 0, 0), (1, 0))
        c = escuro.add(p1 + V(-rb, 0, 0), (1, 1))
        d = escuro.add(p1 + V(rb, 0, 0), (0, 1))
        escuro.quad(a, b, c, d)
    # bordo de ataque dourado do estabilizador
    tubo(dourado, [raiz_frente, ponta_frente], [0.012, 0.007], n=6, cap_ini=True, cap_fim=True)

    # ---- motores gêmeos (naceles + bocal) ----
    # posições de anexo (mundo do modelo)
    motores = []
    for sinal in (-1.0, 1.0):
        eixo_x = sinal * 0.28
        y = 0.10
        z0, z1 = 0.70, 1.22
        centros = [
            V(eixo_x, y, z0),
            V(eixo_x, y, 0.95),
            V(eixo_x, y, z1),
        ]
        # carenagem
        tubo(escuro, centros, [0.095, 0.100, 0.088], n=14, cap_ini=True, cap_fim=False)
        # lábio dourado
        tubo(
            dourado,
            [V(eixo_x, y, z1 - 0.02), V(eixo_x, y, z1 + 0.01)],
            [0.090, 0.078],
            n=14,
            cap_ini=False,
            cap_fim=False,
        )
        # anel interno ciano
        tubo(
            ciano,
            [V(eixo_x, y, z1 + 0.005), V(eixo_x, y, z1 + 0.025)],
            [0.070, 0.060],
            n=12,
            cap_ini=False,
            cap_fim=False,
        )
        # núcleo brilhante (o "fogo" sólido, no fundo do bocal)
        elipsoide_faixa(motor_glow, V(eixo_x, y, z1 - 0.02), (0.055, 0.055, 0.04), nu=12, nv=6)
        motores.append({"x": eixo_x, "y": y, "z": z1 + 0.02})

    # ---- assento de piloto (concha + encosto + apoio de cabeça) ----
    # Concha em U, aberta para -Z (frente da nave). O encosto e o apoio
    # de cabeça ficam visíveis ATRÁS da Lex.
    def caixa_malha(malha, centro, size, uv=(0.5, 0.5)):
        cx, cy, cz = centro
        hx, hy, hz = size[0] / 2, size[1] / 2, size[2] / 2
        def p(x, y, z):
            return malha.add(V(cx + x, cy + y, cz + z), uv)
        v = {
            "lbn": p(-hx, -hy, -hz),
            "rbn": p(hx, -hy, -hz),
            "rtn": p(hx, hy, -hz),
            "ltn": p(-hx, hy, -hz),
            "lbf": p(-hx, -hy, hz),
            "rbf": p(hx, -hy, hz),
            "rtf": p(hx, hy, hz),
            "ltf": p(-hx, hy, hz),
        }
        malha.quad(v["lbn"], v["rbn"], v["rtn"], v["ltn"])
        malha.quad(v["rbf"], v["lbf"], v["ltf"], v["rtf"])
        malha.quad(v["ltn"], v["rtn"], v["rtf"], v["ltf"])
        malha.quad(v["lbf"], v["rbf"], v["rbn"], v["lbn"])
        malha.quad(v["lbf"], v["lbn"], v["ltn"], v["ltf"])
        malha.quad(v["rbn"], v["rbf"], v["rtf"], v["rtn"])

    def placa_curva(malha, y0, y1, z0, z1, largura, bolha, espessura, ny=6, nx=10):
        """Placa vertical levemente reclinada, côncava para -Z (abraça a piloto)."""
        frente, tras = [], []
        for j in range(ny + 1):
            ty = j / ny
            y = lerp(y0, y1, ty)
            zc = lerp(z0, z1, ty)
            anel_f, anel_t = [], []
            uvs_f, uvs_t = [], []
            pts_f, pts_t = [], []
            for i in range(nx + 1):
                tx = i / nx
                x = lerp(-largura / 2, largura / 2, tx)
                # côncavo: o centro vai para +Z (para trás), as laterais vêm para a frente
                nz = zc - bolha * (1.0 - (2 * tx - 1) ** 2)
                pts_f.append(V(x, y, nz))
                pts_t.append(V(x, y, nz + espessura))
                uvs_f.append((tx, ty))
                uvs_t.append((tx, ty))
            frente.append(malha.add_many(pts_f, uvs_f))
            tras.append(malha.add_many(pts_t, uvs_t))
        malha.loft(frente, fechado=False)
        # o lado de trás com winding invertido
        for s in range(len(tras) - 1):
            a, b = tras[s], tras[s + 1]
            for i in range(nx):
                malha.quad(a[i + 1], a[i], b[i], b[i + 1])
        # bordas laterais, topo e base
        for s in range(ny):
            malha.quad(frente[s][0], tras[s][0], tras[s + 1][0], frente[s + 1][0])
            malha.quad(frente[s][-1], frente[s + 1][-1], tras[s + 1][-1], tras[s][-1])
        for i in range(nx):
            malha.quad(frente[0][i], frente[0][i + 1], tras[0][i + 1], tras[0][i])
            malha.quad(frente[-1][i + 1], frente[-1][i], tras[-1][i], tras[-1][i + 1])
        return frente, tras

    # almofada do assento
    elipsoide_faixa(assento, (0.0, 0.175, 0.00), (0.13, 0.045, 0.11), nu=14, nv=8, phi0=0.0, phi1=PI)
    # encosto baixo (lombar): a câmera de trás vê a Lex POR CIMA dele.
    # Se o encosto fosse alto e sólido, esconderia a piloto no close-up.
    placa_curva(assento, y0=0.20, y1=0.30, z0=0.08, z1=0.11, largura=0.26, bolha=0.045, espessura=0.045, ny=4, nx=10)
    # apoio de cabeça pequeno, na nuca — o cabelo aparece em volta
    elipsoide_faixa(assento, (0.0, 0.50, 0.13), (0.07, 0.035, 0.028), nu=10, nv=6)
    # laterais da concha (bolsters) — emolduram o tronco, sem tapar a cabeça
    for sinal in (-1.0, 1.0):
        tubo(
            assento,
            [V(sinal * 0.125, 0.20, 0.07), V(sinal * 0.135, 0.30, 0.05), V(sinal * 0.125, 0.36, 0.08)],
            [0.028, 0.030, 0.022],
            n=10,
            cap_ini=True,
            cap_fim=True,
        )
    # filete dourado nas laterais e no apoio de cabeça
    tubo(dourado, [V(-0.13, 0.22, 0.06), V(-0.13, 0.36, 0.09)], [0.007, 0.007], n=6, cap_ini=True, cap_fim=True)
    tubo(dourado, [V(0.13, 0.22, 0.06), V(0.13, 0.36, 0.09)], [0.007, 0.007], n=6, cap_ini=True, cap_fim=True)
    tubo(dourado, [V(-0.06, 0.525, 0.13), V(0.0, 0.535, 0.135), V(0.06, 0.525, 0.13)], [0.006, 0.007, 0.006], n=6, cap_ini=True, cap_fim=True)

    # ---- painel / console à frente da Lex, com telas e manche ----
    # corpo do painel (cunha baixa, ligeiramente inclinada)
    caixa_malha(escuro, V(0.0, 0.20, -0.30), (0.30, 0.06, 0.14))
    caixa_malha(escuro, V(0.0, 0.235, -0.28), (0.28, 0.03, 0.10))
    # filete dourado na borda
    tubo(dourado, [V(-0.15, 0.23, -0.23), V(0.15, 0.23, -0.23)], [0.007, 0.007], n=6, cap_ini=True, cap_fim=True)
    # telas brilhantes (ciano) — levemente voltadas para a piloto / câmera
    caixa_malha(ciano, V(-0.07, 0.255, -0.28), (0.09, 0.012, 0.06))
    caixa_malha(ciano, V(0.07, 0.255, -0.28), (0.09, 0.012, 0.06))
    # manche: haste + bola, no alcance das mãos
    tubo(
        escuro,
        [V(0.0, 0.23, -0.18), V(0.0, 0.32, -0.14)],
        [0.012, 0.010],
        n=8,
        cap_ini=True,
        cap_fim=False,
    )
    elipsoide_faixa(dourado, (0.0, 0.335, -0.135), (0.028, 0.028, 0.028), nu=10, nv=6)
    # pequeno aro ciano no manche
    tubo(ciano, [V(0.0, 0.30, -0.145), V(0.0, 0.312, -0.14)], [0.014, 0.014], n=8)

    # ---- aro dourado do cockpit (elipse no plano do poço) ----
    # anel em torno da junta da capota
    n_aro = 20
    aro1, aro2 = [], []
    for i in range(n_aro):
        th = TAU * i / n_aro
        x = 0.195 * math.cos(th)
        z = -0.12 + 0.28 * math.sin(th)
        y1 = 0.34 + 0.02 * math.cos(th * 2)  # leve variação
        y2 = y1 + 0.025
        # mais alto nas laterais? o aro acompanha a borda do poço
        aro1.append(V(x, y1, z))
        aro2.append(V(x * 1.06, y2, z))
    i1 = aro_cockpit.add_many(aro1, [(i / n_aro, 0.0) for i in range(n_aro)])
    i2 = aro_cockpit.add_many(aro2, [(i / n_aro, 1.0) for i in range(n_aro)])
    # liga os dois anéis
    for i in range(n_aro):
        i2i = (i + 1) % n_aro
        aro_cockpit.quad(i1[i], i1[i2i], i2[i2i], i2[i])

    # ---- capota de vidro (meia-elipsoide, só a parte de cima + laterais) ----
    # centro um pouco acima do poço; alongada em Z
    elipsoide_faixa(
        capota,
        centro=(0.0, 0.32, -0.12),
        raios=(0.22, 0.30, 0.38),
        nu=20,
        nv=10,
        phi0=0.0,
        phi1=PI * 0.62,
        fechar_polos=True,
    )

    anexos = {
        "lex": {"x": 0.0, "y": 0.38, "z": -0.02},
        "assento": {"x": 0.0, "y": 0.22, "z": 0.10},
        "manche": {"x": 0.0, "y": 0.335, "z": -0.135},
        "canhao": {"x": 0.0, "y": 0.15, "z": -1.38},
        "motores": motores,
        "comprimento": 2.70,
        "envergadura": 2.64,
    }
    return {
        "opacos": [casco, escuro, dourado, ciano, motor_aro, assento, aro_cockpit],
        "glow": [motor_glow],
        "vidro": [capota],
        "anexos": anexos,
    }


# ---------------------------------------------------------------------------
# Exportação OBJ
# ---------------------------------------------------------------------------
MATERIAIS = {
    "casco": dict(Kd=(0.42, 0.25, 0.62), Ks=(0.35, 0.32, 0.40), Ns=40, map="nave_casco.png"),
    "escuro": dict(Kd=(0.16, 0.09, 0.26), Ks=(0.20, 0.18, 0.24), Ns=30, map=None),
    "dourado": dict(Kd=(0.91, 0.72, 0.29), Ks=(0.55, 0.48, 0.25), Ns=70, map=None),
    "ciano": dict(Kd=(0.35, 0.85, 1.0), Ks=(0.4, 0.7, 0.8), Ns=80, map=None, Ke=(0.2, 0.6, 0.8)),
    "motor_aro": dict(Kd=(0.12, 0.10, 0.16), Ks=(0.3, 0.3, 0.3), Ns=50, map=None),
    "motor_glow": dict(Kd=(1.0, 0.7, 0.3), Ks=(0, 0, 0), Ns=10, map=None, Ke=(1.0, 0.6, 0.2)),
    "assento": dict(Kd=(0.28, 0.12, 0.38), Ks=(0.18, 0.12, 0.22), Ns=25, map=None),
    "vidro": dict(Kd=(0.45, 0.85, 1.0), Ks=(0.8, 0.9, 1.0), Ns=120, map=None, d=0.32),
}


def escrever_mtl(caminho: Path):
    linhas = ["# materiais da nave da Lex", ""]
    for nome, m in MATERIAIS.items():
        linhas.append(f"newmtl {nome}")
        linhas.append(f"Kd {m['Kd'][0]:.4f} {m['Kd'][1]:.4f} {m['Kd'][2]:.4f}")
        linhas.append(f"Ks {m['Ks'][0]:.4f} {m['Ks'][1]:.4f} {m['Ks'][2]:.4f}")
        linhas.append(f"Ns {m['Ns']}")
        if m.get("Ke"):
            linhas.append(f"Ke {m['Ke'][0]:.4f} {m['Ke'][1]:.4f} {m['Ke'][2]:.4f}")
        if "d" in m:
            linhas.append(f"d {m['d']:.4f}")
            linhas.append("illum 4")
        else:
            linhas.append("illum 2")
        if m.get("map"):
            linhas.append(f"map_Kd {m['map']}")
        linhas.append("")
    caminho.write_text("\n".join(linhas), encoding="utf-8")


def escrever_obj(caminho: Path, malhas: list[Malha], mtl: str):
    linhas = [
        f"# {caminho.name} — nave da Lex",
        f"mtllib {mtl}",
        "",
    ]
    v_off = 0
    vt_off = 0
    vn_off = 0
    for m in malhas:
        if not m.faces:
            continue
        nrm = m.normals()
        linhas.append(f"o {m.nome}")
        linhas.append(f"usemtl {m.material}")
        linhas.append("s 1")
        for v in m.verts:
            linhas.append(f"v {v[0]:.6f} {v[1]:.6f} {v[2]:.6f}")
        for uv in m.uvs:
            linhas.append(f"vt {uv[0]:.6f} {uv[1]:.6f}")
        for n in nrm:
            linhas.append(f"vn {n[0]:.6f} {n[1]:.6f} {n[2]:.6f}")
        for a, b, c in m.faces:
            # OBJ é 1-based; v/vt/vn compartilham o mesmo índice local
            def f(i):
                return f"{i + 1 + v_off}/{i + 1 + vt_off}/{i + 1 + vn_off}"
            linhas.append(f"f {f(a)} {f(b)} {f(c)}")
        v_off += len(m.verts)
        vt_off += len(m.uvs)
        vn_off += len(nrm)
        linhas.append("")
    caminho.write_text("\n".join(linhas), encoding="utf-8")
    n_faces = sum(len(m.faces) for m in malhas)
    n_verts = sum(len(m.verts) for m in malhas)
    return n_verts, n_faces


def main():
    PASTA.mkdir(parents=True, exist_ok=True)
    gerar_textura_casco(PASTA / "nave_casco.png")
    gerar_textura_chama(PASTA / "chama_motor.png")
    dados = construir()
    escrever_mtl(PASTA / "nave_lex.mtl")
    vo, fo = escrever_obj(PASTA / "nave_lex.obj", dados["opacos"] + dados["glow"], "nave_lex.mtl")
    vv, fv = escrever_obj(PASTA / "nave_capota.obj", dados["vidro"], "nave_lex.mtl")
    (PASTA / "anexos.json").write_text(json.dumps(dados["anexos"], indent=2), encoding="utf-8")
    print(f"casco+detalhes: {vo} verts, {fo} tris")
    print(f"capota:         {vv} verts, {fv} tris")
    print(f"anexos:         {dados['anexos']}")
    print(f"escrito em {PASTA}")


if __name__ == "__main__":
    main()
