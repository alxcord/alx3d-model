#!/usr/bin/env python3
"""
luminaria.py - gera uma luminária de parede que projeta uma imagem.

Recebe uma imagem (PNG/JPG, figura escura em fundo claro ou com fundo
transparente) e monta a pasta de uma peça pronta para imprimir: uma caixa
afastada da parede com um LED pontual dentro; o estêncil de trás projeta a
imagem ampliada na parede.

O Python aqui só CONVERTE a imagem em contornos e calcula as medidas.
A modelagem é do OpenSCAD: o script preenche tools/luminaria/modelo.scad
e depois chama tools/alx3d.py para renderizar e validar.

Fluxo:
  1. Lê a imagem e separa a figura (escuro = luz, ou o contrário com --inverter).
  2. Converte em polígonos (contourpy) na escala da parede.
  3. Cria pontes nas ilhas (miolos que cairiam do estêncil).
  4. Calcula o afastamento pelo ângulo do LED e o tamanho da caixa.
  5. Escreve luminaria_<nome>_v1.scad, spec.yaml e README.md.
  6. Roda o alx3d (render, vistas, validação) e simula a luz na parede.

Uso:
  python tools/luminaria.py imagem.png --nome fenix --largura 400
  python tools/luminaria.py simbolo.png --nome simbolo --inverter --angulo-led 100
"""

import argparse
import math
import os
import shutil
import subprocess
import sys

import numpy as np
import contourpy
import shapely
from shapely.geometry import Polygon, box
from shapely.ops import unary_union
from PIL import Image
import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt

PASTA_TOOLS = os.path.dirname(os.path.abspath(__file__))
PASTA_REPO = os.path.dirname(PASTA_TOOLS)
MODELO = os.path.join(PASTA_TOOLS, "luminaria", "modelo.scad")

# Constantes que precisam bater com o modelo.scad
T_PLACA = 1.6        # estêncil
PAREDE = 2           # parede lateral
BOSS = 16            # torre de fixação
LED_CORPO = 8.6      # aba até a ponta do LED 5 mm
SUPORTE_LED = 8      # tubo do LED
T_TAMPA = 2.4
CAIXA_MIN = 70       # menor caixa que acomoda o LED, o fio e as torres


# ---------------------------------------------------------------------
# 1 e 2. Imagem -> polígonos na escala da parede
# ---------------------------------------------------------------------
def ler_mascara(caminho, limiar, inverter):
    """Devolve uma matriz booleana: True onde a luz deve passar."""
    img = Image.open(caminho)
    if img.mode in ("RGBA", "LA") or "transparency" in img.info:
        # imagem com transparência: fundo transparente vira branco
        img = img.convert("RGBA")
        fundo = Image.new("RGBA", img.size, (255, 255, 255, 255))
        img = Image.alpha_composite(fundo, img)
    cinza = np.asarray(img.convert("L"), dtype=float) / 255.0
    mascara = cinza < limiar          # escuro = figura
    if inverter:
        mascara = ~mascara
    if not mascara.any():
        sys.exit("A imagem não tem figura (tente --inverter ou outro --limiar).")
    return mascara


def mascara_para_poligonos(mascara, largura_parede, centro_da_tela):
    """
    Converte a máscara em polígonos (mm na parede), centrados no eixo do LED.
    Usa contornos preenchidos do contourpy, que já trazem os furos.
    """
    linhas, colunas = np.nonzero(mascara)
    # borda de 1 pixel vazio para todo contorno fechar
    z = np.pad(mascara.astype(float), 1)
    gerador = contourpy.contour_generator(z=z, fill_type="OuterOffset")
    pontos_lista, offsets_lista = gerador.filled(0.5, 1.5)

    # escala: largura da figura (em pixels) -> largura na parede (mm)
    larg_px = colunas.max() - colunas.min() + 1
    mm_px = largura_parede / larg_px
    if centro_da_tela:
        cx, cy = mascara.shape[1] / 2, mascara.shape[0] / 2
    else:
        cx = (colunas.min() + colunas.max() + 1) / 2
        cy = (linhas.min() + linhas.max() + 1) / 2

    poligonos = []
    for pts, offs in zip(pontos_lista, offsets_lista):
        aneis = []
        for a, b in zip(offs[:-1], offs[1:]):
            anel = pts[a:b].copy()
            # pixel -> mm; y da imagem cresce para baixo, por isso o sinal
            anel[:, 0] = (anel[:, 0] - 1 - cx) * mm_px
            anel[:, 1] = -(anel[:, 1] - 1 - cy) * mm_px
            aneis.append(anel)
        p = Polygon(aneis[0], aneis[1:]).buffer(0)
        if p.area > 4 * mm_px ** 2:      # ignora lascas de 1 ou 2 pixels
            poligonos.append(p)
    return unary_union(poligonos), mm_px


