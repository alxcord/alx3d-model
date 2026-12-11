#!/usr/bin/env python3
"""
alx3d.py - transforma o .scad de uma peça em um STL validado.

Fluxo (um comando só):
  1. Renderiza cada parte do spec.yaml com o OpenSCAD.
  2. Gera as vistas: elevação, lateral, planta e 3D.
  3. Valida com trimesh: malha fechada, dimensões, mesa, paredes finas,
     partes soltas e balanços sem apoio.
  4. Escreve relatorio.md na pasta da peça, com aprovado/reprovado por item.

Uso:
  python tools/alx3d.py caminho/da/peca/spec.yaml
  python tools/alx3d.py spec.yaml --parte tampa      # só uma parte
  python tools/alx3d.py spec.yaml --sem-render       # usa o STL que já existe
  python tools/alx3d.py spec.yaml --forcar           # renderiza mesmo com STL atualizado
  python tools/alx3d.py spec.yaml --openscad "C:/Program Files/OpenSCAD/openscad.exe"

Sai com código 0 se tudo foi aprovado e 1 se algum item reprovou.
Não chama nenhuma API de IA.
"""

import argparse
import datetime
import os
import shutil
import subprocess
import sys
import time

import numpy as np
import trimesh
import yaml
import matplotlib

matplotlib.use("Agg")  # gera PNG sem precisar de tela
import matplotlib.pyplot as plt
from mpl_toolkits.mplot3d.art3d import Poly3DCollection

PASTA_TOOLS = os.path.dirname(os.path.abspath(__file__))

# Vistas geradas: (nome, elevação, azimute) da câmera
VISTAS = [
    ("elevacao", 0, -90),    # de frente, olhando ao longo de +Y
    ("lateral", 0, 0),       # lado direito
    ("planta", 90, -90),     # de cima
    ("3d_frente", 28, -50),
    ("3d_tras", 28, 130),
    ("3d_baixo", -35, -50),  # mostra a face apoiada na mesa
]

# Acima deste número de triângulos as vistas usam uma malha simplificada
# (só para desenhar; a validação usa sempre a malha completa)
MAX_FACES_VISTA = 150_000


# ---------------------------------------------------------------------
# Leitura de arquivos
# ---------------------------------------------------------------------

def ler_yaml(caminho):
    """Lê um arquivo YAML e devolve um dicionário."""
    with open(caminho, encoding="utf-8") as f:
        return yaml.safe_load(f)


def carregar_perfil(nome):
    """Carrega tools/perfis/<nome>.yaml."""
    return ler_yaml(os.path.join(PASTA_TOOLS, "perfis", nome + ".yaml"))


# ---------------------------------------------------------------------
# 1. Render com OpenSCAD
# ---------------------------------------------------------------------

def achar_openscad(indicado):
    """Devolve o executável do OpenSCAD ou encerra com uma mensagem clara."""
    candidatos = [indicado, os.environ.get("OPENSCAD"), "openscad",
                  r"C:\Program Files\OpenSCAD\openscad.exe",
                  "/Applications/OpenSCAD.app/Contents/MacOS/OpenSCAD"]
    for c in candidatos:
        if c and (shutil.which(c) or os.path.isfile(c)):
            return c
    sys.exit("OpenSCAD não encontrado. Instale ou passe --openscad <caminho>.")


def valor_openscad(v):
    """Converte um valor Python na sintaxe de -D do OpenSCAD."""
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, str):
        return '"%s"' % v
    return str(v)


def renderizar(openscad, scad, stl, parametros):
    """Roda o OpenSCAD e grava o STL. Devolve o tempo gasto em segundos."""
    cmd = [openscad, "-o", stl]
    for nome, valor in (parametros or {}).items():
        cmd += ["-D", "%s=%s" % (nome, valor_openscad(valor))]
    cmd.append(scad)
    print("  render:", " ".join(cmd))
    inicio = time.time()
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode != 0 or not os.path.isfile(stl):
        print(r.stderr[-2000:])
        sys.exit("Falha no OpenSCAD ao gerar " + stl)
    # regrava em STL binário: mesmo modelo, cerca de 4x menor que o ASCII
    trimesh.load(stl, force="mesh").export(stl, file_type="stl")
    return time.time() - inicio


