#!/usr/bin/env python3
"""
luminaria_figura.py - luminária de figura (modo "figura").

A peça é a própria figura (anjo, coruja, personagem), presa à parede, com
um LED dentro virado para a parede. A luz sai pelas fendas da lateral
(a "saia") e projeta na parede, EM VOLTA da figura, o desenho que você
quiser: asas, raios, uma cena, um retrato em silhueta.

Entradas: duas imagens com figura escura em fundo claro ou transparente.
  --figura  a silhueta da peça (furos claros dentro dela viram vazados
            na frente, que brilham)
  --desenho o desenho de luz na parede (centrado no LED)

O Python só converte as imagens em contornos e calcula as medidas; a
modelagem é do tools/luminaria/modelo_figura.scad, que corta a saia com o
cone que vai do desenho na parede até o LED (projeção exata).

Uso:
  python tools/luminaria_figura.py --figura anjo.png --desenho asas.png --nome anjo
  python tools/luminaria_figura.py --figura f.png --largura-figura 140 --desenho d.png --largura 600 --nome x
"""

import argparse
import math
import os
import shutil
import subprocess
import sys

import numpy as np
import shapely
from shapely.geometry import Polygon
from shapely.ops import unary_union
import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt

# Funções de imagem e de escrita de polígonos do modo estêncil
from luminaria import ler_mascara, mascara_para_poligonos, trocar_bloco, PASTA_TOOLS, PASTA_REPO

MODELO = os.path.join(PASTA_TOOLS, "luminaria", "modelo_figura.scad")

# Constantes que precisam bater com o modelo_figura.scad
PAREDE = 2.0
T_FRENTE = 2.4
Z_MIN = 4
Z_TOPO = 2
LED_CORPO = 8.6
POSTE = (14, 24)


def partes_pontos(g):
    """Lista os pontos de uma interseção (Point, MultiPoint ou vazio)."""
    if g.is_empty:
        return []
    if g.geom_type == "Point":
        return [g]
    return [x for x in getattr(g, "geoms", []) if x.geom_type == "Point"]


def partes(g):
    """Lista os polígonos de um Polygon ou MultiPolygon."""
    return [] if g.is_empty else list(getattr(g, "geoms", [g]))


def poligonos_scad(nome, geom):
    """Escreve um módulo OpenSCAD com um polygon() por pedaço."""
    geom = shapely.set_precision(geom, 0.01).simplify(0.005)
    linhas = ["module %s() {" % nome]
    for p in partes(geom):
        pts, caminhos, i = [], [], 0
        for anel in [p.exterior, *p.interiors]:
            c = list(anel.coords)[:-1]
            pts += c
            caminhos.append(list(range(i, i + len(c))))
            i += len(c)
        linhas.append("    polygon(points=[%s], paths=[%s]);" % (
            ",".join("[%.2f,%.2f]" % xy for xy in pts),
            ",".join("[" + ",".join(map(str, c)) + "]" for c in caminhos)))
    if len(linhas) == 1:
        linhas.append("    square(0.001);   // vazio")
    linhas.append("}")
    return "\n".join(linhas)


# ---------------------------------------------------------------------
# Figura: contorno cheio e vazados da frente
# ---------------------------------------------------------------------
def preparar_figura(args, avisos):
    mascara = ler_mascara(args.figura, args.limiar, args.inverter_figura)
    geom, _ = mascara_para_poligonos(mascara, args.largura_figura, False)
    pecas = sorted(partes(geom), key=lambda p: p.area, reverse=True)
    pecas = [p for p in pecas if p.area > 0.01 * pecas[0].area]   # ignora lascas
    if len(pecas) > 1:
        avisos.append("A figura tem %d partes soltas; usei só a maior. Ligue as outras "
                      "(auréola, detalhes) com uma ponte no desenho." % len(pecas))
    principal = pecas[0]
    # o LED fica no centro da caixa da figura, deslocado por --led-x/--led-y
    x0, y0, x1, y1 = principal.bounds
    dx, dy = -(x0 + x1) / 2 - args.led_x, -(y0 + y1) / 2 - args.led_y
    principal = shapely.affinity.translate(principal, dx, dy)
    # arredonda cantos (2 mm nos de fora, 1 mm nos de dentro): uma fenda que
    # passa num canto vivo deixaria uma lasca fina de saia
    contorno = Polygon(principal.exterior).buffer(-2).buffer(2).buffer(1).buffer(-1)
    vazados = unary_union([Polygon(f) for f in principal.interiors])
    # descarta vazados menores que o bico consegue fazer
    vazados = unary_union([p for p in partes(vazados) if not p.buffer(-0.6).is_empty])
    return contorno, vazados