# ---------------------------------------------------------------------
# 3. Pontes nas ilhas
# ---------------------------------------------------------------------
def angulos_ponte(furo):
    """
    Ângulos (graus, a partir do LED) das pontes de uma ilha.
    Ilha em volta do LED (anel): 3 pontes a 120°.
    Ilha fora do centro: 2 pontes, a 1/4 da largura angular de cada lado
    do centro dela, para ela não girar presa por um ponto só.
    """
    if furo.contains(shapely.Point(0, 0)):
        return [90, 210, 330]
    c = np.asarray(furo.exterior.coords)
    ang = np.degrees(np.arctan2(c[:, 1], c[:, 0]))
    meio = math.degrees(math.atan2(furo.centroid.y, furo.centroid.x))
    desvio = (ang - meio + 180) % 360 - 180          # em volta do centro da ilha
    abertura = desvio.max() - desvio.min()
    return [meio - abertura / 4, meio + abertura / 4]


def criar_pontes(desenho, largura_ponte):
    """
    Toda ilha (furo dentro de um recorte) cairia do estêncil. Para cada uma,
    tira do recorte faixas radiais (retas que saem do LED), que viram pontes
    de material ligando a ilha ao resto da placa. Pontes radiais projetam
    como linhas finas que seguem a perspectiva do desenho.
    Devolve o desenho novo e o número de pontes.
    """
    n = 0
    for _ in range(50):                       # repete até não sobrar ilha
        partes = list(getattr(desenho, "geoms", [desenho]))
        faixas = []
        for p in partes:
            for anel in p.interiors:
                for a in angulos_ponte(Polygon(anel)):
                    fim = (5000 * math.cos(math.radians(a)), 5000 * math.sin(math.radians(a)))
                    faixa = shapely.LineString([(0, 0), fim]).buffer(
                        largura_ponte / 2, cap_style="flat")
                    faixas.append(faixa.intersection(p))   # corta só este recorte
                    n += 1
        if not faixas:
            return desenho, n
        desenho = desenho.difference(unary_union(faixas))
    return desenho, n


def limpar(desenho, furo_min):
    """Tira recortes finos demais para o bico (somem no fatiador)."""
    partes = list(getattr(desenho, "geoms", [desenho]))
    boas = [p for p in partes if not p.buffer(-furo_min / 2).is_empty]
    return unary_union(boas), len(partes) - len(boas)