# ---------------------------------------------------------------------
# 2. Vistas
# ---------------------------------------------------------------------

def malha_para_vista(mesh):
    """Reduz malhas muito grandes só para o desenho ficar rápido."""
    if len(mesh.faces) <= MAX_FACES_VISTA:
        return mesh
    try:
        return mesh.simplify_quadric_decimation(face_count=MAX_FACES_VISTA)
    except Exception:
        return mesh  # sem a biblioteca de simplificação, desenha a completa


def desenhar(ax, mesh, elev, azim):
    """Desenha a malha com sombreamento simples, em projeção ortográfica."""
    tris = mesh.vertices[mesh.faces]
    luz = np.array([0.35, -0.5, 0.8])
    luz /= np.linalg.norm(luz)
    tom = np.clip(0.35 + 0.65 * np.abs(mesh.face_normals @ luz), 0, 1)
    cores = np.stack([tom * 0.55, tom * 0.7, tom * 0.9, np.ones_like(tom)], axis=1)
    ax.add_collection3d(Poly3DCollection(tris, facecolors=cores, edgecolor="none"))
    lo, hi = mesh.bounds
    c = (lo + hi) / 2
    r = (hi - lo).max() / 2 * 1.05
    ax.set_xlim(c[0] - r, c[0] + r)
    ax.set_ylim(c[1] - r, c[1] + r)
    ax.set_zlim(c[2] - r, c[2] + r)
    ax.set_box_aspect((1, 1, 1))
    ax.set_proj_type("ortho")
    ax.view_init(elev, azim)
    ax.axis("off")


def gerar_vistas(mesh, pasta):
    """Grava uma PNG por vista e uma prancha com todas."""
    os.makedirs(pasta, exist_ok=True)
    m = malha_para_vista(mesh)
    for nome, el, az in VISTAS:
        fig = plt.figure(figsize=(6, 6))
        ax = fig.add_subplot(projection="3d")
        desenhar(ax, m, el, az)
        ax.set_title(nome)
        fig.savefig(os.path.join(pasta, nome + ".png"), dpi=110, bbox_inches="tight")
        plt.close(fig)
    fig = plt.figure(figsize=(15, 10))
    for i, (nome, el, az) in enumerate(VISTAS):
        ax = fig.add_subplot(2, 3, i + 1, projection="3d")
        desenhar(ax, m, el, az)
        ax.set_title(nome)
    fig.savefig(os.path.join(pasta, "prancha.png"), dpi=100, bbox_inches="tight")
    plt.close(fig)


# ---------------------------------------------------------------------
# 3. Validações. Cada uma devolve (item, aprovado, detalhe).
# ---------------------------------------------------------------------

def checar_malha(mesh):
    """Malha fechada (estanque), com normais coerentes e volume positivo."""
    ok = mesh.is_watertight and mesh.is_winding_consistent and mesh.volume > 0
    detalhe = "estanque=%s, normais coerentes=%s, volume=%.1f cm³" % (
        mesh.is_watertight, mesh.is_winding_consistent, mesh.volume / 1000)
    return ("Malha fechada (manifold)", ok, detalhe)


def checar_mesa(mesh, perfil):
    """A caixa da peça cabe na mesa, descontada a margem."""
    mesa = perfil["mesa"]
    m = mesa.get("margem", 0)
    tam = mesh.extents
    limite = (mesa["x"] - 2 * m, mesa["y"] - 2 * m, mesa["z"])
    ok = all(t <= l for t, l in zip(tam, limite))
    detalhe = "peça %.1f × %.1f × %.1f, útil %.0f × %.0f × %.0f" % (*tam, *limite)
    return ("Cabe na mesa (%s)" % perfil["nome"], ok, detalhe)