# ---------------------------------------------------------------------
# Desenho da parede: pontes em cunha nas ilhas
# ---------------------------------------------------------------------
def pontes_cunha(desenho, ang_ponte):
    """
    Uma ilha no desenho da parede vira um pedaço solto da saia. Corta o
    desenho com cunhas que saem do LED (largura angular constante): na
    saia elas viram tiras verticais de largura fixa que seguram a ilha.
    """
    n = 0
    for _ in range(50):
        cortes = []
        for p in partes(desenho):
            for anel in p.interiors:
                furo = Polygon(anel)
                if furo.contains(shapely.Point(0, 0)):
                    angulos = [90, 210, 330]
                else:
                    c = np.asarray(anel.coords)
                    a = np.degrees(np.arctan2(c[:, 1], c[:, 0]))
                    meio = math.degrees(math.atan2(furo.centroid.y, furo.centroid.x))
                    d = (a - meio + 180) % 360 - 180      # em volta do centro da ilha
                    centro, abertura = meio + (d.min() + d.max()) / 2, d.max() - d.min()
                    angulos = [centro - abertura / 4, centro + abertura / 4]
                for a in angulos:
                    a1, a2 = math.radians(a) - ang_ponte / 2, math.radians(a) + ang_ponte / 2
                    cunha = Polygon([(0, 0), (5000 * math.cos(a1), 5000 * math.sin(a1)),
                                     (5000 * math.cos(a2), 5000 * math.sin(a2))])
                    cortes.append(cunha.intersection(p))
                    n += 1
        if not cortes:
            return desenho, n
        desenho = desenho.difference(unary_union(cortes))
    return desenho, n


def preparar_desenho(args, contorno, avisos):
    mascara = ler_mascara(args.desenho, args.limiar, args.inverter_desenho)
    desenho, _ = mascara_para_poligonos(mascara, args.largura, args.centro_da_tela)
    desenho = shapely.affinity.translate(desenho, args.desenho_x, args.desenho_y)
    desenho = desenho.simplify(0.3)
    # Material mínimo entre fendas vizinhas. Na saia, um ângulo d(theta)
    # vale rho × d(theta) de material, e menos onde o raio corta a saia de
    # viés (fator sen da incidência, mínimo 0,15). Por isso o ângulo mínimo muda com a
    # direção: calcula setor a setor de 5° e alarga as faixas escuras do
    # desenho girando-as em volta do LED por ±alfa/2 naquele setor.
    borda = contorno.exterior
    escuro = shapely.box(*desenho.buffer(10).bounds).difference(desenho)
    alargado, alfa_min = [], 1.0
    for graus in range(0, 360, 5):
        t = math.radians(graus)
        raio = shapely.LineString([(0, 0), (3000 * math.cos(t), 3000 * math.sin(t))])
        efetivo, rasante = 1e9, False
        for ponto in partes_pontos(raio.intersection(borda)):
            d = borda.project(ponto)          # tangente da borda nesse ponto
            p1, p2 = borda.interpolate(d - 0.5), borda.interpolate(d + 0.5)
            tx, ty = p2.x - p1.x, p2.y - p1.y
            seno = abs(math.cos(t) * ty - math.sin(t) * tx) / max(math.hypot(tx, ty), 1e-6)
            efetivo = min(efetivo, math.hypot(ponto.x, ponto.y) * max(seno, 0.15))
            # raio quase paralelo à saia: a fenda só arranharia a parede e
            # deixaria lascas; a luz nessa direção não passaria mesmo
            rasante |= seno < 0.3
        alfa = min(args.ponte / max(efetivo, 5), 0.2)
        alfa_min = min(alfa_min, alfa)
        def cunha(meia):      # setor em volta da direção, meia abertura em graus
            return Polygon([(0, 0)] + [(3000 * math.cos(math.radians(graus + k)),
                                        3000 * math.sin(math.radians(graus + k)))
                                       for k in np.linspace(-meia, meia, 8)])
        pedaco = escuro.intersection(cunha(2.5 + 8))      # vizinhança que pode girar
        nucleo = cunha(2.5)                               # onde vale este alfa
        if rasante:
            alargado.append(nucleo)
            continue
        alargado += [shapely.affinity.rotate(pedaco, x, origin=(0, 0), use_radians=True)
                     .intersection(nucleo) for x in np.linspace(-alfa / 2, alfa / 2, 5)]
    desenho, n = pontes_cunha(desenho.difference(unary_union(alargado)), alfa_min)
    desenho = unary_union([p for p in partes(desenho) if p.area > 1])
    escondido = desenho.intersection(contorno).area / max(desenho.area, 1)
    if escondido > 0.3:
        avisos.append("%.0f%% do desenho fica atrás da figura. Aumente --largura ou use um "
                      "desenho com o centro vazio." % (100 * escondido))
    return desenho, n, escondido