# ---------------------------------------------------------------------
# 4. Geometria da projeção
# ---------------------------------------------------------------------
def calcular(desenho, args):
    """Calcula afastamento, ampliação, caixa e avisos."""
    xy = np.vstack([np.asarray(p.exterior.coords)
                    for p in getattr(desenho, "geoms", [desenho])])
    r_max = np.hypot(xy[:, 0], xy[:, 1]).max()       # raio máximo na parede
    meio_ang = math.radians(args.angulo_led / 2)

    # A inclinação do raio até a borda do desenho só depende da distância
    # total LED -> parede: tan = r_max / (D_LED + T_PLACA + AFASTAMENTO).
    if args.afastamento:
        afast = args.afastamento
    else:
        afast = max(30, math.ceil(r_max / math.tan(meio_ang) - args.d_led - T_PLACA))
    dist = args.d_led + T_PLACA + afast
    k = dist / args.d_led
    angulo = math.degrees(math.atan(r_max / dist)) * 2

    # Caixa: estêncil (já alargado pelo cone na face externa) + parede + folga
    s_ext = (args.d_led + T_PLACA) / args.d_led
    est = shapely.affinity.scale(desenho, s_ext / k, s_ext / k, origin=(0, 0))
    x0, y0, x1, y1 = est.bounds
    larg = max(CAIXA_MIN, 2 * (max(abs(x0), abs(x1)) + PAREDE + 3))
    alt = max(CAIXA_MIN, 2 * (max(abs(y0), abs(y1)) + PAREDE + 3))
    # cresce a caixa até as torres dos cantos não taparem o desenho
    while True:
        bx, by = larg / 2 - PAREDE - BOSS / 2, alt / 2 - PAREDE - BOSS / 2
        torres = unary_union([shapely.Point(sx * bx, sy * by).buffer(BOSS / 2 + 1)
                              for sx in (-1, 1) for sy in (-1, 1)])
        if not torres.intersects(est):
            break
        larg, alt = larg + 4, alt + 4
    larg, alt = math.ceil(larg), math.ceil(alt)

    # Parte do desenho que fica escondida atrás da caixa (vista de frente)
    escondido = desenho.intersection(box(-larg / 2, -alt / 2, larg / 2, alt / 2)).area
    borrao = args.led_fonte * (afast + T_PLACA) / args.d_led

    return {
        "afastamento": afast, "k": k, "angulo": angulo, "r_max": r_max,
        "largura": larg, "altura": alt, "escondido": escondido / desenho.area,
        "borrao": borrao, "torres": (bx, by),
        "estencil": (x1 - x0, y1 - y0),
        "prof_corpo": T_PLACA + args.d_led + LED_CORPO + SUPORTE_LED,
    }


def tolerancia_balanco(desenho, g, d_led):
    """
    Estimativa da área de balanço dos recortes cônicos: perto da borda o
    raio inclina mais de 45° e a borda do furo avança um pouco por camada.
    Soma, ao longo do contorno no estêncil, o avanço além de 45° nos 1,6 mm.
    """
    est = shapely.affinity.scale(desenho, 1 / g["k"], 1 / g["k"], origin=(0, 0))
    area = 0.0
    for p in getattr(est, "geoms", [est]):
        for anel in [p.exterior, *p.interiors]:
            c = np.asarray(anel.coords)
            meio = (c[1:] + c[:-1]) / 2
            comp = np.hypot(*(c[1:] - c[:-1]).T)
            r = np.hypot(meio[:, 0], meio[:, 1])
            avanco = np.clip(T_PLACA * r / d_led - T_PLACA, 0, None)
            area += (comp * avanco).sum() / 2    # metade do contorno avança
    return math.ceil(50 + area)


# ---------------------------------------------------------------------
# 5. Arquivos da peça
# ---------------------------------------------------------------------
def scad_desenho(desenho):
    """Escreve o módulo desenho_parede() com um polygon() por recorte."""
    linhas = ["// Desenho convertido da imagem por tools/luminaria.py (mm na parede)",
              "module desenho_parede() {"]
    # grade de 0,01 mm (o que vai para o arquivo) e sem pontos repetidos ou
    # alinhados: pontos assim quebram o linear_extrude com escala do OpenSCAD
    desenho = shapely.set_precision(desenho, 0.01).simplify(0.005)
    for p in getattr(desenho, "geoms", [desenho]):
        aneis = [p.exterior, *p.interiors]
        pts, caminhos, i = [], [], 0
        for anel in aneis:
            c = list(anel.coords)[:-1]
            pts += c
            caminhos.append(list(range(i, i + len(c))))
            i += len(c)
        txt_pts = ",".join("[%.2f,%.2f]" % xy for xy in pts)
        txt_cam = ",".join("[" + ",".join(map(str, c)) + "]" for c in caminhos)
        linhas.append("    polygon(points=[%s], paths=[%s]);" % (txt_pts, txt_cam))
    linhas.append("}")
    return "\n".join(linhas)