def secao_poligonos(mesh, z):
    """Corta a malha no plano horizontal z e devolve os polígonos (shapely)."""
    secao = mesh.section(plane_origin=[0, 0, z], plane_normal=[0, 0, 1])
    if secao is None:
        return []
    plano = secao.to_2D() if hasattr(secao, "to_2D") else secao.to_planar()
    plano = plano[0] if isinstance(plano, tuple) else plano
    return list(plano.polygons_full)


def extensao(coords):
    """Maior largura (x ou y) de um conjunto de pontos 2D."""
    pts = np.asarray(coords)
    return float((pts.max(axis=0) - pts.min(axis=0)).max())


def medir(mesh, medida):
    """Mede o que a especificação pede. Devolve o valor em mm (ou cm³)."""
    tipo = medida["tipo"]
    if tipo == "largura_x":
        return float(mesh.extents[0])
    if tipo == "largura_y":
        return float(mesh.extents[1])
    if tipo == "altura_z":
        return float(mesh.extents[2])
    if tipo == "volume_cm3":
        return float(mesh.volume / 1000)
    # diâmetros medidos numa seção horizontal na altura z da peça
    z = mesh.bounds[0][2] + medida["z"]
    polys = secao_poligonos(mesh, z)
    if not polys:
        return None
    if tipo == "diametro_externo":
        return max(extensao(p.exterior.coords) for p in polys)
    if tipo == "diametro_interno":
        furos = [extensao(f.coords) for p in polys for f in p.interiors]
        return max(furos) if furos else None
    raise ValueError("tipo de medida desconhecido: " + tipo)


def checar_medidas(mesh, medidas):
    """Compara cada medida crítica do spec com a peça renderizada."""
    resultados = []
    for md in medidas or []:
        valor = medir(mesh, md)
        alvo, tol = md["esperado"], md.get("tolerancia", 0.5)
        if valor is None:
            resultados.append((md["nome"], False, "não foi possível medir"))
            continue
        ok = abs(valor - alvo) <= tol
        detalhe = "medido %.2f, esperado %.2f ± %.2f" % (valor, alvo, tol)
        resultados.append((md["nome"], ok, detalhe))
    return resultados


def fatiar(mesh, passo):
    """
    Corta a peça em camadas horizontais, como um fatiador.
    Devolve uma lista de (z, geometria shapely) da mesa para cima.
    Trabalhar com as camadas evita os falsos alarmes da malha em degraus
    (roscas e superfícies torcidas geram triângulos quase horizontais).
    """
    from shapely.geometry import MultiPolygon
    from shapely.ops import unary_union
    z0, z1 = mesh.bounds[0][2], mesh.bounds[1][2]
    alturas = np.arange(passo / 2, z1 - z0, passo)       # meio de cada camada
    secoes = mesh.section_multiplane(plane_origin=[0, 0, z0],
                                     plane_normal=[0, 0, 1], heights=alturas)
    camadas = []
    for h, s in zip(alturas, secoes):
        polys = list(s.polygons_full) if s is not None else []
        geo = unary_union(polys).buffer(0) if polys else MultiPolygon()
        camadas.append((float(h), geo))
    return camadas


def checar_paredes(camadas, minimo, bico, ignorar=None):
    """
    Paredes finas, camada a camada: faz uma abertura morfológica
    (encolhe meia parede mínima e expande de volta). O que some é mais
    fino que o mínimo. Pedaços menores que minimo² mm² são ignorados,
    porque são quinas, serrilhas e detalhes, não paredes. A parte pode
    trocar esse limite com parede_ignorar_mm2 (ex.: pontas de fendas de viés).
    """
    if ignorar is None:
        ignorar = minimo ** 2
    r = minimo / 2
    pior_area, pior_z, n_camadas = 0.0, None, 0
    for z, geo in camadas:
        if geo.is_empty:
            continue
        fino = geo.difference(geo.buffer(-r).buffer(r + 0.01))
        pedacos = getattr(fino, "geoms", [fino])
        area = sum(p.area for p in pedacos if p.area >= ignorar)
        if area > 0:
            n_camadas += 1
            if area > pior_area:
                pior_area, pior_z = area, z
    ok = n_camadas == 0
    if ok:
        detalhe = "nenhuma parede abaixo de %.2f mm" % minimo
    else:
        detalhe = "%d camada(s) com parede fina, pior em z=%.1f (%.1f mm²)" % (
            n_camadas, pior_z, pior_area)
    return ("Paredes finas (mín. %.2f)" % minimo, ok, detalhe)