# ---------------------------------------------------------------------
# Postes de fixação: onde o desenho tem menos luz
# ---------------------------------------------------------------------
def escolher_postes(contorno, desenho, avisos):
    """
    Os postes ficam dentro da figura e bloqueiam os raios que passam por
    eles. Procura as direções (vistas do LED) com menos desenho e põe um
    poste em cada uma, o mais longe possível do LED.
    """
    interior = contorno.buffer(-PAREDE - 0.5)
    custos = []
    for a in range(0, 360, 5):
        r = math.radians(a)
        cunha = Polygon([(0, 0), (3000 * math.cos(r - 0.2), 3000 * math.sin(r - 0.2)),
                         (3000 * math.cos(r + 0.2), 3000 * math.sin(r + 0.2))])
        custos.append((desenho.intersection(cunha).area, a))
    custos.sort()
    escolhidos = []
    for _, a in custos:
        if any(abs((a - b + 180) % 360 - 180) < 120 for b, _ in escolhidos):
            continue
        r = math.radians(a)
        for dist in np.arange(120, 14, -2):            # do mais longe para o centro
            c = (dist * math.cos(r), dist * math.sin(r))
            pilula = shapely.LineString([(c[0], c[1] - 5), (c[0], c[1] + 5)]).buffer(POSTE[0] / 2)
            if interior.contains(pilula) and pilula.distance(shapely.Point(0, 0)) > 6:
                escolhidos.append((a, c))
                break
        if len(escolhidos) == 2:
            break
    if len(escolhidos) < 2:
        avisos.append("Não coube um segundo poste de fixação; a peça fica presa por %d."
                      % len(escolhidos))
    return [c for _, c in escolhidos]


