// Estojo do tangran: caixa quadrada de cantos retos com tampa deslizante
// v6: sem imas. Paredes de 4 mm nos quatro lados, entao os cantos da frente
//     fecham a 45 graus de quina a quina. Trava de encaixe: um calombo no
//     meio da parede da frente entra num rebaixo embaixo do bloco da tampa.
//     A tampa curva de leve para cima ao passar e da um clique.
// v5: a frente da tampa virou um bloco da largura da caixa, rente ao topo,
//     com as pontas cortadas a 45 graus. As paredes laterais tem o corte
//     oposto, entao os cantos da frente fecham em meia-esquadria, como
//     caixa de madeira. A borda acima da canaleta subiu para 2,7 mm.
// v4: igual a v3, com TANGRAN (com N) na tampa, como na caixa original.
// v3: trava por um par de imas de 6 x 2 mm, puxador na borda da frente da
// tampa e inscricoes em relevo (TANGRAN e Daniella). A tampa agora imprime
// com a face de baixo na mesa. A parede da frente engrossou para caber o ima.
// Duas pecas: "caixa" e "tampa". Exporte um STL por vez.
// Unidades: mm. L = medida passada por Alex, E = valor escolhido no projeto.
//
// Fontes (licenca SIL Open Font License, Google Fonts):
//   Limelight-Regular.ttf  (TANGRAN, estilo art deco)
//   Pacifico-Regular.ttf   (Daniella, letra cursiva)
// Os dois .ttf ficam na subpasta fontes/, ao lado deste arquivo.
use <fontes/Limelight-Regular.ttf>
use <fontes/Pacifico-Regular.ttf>

/* [Peca] */
parte = "montagem"; // [caixa, tampa, montagem]
abertura = 0;       // quanto a tampa aparece puxada na montagem (so visual)

/* [Espaco util] */
lado_util   = 165;  // L: lado do espaco interno quadrado
altura_util = 30;   // L: altura util abaixo da tampa
folga       = 2;    // L: folga minima (aplicada por lado e na altura)

/* [Caixa] */
parede      = 4.0;  // E: paredes laterais e de tras
parede_fr   = 4.0;  // E: parede da frente, igual as laterais (v6)
fundo       = 2.4;  // E: espessura do fundo
borda_topo  = 2.7;  // E: material acima da canaleta (v5: topo da caixa = topo do bloco)

/* [Tampa] */
tampa_esp   = 3.2;  // E: espessura da tampa
canal_prof  = 1.8;  // E: profundidade da canaleta na parede
folga_tampa = 0.3;  // E: folga da tampa na canaleta (lado e altura)

/* [Trava de encaixe] */
cal_alt     = 0.4;  // E: altura do calombo no topo da parede da frente
cal_larg    = 10;   // E: largura do calombo (ao longo da frente)
cal_base    = 2.0;  // E: base do calombo, da frente para tras (rampas a 45 graus)
cal_folga   = 0.2;  // E: folga do calombo no rebaixo (lados e frente/tras)
reb_prof    = 0.5;  // E: profundidade do rebaixo e do canal embaixo da tampa
ress_base   = 1.0;  // E: base do ressalto que passa por cima do calombo

/* [Bloco da frente da tampa] */
folga_mitra = 0.3;  // E: folga entre o bloco e as paredes, no corte a 45 graus

/* [Inscricoes] */
relevo      = 0.6;  // E: altura das letras (3 camadas de 0,2)
tit_texto   = "TANGRAN";  // L: grafia da caixa original, escolhida por Alex
tit_larg    = 136;  // E: largura do TANGRAN
tit_y       = 107;  // E: centro do TANGRAN, medido da frente da tampa
mold_linha  = 1.2;  // E: espessura da linha da moldura
mold_folga  = 7;    // E: distancia da moldura ate as letras
nome_texto  = "Daniella";
nome_larg   = 92;   // E: largura do Daniella
nome_y      = 57;   // E: centro do Daniella, medido da frente da tampa

OV  = 0.1;          // sobreposicao para fundir solidos
EPS = 0.01;         // espessura minima usada nos hulls
$fn = 96;