def checar_partes(mesh, esperados):
    """Número de corpos separados e se algum corpo flutua acima da mesa."""
    corpos = mesh.split(only_watertight=False)
    z_mesa = mesh.bounds[0][2]
    soltos = [c for c in corpos if c.bounds[0][2] > z_mesa + 0.05]
    # lascas de volume zero são defeito de exportação, não peças de verdade
    lascas = sum(1 for c in corpos if abs(c.volume) < 1e-3)
    ok_n = len(corpos) == esperados
    detalhe = "%d corpo(s), esperado %d" % (len(corpos), esperados)
    if lascas:
        detalhe += " (%d lascas de volume zero: refazer o STL)" % lascas
    r1 = ("Partes soltas", ok_n, detalhe)
    r2 = ("Corpos sem apoio na mesa", len(soltos) == 0,
          "%d corpo(s) começam acima da mesa" % len(soltos))
    return [r1, r2]


def checar_balancos(camadas, perfil, limite=None):
    """
    Balanço sem apoio: a parte de cada camada que não está sobre a camada
    de baixo, aceitando o avanço permitido pelo ângulo máximo do perfil.
    Reprova se a área somada passar do tolerado (pontes curtas entram aqui).
    O tolerado vem do perfil, ou da parte quando o spec traz
    balanco_area_max_mm2 (ex.: chanfros finos que a validação não distingue).
    """
    ang = np.radians(perfil["balanco_max_graus"])
    passo = camadas[1][0] - camadas[0][0] if len(camadas) > 1 else 0.2
    avanco = passo * np.tan(ang) + 0.01          # quanto cada camada pode avançar
    area, pior_z, pior = 0.0, None, 0.0
    for (_, baixo), (z, atual) in zip(camadas, camadas[1:]):
        if atual.is_empty:
            continue
        solto = atual.difference(baixo.buffer(avanco))
        pedacos = getattr(solto, "geoms", [solto])
        a = sum(p.area for p in pedacos if p.area > 0.05)   # ignora ruído numérico
        area += a
        if a > pior:
            pior, pior_z = a, z
    if limite is None:
        limite = perfil["balanco_area_max_mm2"]
    detalhe = "%.1f mm² além de %d°" % (area, perfil["balanco_max_graus"])
    if pior_z is not None:
        detalhe += ", pior camada em z=%.1f (%.1f mm²)" % (pior_z, pior)
    detalhe += ", tolerado %.0f mm²" % limite
    return ("Balanços sem apoio", area <= limite, detalhe)


def validar(mesh, parte, spec, perfil):
    """Roda todas as validações de uma parte e devolve a lista de resultados."""
    minimo = spec.get("parede_minima", perfil["parede_minima"])
    res = [checar_malha(mesh), checar_mesa(mesh, perfil)]
    res += checar_medidas(mesh, parte.get("medidas"))
    camadas = fatiar(mesh, perfil.get("camada", 0.2))
    res.append(checar_paredes(camadas, minimo, perfil.get("bico", 0.4),
                              parte.get("parede_ignorar_mm2")))
    res += checar_partes(mesh, parte.get("corpos", 1))
    res.append(checar_balancos(camadas, perfil, parte.get("balanco_area_max_mm2")))
    return res


# ---------------------------------------------------------------------
# 4. Relatório
# ---------------------------------------------------------------------