def trocar_bloco(texto, marca, novo):
    """Troca o trecho entre // @@INICIO marca e // @@FIM marca."""
    ini, fim = "// @@INICIO " + marca, "// @@FIM " + marca
    a, b = texto.index(ini), texto.index(fim)
    return texto[:a] + ini + "\n" + novo + "\n" + texto[b:]


def escrever_scad(caminho, desenho, g, args):
    texto = open(MODELO, encoding="utf-8").read()
    parametros = "\n".join([
        'PARTE = "montagem";        // corpo | tampa | espacador | montagem | parede',
        "",
        "// Calculados por tools/luminaria.py para a imagem %s" % os.path.basename(args.imagem),
        "LARGURA = %d;             // mm, largura externa da caixa" % g["largura"],
        "ALTURA = %d;              // mm, altura externa da caixa" % g["altura"],
        "AFASTAMENTO = %d;         // mm, do estêncil até a parede (ângulo do LED %d°)"
        % (g["afastamento"], args.angulo_led),
        "D_LED = %g;               // mm, da ponta do LED ao estêncil" % args.d_led,
    ])
    texto = trocar_bloco(texto, "PARAMETROS", parametros)
    texto = trocar_bloco(texto, "DESENHO", scad_desenho(desenho))
    open(caminho, "w", encoding="utf-8").write(texto)


def escrever_spec(caminho, nome_scad, stls, g, tol, args):
    spec = f"""# Gerado por tools/luminaria.py a partir de {os.path.basename(args.imagem)}
nome: Luminária {args.nome}
descricao: Caixa com LED pontual; o estêncil de trás projeta a imagem com {args.largura:g} mm de largura na parede.
scad: {nome_scad}
perfil: kobra-s1-v2

partes:
  - nome: corpo
    stl: {stls['corpo']}
    parametros: {{PARTE: corpo}}
    corpos: 1
    # Recortes cônicos (seguem os raios do LED) avançam um pouco por camada
    # perto da borda; tolerado estimado pelo contorno do estêncil.
    balanco_area_max_mm2: {tol}
    medidas:
      - {{nome: Largura da caixa, tipo: largura_x, esperado: {g['largura']}, tolerancia: 0.2}}
      - {{nome: Altura da caixa, tipo: largura_y, esperado: {g['altura']}, tolerancia: 0.2}}
      - {{nome: Profundidade, tipo: altura_z, esperado: {g['prof_corpo']:.1f}, tolerancia: 0.2}}

  - nome: tampa
    stl: {stls['tampa']}
    parametros: {{PARTE: tampa}}
    corpos: 1
    medidas:
      - {{nome: Largura da tampa, tipo: largura_x, esperado: {g['largura']}, tolerancia: 0.2}}
      - {{nome: Altura com suporte do LED, tipo: altura_z, esperado: {T_TAMPA + SUPORTE_LED:.1f}, tolerancia: 0.2}}

  - nome: espacador
    stl: {stls['espacador']}
    parametros: {{PARTE: espacador}}
    corpos: 1
    medidas:
      - {{nome: Comprimento, tipo: altura_z, esperado: {g['afastamento']}, tolerancia: 0.2}}
"""
    open(caminho, "w", encoding="utf-8").write(spec)