# ---------------------------------------------------------------------
# Simulação da luz na parede
# ---------------------------------------------------------------------
def simular(stl, contorno, vazados, desenho, args, saida, passo=1.5):
    """
    Segue o raio de cada ponto da parede até o LED e testa se ele cruza o
    sólido em cortes do STL a cada 0,5 mm (de 0 até a altura do LED).
    O STL está virado para impressão; aqui ele volta para a parede.
    """
    import trimesh
    malha = trimesh.load(stl)
    # impressão -> parede: gira 180° em X e põe a parede em z = 0
    malha.apply_transform(trimesh.transformations.rotation_matrix(math.pi, [1, 0, 0]))
    malha.apply_translation([0, 0, args.prof])
    h = args.h_led
    lim = max(np.abs(desenho.bounds).max(), np.abs(contorno.bounds).max()) * 1.1
    xs = np.arange(-lim, lim, passo)
    X, Y = np.meshgrid(xs, xs)
    luz = ~shapely.contains_xy(contorno, X, Y)        # atrás da figura não se vê
    # Raios rasantes andam muito na horizontal por mm de altura; com cortes
    # finos (0,15 mm) eles não "pulam" a saia de 1,6 mm entre dois cortes.
    for z in np.arange(0.2, h - 0.5, 0.15):
        corte = malha.section(plane_origin=[0, 0, z], plane_normal=[0, 0, 1])
        if corte is None:
            continue
        plano, _ = corte.to_2D(to_2D=np.eye(4))
        solido = Polygon()
        for laco in plano.discrete:
            if len(laco) >= 3:
                solido = solido.symmetric_difference(Polygon(laco).buffer(0))
        f = 1 - z / h                                 # o raio encolhe rumo ao LED
        luz &= ~shapely.contains_xy(solido, X * f, Y * f)
    # LED virado para a parede: iluminância ~ h² / d⁴ (emissão e incidência)
    d2 = X ** 2 + Y ** 2 + h ** 2
    brilho = luz * (h ** 2 / d2) ** 2
    brilho = np.sqrt(brilho / brilho.max()) if brilho.max() > 0 else brilho

    alvo = shapely.contains_xy(desenho, X, Y) & ~shapely.contains_xy(contorno, X, Y)
    acesa = (luz & alvo).sum() / max(alvo.sum(), 1)
    vazamento = (luz & ~alvo & ~shapely.contains_xy(contorno, X, Y)).sum() / max(alvo.sum(), 1)
    print("Simulação: %.0f%% do desenho visível acendeu; luz fora do desenho: %.0f%%"
          % (100 * acesa, 100 * vazamento))

    fig, (a1, a2) = plt.subplots(1, 2, figsize=(14, 7), facecolor="#222")
    for p in partes(desenho):
        a1.fill(*p.exterior.xy, color="#ffcc66")
        for f in p.interiors:
            a1.fill(*f.xy, color="#111")
    a1.set_title("Desenho pedido (com pontes)", color="w")
    a2.imshow(brilho, cmap="inferno", origin="lower", extent=[xs[0], xs[-1], xs[0], xs[-1]])
    a2.set_title("Simulação na parede (escala de brilho comprimida)", color="w")
    for a in (a1, a2):
        a.set_facecolor("#111")
        a.fill(*contorno.exterior.xy, color="#555")
        for p in partes(vazados):
            a.fill(*p.exterior.xy, color="#aaa")
        a.set_xlim(-lim, lim); a.set_ylim(-lim, lim); a.set_aspect("equal")
        a.tick_params(colors="w")
    fig.savefig(saida, dpi=110, bbox_inches="tight", facecolor="#222")
    plt.close(fig)
    return acesa