def escrever_relatorio(pasta, spec, perfil, blocos):
    """Grava relatorio.md com uma tabela por parte e devolve se tudo passou."""
    tudo_ok = all(ok for _, _, res in blocos for _, ok, _ in res)
    linhas = ["# Relatório: %s" % spec["nome"], "",
              "Gerado em %s com o perfil %s. Resultado geral: **%s**." % (
                  datetime.datetime.now().strftime("%Y-%m-%d %H:%M"),
                  perfil["nome"], "APROVADO" if tudo_ok else "REPROVADO"), ""]
    for parte, info, res in blocos:
        linhas += ["## %s (`%s`)" % (parte["nome"], parte["stl"]), "", info, "",
                   "| Item | Resultado | Detalhe |", "|---|---|---|"]
        for item, ok, detalhe in res:
            linhas.append("| %s | %s | %s |" % (item, "aprovado" if ok else "REPROVADO", detalhe))
        linhas.append("")
    with open(os.path.join(pasta, "relatorio.md"), "w", encoding="utf-8") as f:
        f.write("\n".join(linhas))
    return tudo_ok


# ---------------------------------------------------------------------
# Programa principal
# ---------------------------------------------------------------------

def main():
    ap = argparse.ArgumentParser(description="Renderiza, valida e relata uma peça 3D.")
    ap.add_argument("spec", help="caminho do spec.yaml da peça")
    ap.add_argument("--parte", help="processa só a parte com este nome")
    ap.add_argument("--sem-render", action="store_true", help="usa o STL existente")
    ap.add_argument("--forcar", action="store_true",
                    help="renderiza mesmo se o STL for mais novo que o .scad")
    ap.add_argument("--sem-vistas", action="store_true", help="não gera as imagens")
    ap.add_argument("--openscad", help="caminho do executável do OpenSCAD")
    args = ap.parse_args()

    pasta = os.path.dirname(os.path.abspath(args.spec))
    spec = ler_yaml(args.spec)
    perfil = carregar_perfil(spec.get("perfil", "kobra-s1-v2"))
    openscad = None if args.sem_render else achar_openscad(args.openscad)

    blocos = []
    for parte in spec["partes"]:
        if args.parte and parte["nome"] != args.parte:
            continue
        print("Parte:", parte["nome"])
        scad = os.path.join(pasta, parte.get("scad", spec.get("scad", "")))
        stl = os.path.join(pasta, parte["stl"])

        # Só renderiza se o STL não existe, está mais velho que o .scad
        # ou se o usuário pediu --forcar. Assim um STL já publicado não é refeito à toa.
        desatualizado = (not os.path.isfile(stl)
                         or os.path.getmtime(scad) > os.path.getmtime(stl))
        tempo = None
        if openscad and (args.forcar or desatualizado):
            tempo = renderizar(openscad, scad, stl, parte.get("parametros"))
        mesh = trimesh.load(stl, force="mesh")

        stem = os.path.splitext(parte["stl"])[0]
        if not args.sem_vistas:
            gerar_vistas(mesh, os.path.join(pasta, "vistas", stem))

        res = validar(mesh, parte, spec, perfil)
        render = "render em %.0f s" % tempo if tempo is not None else "STL existente"
        info = "%d triângulos, %.1f × %.1f × %.1f mm, %s. Vistas em `vistas/%s/`." % (
            len(mesh.faces), *mesh.extents, render, stem)
        blocos.append((parte, info, res))
        for item, ok, detalhe in res:
            print("  [%s] %s: %s" % ("ok" if ok else "XX", item, detalhe))

    if not blocos:
        sys.exit("Nenhuma parte encontrada com esse nome.")
    tudo_ok = escrever_relatorio(pasta, spec, perfil, blocos)
    print("Relatório:", os.path.join(pasta, "relatorio.md"))
    print("APROVADO" if tudo_ok else "REPROVADO")
    sys.exit(0 if tudo_ok else 1)


if __name__ == "__main__":
    main()