def escrever_readme(caminho, nome_scad, stls, g, avisos, info, args):
    bx, by = g["torres"]
    linhas_avisos = "\n\n".join(avisos) if avisos else "Nenhum aviso."
    txt = f"""# Luminária {args.nome}

Gerada por `tools/luminaria.py` a partir de `{info['ref']}`. Uma caixa afastada da parede tem um LED pontual dentro, virado para a parede. A placa de trás é um estêncil cônico: a luz só passa pelos recortes e projeta a imagem com {args.largura:g} mm de largura na parede, em volta da caixa. Veja `vistas/simulacao_parede.png`.

## Arquivos

| Arquivo | Conteúdo |
|---|---|
| `{nome_scad}` | Modelo OpenSCAD (PARTE = corpo, tampa, espacador, montagem ou parede) |
| `{stls['corpo']}` | Caixa com o estêncil |
| `{stls['tampa']}` | Tampa com o tubo do LED |
| `{stls['espacador']}` | Espaçador (imprimir 4) |
| `spec.yaml`, `relatorio.md` | Validação pelo `tools/alx3d.py` |
| `{info['ref']}` | Imagem de origem |
| `vistas/` | Vistas, montagem e simulação da luz |

## Medidas

| Medida | Valor |
|---|---|
| Caixa (largura × altura × profundidade) | {g['largura']} × {g['altura']} × {g['prof_corpo']:.1f} mm |
| Estêncil (desenho na placa) | {g['estencil'][0]:.0f} × {g['estencil'][1]:.0f} mm |
| Ponta do LED até o estêncil | {args.d_led:g} mm |
| Afastamento da parede (espaçador) | {g['afastamento']} mm |
| Ampliação na parede | {g['k']:.2f} vezes |
| Abertura usada do LED | {g['angulo']:.0f}° (LED de {args.angulo_led:g}°) |
| Borda borrada estimada na parede | {g['borrao']:.1f} mm (fonte de {args.led_fonte:g} mm) |
| Desenho escondido atrás da caixa | {100 * g['escondido']:.0f}% |
| Pontes criadas nas ilhas | {info['pontes']} |
| Furos na parede (gabarito) | {2 * bx:.0f} × {2 * by:.0f} mm entre centros |
| Parafuso | 4,2 mm, comprimento de {6 + g['afastamento'] + 30} mm ou mais, bucha 6 |

## Avisos

{linhas_avisos}

## Impressão e montagem

Corpo com o estêncil na mesa, tampa com a frente na mesa, espaçadores em pé, sem suporte. Use filamento opaco e escuro (preto é o melhor), camada 0,2 mm e 3 perímetros. Fure a parede pelo gabarito, passe os parafusos por dentro da caixa e pelos espaçadores até a bucha. Encaixe o LED de 5 mm no tubo da tampa (a aba apoia na ponta), passe o fio pela fenda do tubo e pelo rasgo de baixo e feche a tampa por pressão.
"""
    open(caminho, "w", encoding="utf-8").write(txt)