// ---------- medidas derivadas ----------
in_x    = lado_util + 2 * folga;            // vao interno (largura)
in_y    = lado_util + 2 * folga;            // vao interno (profundidade)
cx_x    = in_x + 2 * parede;                // largura externa
cx_y    = in_y + parede_fr + parede;        // profundidade externa
z_canal = fundo + altura_util + folga;      // piso da canaleta = face de baixo da tampa
canal_h = tampa_esp + folga_tampa;          // altura da canaleta na face interna
cx_z    = z_canal + canal_h + borda_topo;   // altura externa da caixa
y_fim   = cx_y - parede + canal_prof;       // fundo da canaleta traseira

cb   = canal_prof - folga_tampa;            // quanto a tampa entra em cada canaleta
tp_x = in_x + 2 * cb;                       // largura da tampa
tp_y = y_fim - folga_tampa;                 // comprimento da tampa (da frente ao fundo)

cal_y   = parede_fr / 2;                    // centro do calombo = meio da parede da frente
reb_y1  = cal_y + cal_base / 2 + cal_folga; // fim do rebaixo, atras do calombo

echo(str("Caixa externa: ", cx_x, " x ", cx_y, " x ", cx_z));
echo(str("Tampa: ", tp_x, " x ", tp_y, " x ", tampa_esp));
echo(str("Espaco util: ", in_x, " x ", in_y, " x ", z_canal - fundo));

// ---------- canaletas ----------
// Secao: altura canal_h na face interna, teto descendo a 45 graus ate a
// profundidade canal_prof. Assim a caixa imprime em pe sem suporte.
module canal_y(x0, sentido) {
    hull() {
        translate([sentido > 0 ? x0 - OV : x0 - EPS, -OV, z_canal])
            cube([OV + EPS, y_fim + OV, canal_h]);
        translate([sentido > 0 ? x0 + canal_prof - EPS : x0 - canal_prof, -OV, z_canal])
            cube([EPS, y_fim + OV, canal_h - canal_prof]);
    }
}

module canal_tras() {
    y0 = cx_y - parede;
    hull() {
        translate([parede - canal_prof, y0 - OV, z_canal])
            cube([in_x + 2 * canal_prof, OV + EPS, canal_h]);
        translate([parede - canal_prof, y0 + canal_prof - EPS, z_canal])
            cube([in_x + 2 * canal_prof, EPS, canal_h - canal_prof]);
    }
}

// ---------- meia-esquadria da frente ----------
// Contorno, visto de cima, do vao da frente acima de z_canal (coordenadas da caixa).
// Nos cantos a linha sai da quina externa a 45 graus ate a face interna da
// parede lateral. O bloco da tampa ocupa este contorno, recuado folga_mitra.
module contorno_frente() {
    e = 1;  // passa um pouco da quina para o corte sair limpo
    polygon([
        [-e, -e],
        [parede, parede_fr],                  // fim da diagonal esquerda
        [cx_x - parede, parede_fr],           // fim da diagonal direita
        [cx_x + e, -e]
    ]);
}

// Bloco da frente da tampa (coordenadas da caixa, base em z = 0).
module bloco_frente() {
    linear_extrude(cx_z - z_canal)
        intersection() {
            offset(delta = -folga_mitra) contorno_frente();
            square([cx_x, parede_fr]);        // corta a frente em y = 0
        }
}

// ---------- caixa ----------
// Origem no canto frontal esquerdo inferior. A frente fica em y = 0.
module caixa() {
    difference() {
        cube([cx_x, cx_y, cx_z]);
        // vao interno
        translate([parede, parede_fr, fundo]) cube([in_x, in_y, cx_z]);
        // vao do bloco da tampa acima da parede da frente, com os cantos a 45 graus
        translate([0, 0, z_canal]) linear_extrude(cx_z) contorno_frente();
        canal_y(parede, -1);              // canaleta esquerda
        canal_y(cx_x - parede, +1);       // canaleta direita
        canal_tras();                     // canaleta traseira
    }
    // calombo da trava no topo da parede da frente, rampas a 45 graus
    translate([cx_x / 2, cal_y, z_canal - OV]) trapezio(cal_base, cal_alt + OV, cal_larg);
}