# ---------------------------------------------------------------------
# Programa principal
# ---------------------------------------------------------------------
def main():
    ap = argparse.ArgumentParser(description="Luminária de figura que projeta um desenho em volta.")
    ap.add_argument("--figura", required=True, help="imagem da silhueta da peça")
    ap.add_argument("--desenho", required=True, help="imagem do desenho de luz na parede")
    ap.add_argument("--nome", required=True, help="nome curto, minúsculas e hífens")
    ap.add_argument("--pasta", help="pasta da peça (padrão: decoracao/luminaria-<nome>)")
    ap.add_argument("--largura-figura", type=float, default=120, help="largura da peça, mm")
    ap.add_argument("--largura", type=float, default=500, help="largura do desenho na parede, mm")
    ap.add_argument("--led-x", type=float, default=0, help="LED em relação ao centro da figura, mm")
    ap.add_argument("--led-y", type=float, default=0, help="idem, vertical (positivo = acima)")
    ap.add_argument("--desenho-x", type=float, default=0, help="desloca o desenho na parede, mm")
    ap.add_argument("--desenho-y", type=float, default=0, help="idem, vertical")
    ap.add_argument("--centro-da-tela", action="store_true",
                    help="o centro da imagem do desenho fica no LED (padrão: centro da figura do desenho)")
    ap.add_argument("--inverter-figura", action="store_true")
    ap.add_argument("--inverter-desenho", action="store_true")
    ap.add_argument("--limiar", type=float, default=0.5)
    ap.add_argument("--prof", type=float, default=45, help="frente da figura até a parede, mm")
    ap.add_argument("--h-led", type=float, default=28, help="parede até a ponta do LED, mm")
    ap.add_argument("--ponte", type=float, default=1.6, help="material mínimo entre fendas na saia, mm")
    ap.add_argument("--versao", default="v1")
    ap.add_argument("--sem-render", action="store_true")
    args = ap.parse_args()

    if args.prof - T_FRENTE - (args.h_led + LED_CORPO) < 3:
        sys.exit("Não cabe o tubo do LED: aumente --prof ou reduza --h-led.")
    pasta = args.pasta or os.path.join(PASTA_REPO, "decoracao", "luminaria-" + args.nome)
    os.makedirs(os.path.join(pasta, "vistas"), exist_ok=True)
    avisos = []

    contorno, vazados = preparar_figura(args, avisos)
    desenho, pontes, escondido = preparar_desenho(args, contorno, avisos)
    postes = escolher_postes(contorno, desenho, avisos)
    # fio: sai pelo ponto mais baixo da borda
    fio = min(contorno.exterior.coords, key=lambda p: p[1])
    x0, y0, x1, y1 = contorno.bounds
    larg, alt = x1 - x0, y1 - y0
    if max(larg, alt) > 246:
        avisos.append("A figura passa da mesa da Kobra S1: reduza --largura-figura.")
    # raio mais longe do desenho e o ângulo dele visto do LED (luz rasante)
    r_max = max(np.hypot(*np.asarray(p.exterior.coords).T).max() for p in partes(desenho))
    rasante = math.degrees(math.atan(r_max / args.h_led))

    # arquivos
    nome_scad = "luminaria_%s_%s.scad" % (args.nome, args.versao)
    stl = "luminaria_%s_%s.stl" % (args.nome, args.versao)
    for origem, nome in ((args.figura, "referencia_figura"), (args.desenho, "referencia_desenho")):
        shutil.copy(origem, os.path.join(pasta, nome + os.path.splitext(origem)[1].lower()))
    texto = open(MODELO, encoding="utf-8").read()
    texto = trocar_bloco(texto, "PARAMETROS", "\n".join([
        'PARTE = "figura";          // figura (para imprimir) | montagem | parede (2D) | frente (2D)',
        "// Calculados por tools/luminaria_figura.py",
        "PROF = %g;                 // mm, frente da figura até a parede" % args.prof,
        "H_LED = %g;                // mm, parede até a ponta do LED" % args.h_led,
        "POSTES = [%s];  // mm, postes de fixação" % ", ".join("[%.1f, %.1f]" % p for p in postes),
        "FIO = [%.1f, %.1f];        // mm, saída do fio" % fio,
    ]))
    texto = trocar_bloco(texto, "FIGURA", "// Convertido de %s\n%s\n%s" % (
        os.path.basename(args.figura), poligonos_scad("contorno", contorno),
        poligonos_scad("vazados", vazados)))
    texto = trocar_bloco(texto, "DESENHO", "// Convertido de %s (mm na parede)\n%s" % (
        os.path.basename(args.desenho), poligonos_scad("desenho_parede", desenho)))
    open(os.path.join(pasta, nome_scad), "w", encoding="utf-8").write(texto)

    open(os.path.join(pasta, "spec.yaml"), "w", encoding="utf-8").write(f"""# Gerado por tools/luminaria_figura.py
nome: Luminária {args.nome}
descricao: Figura presa à parede com LED interno; as fendas da lateral projetam o desenho em volta dela.
scad: {nome_scad}
perfil: kobra-s1-v2
partes:
  - nome: figura
    stl: {stl}
    parametros: {{PARTE: figura}}
    corpos: 1
    # Impressa com a frente na mesa: o topo das fendas da lateral e o lábio
    # do buraco de fechadura dos postes são pontes curtas.
    balanco_area_max_mm2: 400
    # As fendas atravessam a saia de viés (seguem os raios rasantes do LED):
    # nas pontas de cada fenda o corte deixa cunhas finas de até ~3 mm² por
    # camada, que são o chanfro da borda da fenda e não paredes soltas.
    parede_ignorar_mm2: 4
    medidas:
      - {{nome: Largura da figura, tipo: largura_x, esperado: {larg:.1f}, tolerancia: 0.5}}
      - {{nome: Altura da figura, tipo: largura_y, esperado: {alt:.1f}, tolerancia: 0.5}}
      - {{nome: Profundidade, tipo: altura_z, esperado: {args.prof:g}, tolerancia: 0.2}}
""")

    resumo = ("Figura %.0f × %.0f × %g mm | LED a %g mm da parede | desenho %g mm | pontes %d | "
              "escondido %.0f%% | raio mais rasante %.0f° | postes %d"
              % (larg, alt, args.prof, args.h_led, args.largura, pontes, 100 * escondido,
                 rasante, len(postes)))
    print(resumo)

    acesa = None
    if not args.sem_render:
        r = subprocess.run([sys.executable, os.path.join(PASTA_TOOLS, "alx3d.py"),
                            os.path.join(pasta, "spec.yaml"), "--forcar"])
        if os.path.exists(os.path.join(pasta, stl)):
            acesa = simular(os.path.join(pasta, stl), contorno, vazados, desenho, args,
                            os.path.join(pasta, "vistas", "simulacao_parede.png"))
            if acesa < 0.8:
                avisos.append("Só %.0f%% do desenho acendeu na simulação: confira os postes "
                              "e se o OpenSCAD cortou todas as fendas." % (100 * acesa))

    open(os.path.join(pasta, "README.md"), "w", encoding="utf-8").write(f"""# Luminária {args.nome} (modo figura)

Gerada por `tools/luminaria_figura.py`. A peça é a figura de `referencia_figura`, presa à parede com {args.prof:g} mm de profundidade. Um LED de 5 mm dentro dela, virado para a parede a {args.h_led:g} mm, só deixa a luz sair para a parede pelas fendas da lateral, que projetam em volta da figura o desenho de `referencia_desenho` com {args.largura:g} mm de largura. Os vazados da frente brilham. Veja `vistas/simulacao_parede.png`.

## Arquivos

| Arquivo | Conteúdo |
|---|---|
| `{nome_scad}` | Modelo OpenSCAD (PARTE = figura, montagem, parede ou frente) |
| `{stl}` | Peça única, já virada para imprimir (frente na mesa) |
| `spec.yaml`, `relatorio.md` | Validação pelo `tools/alx3d.py` |
| `referencia_figura.*`, `referencia_desenho.*` | Imagens de origem |
| `vistas/` | Vistas e simulação da luz |

## Resumo

{resumo}.{'' if acesa is None else ' Na simulação, %.0f%% do desenho visível acendeu.' % (100 * acesa)}

## Avisos

{chr(10).join(chr(10) + a for a in avisos).strip() or 'Nenhum aviso.'}

## Impressão e montagem

Imprima com a frente na mesa, sem suporte, em filamento opaco (escuro dá mais contraste; claro faz a figura brilhar). Camada 0,2 mm e 3 perímetros. Fixe 2 parafusos de cabeça panela na parede nos centros dos postes (veja POSTES no .scad), deixando a cabeça 3 mm para fora; encaixe a figura e deixe descer no buraco de fechadura. O LED entra no tubo por dentro, virado para a parede, e o fio sai pelo rasgo de baixo. A luz cai rápido com a distância (raios rasantes), então as pontas do desenho ficam mais fracas, como nas luminárias comerciais.
""")
    for a in avisos:
        print("AVISO:", a)
    return 0


if __name__ == "__main__":
    sys.exit(main())