# ---------------------------------------------------------------------
# 6. Simulação da luz na parede
# ---------------------------------------------------------------------
def simular(stl, desenho, g, args, saida, passo=1.0):
    """
    Para cada ponto da parede, segue o raio até o LED e vê se ele atravessa
    o corpo impresso. Em vez de testar triângulos, corta o STL em algumas
    alturas (estêncil, torres, paredes) e testa o ponto onde o raio cruza
    cada corte: é rápido e usa a geometria real do STL.
    """
    import trimesh
    malha = trimesh.load(stl)
    led_z = T_PLACA + args.d_led
    parede_z = -g["afastamento"]
    lim = max(g["r_max"] * 1.1, g["largura"] / 2 + 20)
    xs = np.arange(-lim, lim, passo)
    X, Y = np.meshgrid(xs, xs)
    luz = np.ones(X.shape, bool)

    def no_plano(z):
        """Onde cada raio cruza a altura z (o raio vai da parede ao LED)."""
        t = (z - parede_z) / (led_z - parede_z)
        return X * (1 - t), Y * (1 - t)

    # 1. Fora da área interna a luz bate na parede lateral da caixa
    #    (a caixa é fechada pela tampa); dentro, só sai pelo estêncil.
    xi, yi = no_plano(T_PLACA)
    luz &= (np.abs(xi) < g["largura"] / 2 - PAREDE) & (np.abs(yi) < g["altura"] / 2 - PAREDE)

    # 2. Cortes do STL: no estêncil e a cada 1 mm na altura das torres.
    #    Cada corte vira sólido por paridade (anel dentro de anel = furo).
    for z in [0.05, T_PLACA / 2, T_PLACA - 0.05] + list(np.arange(T_PLACA + 0.5, T_PLACA + 6, 1.0)):
        corte = malha.section(plane_origin=[0, 0, z], plane_normal=[0, 0, 1])
        if corte is None:
            continue
        plano, _ = corte.to_2D(to_2D=np.eye(4))   # identidade: mantém x e y
        solido = Polygon()
        for laco in plano.discrete:
            if len(laco) >= 3:
                solido = solido.symmetric_difference(Polygon(laco).buffer(0))
        luz &= ~shapely.contains_xy(solido, *no_plano(z))
    # queda de brilho com a inclinação do raio (cos³)
    dist = led_z - parede_z
    brilho = luz * (dist / np.sqrt(X ** 2 + Y ** 2 + dist ** 2)) ** 3

    # Conferência: quanto do desenho (fora da caixa) a simulação acendeu
    fora = ~((np.abs(X) < g["largura"] / 2) & (np.abs(Y) < g["altura"] / 2))
    alvo = shapely.contains_xy(desenho, X, Y) & fora
    acesa = (luz & alvo).sum() / max(alvo.sum(), 1)
    print("Simulação: %.0f%% do desenho visível acendeu na parede" % (100 * acesa))
    if acesa < 0.8:
        print("AVISO: pouca luz chegou à parede; confira o corpo (o OpenSCAD pode ter "
              "descartado recortes) e o ângulo do LED.")

    fig, (a1, a2) = plt.subplots(1, 2, figsize=(13, 6.5), facecolor="#222")
    for p in getattr(desenho, "geoms", [desenho]):
        a1.fill(*p.exterior.xy, color="#ffcc66")
        for furo in p.interiors:
            a1.fill(*furo.xy, color="#111")
    a1.set_facecolor("#111"); a1.set_title("Desenho pedido (com pontes)", color="w")
    a2.imshow(brilho, cmap="inferno", origin="lower", extent=[xs[0], xs[-1], xs[0], xs[-1]])
    a2.set_title("Simulação na parede (LED pontual)", color="w")
    for a in (a1, a2):
        a.add_patch(plt.Rectangle((-g["largura"] / 2, -g["altura"] / 2),
                                  g["largura"], g["altura"], color="#666", alpha=0.9))
        a.set_xlim(-lim, lim); a.set_ylim(-lim, lim); a.set_aspect("equal")
        a.tick_params(colors="w")
    fig.savefig(saida, dpi=110, bbox_inches="tight", facecolor="#222")
    plt.close(fig)