// Prisma de secao trapezio, centrado em x e y, base em z = 0.
// base: largura embaixo (em y); alt: altura; comp: comprimento em x.
// Lados a 45 graus: o topo tem base - 2 * alt.
module trapezio(base, alt, comp) {
    rotate([90, 0, 90]) translate([0, 0, -comp / 2])
        linear_extrude(comp)
            polygon([[-base / 2, 0], [base / 2, 0],
                     [base / 2 - alt, alt], [-base / 2 + alt, alt]]);
}

// ---------- inscricoes ----------
// Desenho 2D centrado na origem, ajustado a largura pedida.
module letreiro(texto, fonte, larg) {
    resize([larg, 0], auto = [true, true])
        text(texto, size = 10, font = fonte, halign = "center", valign = "center");
}

// Moldura retangular em volta do TANGRAN (linha de mold_linha).
module moldura() {
    alt_tit = 10 * tit_larg / 72;           // altura aproximada das letras
    w = tit_larg + 2 * mold_folga;
    h = alt_tit + 2 * mold_folga;
    difference() {
        square([w, h], center = true);
        square([w - 2 * mold_linha, h - 2 * mold_linha], center = true);
    }
}

// ---------- tampa ----------
// Origem no canto frontal esquerdo inferior, face de baixo em z = 0.
// Imprime nessa mesma posicao: face de baixo na mesa.
module tampa() {
    difference() {
        // corpo: chanfro de 45 graus nas bordas de cima dos lados e do fundo,
        // acompanhando o teto das canaletas. A frente fica reta.
        hull() {
            cube([tp_x, tp_y, tampa_esp - cb]);
            translate([cb, 0, 0]) cube([tp_x - 2 * cb, tp_y - cb, tampa_esp]);
        }
        // trava: rebaixo sobre o calombo e canal ate o fundo da tampa,
        // para o calombo nao raspar enquanto a tampa corre
        trava_tampa();
    }
    // bloco da frente: serve de puxador e fecha os cantos em meia-esquadria
    difference() {
        translate([-(parede - cb), 0, 0]) bloco_frente();
        trava_tampa();
    }
    // ressalto: a unica parte que passa por cima do calombo (da o clique).
    // Fica logo atras do rebaixo. Estreito embaixo, lados a 45 graus.
    ress_y = reb_y1 + reb_prof;             // inicio da base do ressalto
    translate([tp_x / 2 - (cal_larg + 2 * cal_folga) / 2 - OV, 0, 0])
        rotate([90, 0, 90]) linear_extrude(cal_larg + 2 * cal_folga + 2 * OV)
            polygon([[ress_y, 0], [ress_y + ress_base, 0],
                     [ress_y + ress_base + reb_prof + OV, reb_prof + OV],
                     [ress_y - reb_prof - OV, reb_prof + OV]]);
    // inscricoes em relevo na face de cima
    translate([tp_x / 2, 0, tampa_esp - OV]) linear_extrude(relevo + OV) {
        translate([0, tit_y]) letreiro(tit_texto, "Limelight", tit_larg);
        translate([0, tit_y]) moldura();
        translate([0, nome_y]) letreiro(nome_texto, "Pacifico", nome_larg);
    }
}

// Rebaixo e canal embaixo da tampa (coordenadas da tampa).
// Vai de logo a frente do calombo ate o fundo da tampa. O ressalto e
// devolvido depois, logo atras do rebaixo.
module trava_tampa() {
    y0 = cal_y - cal_base / 2 - cal_folga;  // frente do rebaixo
    translate([tp_x / 2 - (cal_larg + 2 * cal_folga) / 2, y0, -OV])
        cube([cal_larg + 2 * cal_folga, tp_y - y0 + OV, reb_prof + OV]);
}

// ---------- saida ----------
if (parte == "caixa") {
    caixa();     // imprime em pe, fundo na mesa
} else if (parte == "tampa") {
    tampa();     // imprime com a face de baixo na mesa, letras e bloco para cima
} else {
    color("burlywood") caixa();
    color("orange")
        translate([parede - cb, -abertura, z_canal]) tampa();
}