# ---------------------------------------------------------------------
# Programa principal
# ---------------------------------------------------------------------
def main():
    ap = argparse.ArgumentParser(description="Gera uma luminária que projeta uma imagem na parede.")
    ap.add_argument("imagem", help="PNG/JPG com a figura escura em fundo claro ou transparente")
    ap.add_argument("--nome", required=True, help="nome curto, minúsculas e hífens (ex.: fenix)")
    ap.add_argument("--pasta", help="pasta da peça (padrão: decoracao/luminaria-<nome>)")
    ap.add_argument("--largura", type=float, default=400, help="largura do desenho na parede, mm")
    ap.add_argument("--inverter", action="store_true", help="a luz passa pelo claro, não pelo escuro")
    ap.add_argument("--limiar", type=float, default=0.5, help="limite claro/escuro, 0 a 1")
    ap.add_argument("--centro-da-tela", action="store_true",
                    help="LED no centro da imagem, não no centro da figura")
    ap.add_argument("--d-led", type=float, default=30, help="ponta do LED até o estêncil, mm")
    ap.add_argument("--angulo-led", type=float, default=120, help="ângulo de abertura do LED, graus")
    ap.add_argument("--afastamento", type=float, help="força o afastamento da parede, mm")
    ap.add_argument("--led-fonte", type=float, default=1.5, help="tamanho da fonte de luz, mm")
    ap.add_argument("--ponte", type=float, default=1.2, help="largura das pontes no estêncil, mm")
    ap.add_argument("--furo-min", type=float, default=0.8, help="menor recorte no estêncil, mm")
    ap.add_argument("--versao", default="v1", help="sufixo dos arquivos (nova versão = arquivo novo)")
    ap.add_argument("--sem-render", action="store_true", help="só escreve .scad, spec e README")
    args = ap.parse_args()

    pasta = args.pasta or os.path.join(PASTA_REPO, "decoracao", "luminaria-" + args.nome)
    os.makedirs(os.path.join(pasta, "vistas"), exist_ok=True)

    # 1 e 2: imagem -> polígonos na parede
    mascara = ler_mascara(args.imagem, args.limiar, args.inverter)
    desenho, mm_px = mascara_para_poligonos(mascara, args.largura, args.centro_da_tela)

    # 3: pontes e limpeza. Primeiro uma estimativa de K para converter as
    # medidas do estêncil (ponte, furo mínimo) para a escala da parede.
    k_est = calcular(desenho, args)["k"]
    desenho = desenho.simplify(0.05 * k_est)
    desenho, pontes = criar_pontes(desenho, args.ponte * k_est)
    desenho, descartados = limpar(desenho, args.furo_min * k_est)
    if desenho.is_empty:
        sys.exit("Nada sobrou do desenho: aumente --largura ou diminua --furo-min.")

    # 4: geometria final
    g = calcular(desenho, args)
    avisos = []
    if g["angulo"] > args.angulo_led + 1:
        avisos.append("O desenho pede %.0f° de abertura e o LED tem %.0f°: as pontas ficarão "
                      "escuras. Aumente o afastamento ou reduza a largura." % (g["angulo"], args.angulo_led))
    if g["escondido"] > 0.15:
        avisos.append("%.0f%% do desenho fica atrás da caixa (%d × %d mm). Use uma imagem com o "
                      "centro vazio ou aumente --largura." % (100 * g["escondido"], g["largura"], g["altura"]))
    if g["borrao"] > 0.03 * args.largura:
        avisos.append("Borda borrada de %.0f mm: aumente --d-led ou use um LED menor." % g["borrao"])
    if descartados:
        avisos.append("%d recorte(s) finos demais foram descartados." % descartados)
    if max(g["largura"], g["altura"]) > 246:
        avisos.append("A caixa passa da mesa da Kobra S1: reduza --largura ou --d-led.")

    # 5: arquivos
    nome_scad = "luminaria_%s_%s.scad" % (args.nome, args.versao)
    stls = {p: "luminaria_%s_%s_%s.stl" % (args.nome, p, args.versao)
            for p in ("corpo", "tampa", "espacador")}
    ref = "referencia" + os.path.splitext(args.imagem)[1].lower()
    if os.path.abspath(args.imagem) != os.path.abspath(os.path.join(pasta, ref)):
        shutil.copy(args.imagem, os.path.join(pasta, ref))
    escrever_scad(os.path.join(pasta, nome_scad), desenho, g, args)
    escrever_spec(os.path.join(pasta, "spec.yaml"), nome_scad, stls, g,
                  tolerancia_balanco(desenho, g, args.d_led), args)
    escrever_readme(os.path.join(pasta, "README.md"), nome_scad, stls, g, avisos,
                    {"ref": ref, "pontes": pontes}, args)

    print("Caixa %d × %d × %.1f mm | afastamento %d mm | ampliação %.2f | abertura %.0f° | "
          "pontes %d | escondido %.0f%% | borrão %.1f mm"
          % (g["largura"], g["altura"], g["prof_corpo"], g["afastamento"], g["k"],
             g["angulo"], pontes, 100 * g["escondido"], g["borrao"]))
    for a in avisos:
        print("AVISO:", a)
    if args.sem_render:
        return 0

    # 6: render e validação pelo alx3d, depois a simulação
    r = subprocess.run([sys.executable, os.path.join(PASTA_TOOLS, "alx3d.py"),
                        os.path.join(pasta, "spec.yaml"), "--forcar"])
    corpo = os.path.join(pasta, stls["corpo"])
    if os.path.exists(corpo):
        simular(corpo, desenho, g, args, os.path.join(pasta, "vistas", "simulacao_parede.png"))
        print("Imagem: vistas/simulacao_parede.png")
    return r.returncode


if __name__ == "__main__":
    sys.exit(main())
