// Estojo do tangran: caixa quadrada de cantos retos com tampa deslizante
// v2: o furo da tampa virou um rebaixo raso para o polegar. A caixa nao mudou.
// Segue a caixa de madeira original: a tampa corre em canaletas nas laterais
// e no fundo, e passa por cima da parede da frente, que e mais baixa.
// Trava: lingueta flexivel na ponta da tampa, com um dente que encaixa num
// rebaixo no topo da parede da frente. Da um clique ao fechar.
// Duas pecas: "caixa" e "tampa". Exporte um STL por vez.
// Unidades: mm. L = medida passada por Alex, E = valor escolhido no projeto.

/* [Peca] */
parte = "montagem"; // [caixa, tampa, montagem]
abertura = 0;       // quanto a tampa aparece puxada na montagem (so visual)

/* [Espaco util] */
lado_util   = 165;  // L: lado do espaco interno quadrado
altura_util = 30;   // L: altura util abaixo da tampa
folga       = 2;    // L: folga minima (aplicada por lado e na altura)

/* [Caixa] */
parede      = 4.0;  // E: paredes (a canaleta ocupa parte delas)
fundo       = 2.4;  // E: espessura do fundo
borda_topo  = 1.0;  // E: material acima da canaleta, na face interna

/* [Tampa] */
tampa_esp   = 3.2;  // E: espessura da tampa
canal_prof  = 1.8;  // E: profundidade da canaleta na parede
folga_tampa = 0.3;  // E: folga da tampa na canaleta (lado e altura)
reb_larg    = 20;   // E: largura do rebaixo para o polegar (no lugar do furo da v1)
reb_comp    = 28;   // E: comprimento do rebaixo, no sentido em que a tampa corre
reb_prof    = 1.2;  // E: profundidade do rebaixo (6 camadas de 0,2)
reb_dist    = 50;   // E: centro do rebaixo ate a frente da tampa (atras da lingueta)

/* [Lingueta da trava] */
ling_larg   = 20;   // E: largura da lingueta
ling_comp   = 30;   // E: comprimento da lingueta (a partir da frente)
ling_esp    = 2.0;  // E: espessura da lingueta (mais fina para flexionar)
corte       = 1.2;  // E: largura do recorte em U
dente_alt   = 0.8;  // E: quanto o dente desce abaixo da face da tampa
dente_topo  = 0.6;  // E: ponta reta do dente
folga_dente = 0.2;  // E: folga do dente no rebaixo

OV  = 0.1;          // sobreposicao para fundir solidos
EPS = 0.01;         // espessura minima usada nos hulls
$fn = 96;

// ---------- medidas derivadas ----------
in_x    = lado_util + 2 * folga;            // vao interno (largura)
in_y    = lado_util + 2 * folga;            // vao interno (profundidade)
cx_x    = in_x + 2 * parede;                // largura externa
cx_y    = in_y + 2 * parede;                // profundidade externa
z_canal = fundo + altura_util + folga;      // piso da canaleta = face de baixo da tampa
canal_h = tampa_esp + folga_tampa;          // altura da canaleta na face interna
cx_z    = z_canal + canal_h + borda_topo;   // altura externa da caixa
y_fim   = cx_y - parede + canal_prof;       // fundo da canaleta traseira

cb   = canal_prof - folga_tampa;            // quanto a tampa entra em cada canaleta
tp_x = in_x + 2 * cb;                       // largura da tampa
tp_y = y_fim - folga_tampa;                 // comprimento da tampa (da frente ao fundo)

dente_y  = parede / 2;                      // centro do dente = meio da parede da frente
ling_sub = tampa_esp - ling_esp;            // quanto a lingueta e afinada por baixo

echo(str("Caixa externa: ", cx_x, " x ", cx_y, " x ", cx_z));
echo(str("Tampa: ", tp_x, " x ", tp_y, " x ", tampa_esp));
echo(str("Espaco util: ", in_x, " x ", in_y, " x ", z_canal - fundo));

// ---------- perfil trapezio (dente e rebaixo) ----------
// Trapezio no plano Y-Z com lados a 45 graus, extrudado em X e centrado.
// A base larga fica em z = 0 e a ponta em z = -alt.
module trapezio(topo, alt, comp) {
    base = topo + 2 * alt;
    rotate([90, 0, 90]) linear_extrude(comp, center = true)
        polygon([[-base / 2, 0], [base / 2, 0], [topo / 2, -alt], [-topo / 2, -alt]]);
}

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

// ---------- caixa ----------
// Origem no canto frontal esquerdo inferior. A frente fica em y = 0.
module caixa() {
    difference() {
        cube([cx_x, cx_y, cx_z]);
        // vao interno
        translate([parede, parede, fundo]) cube([in_x, in_y, cx_z]);
        // parede da frente rebaixada ate o piso da canaleta
        translate([-OV, -OV, z_canal]) cube([cx_x + 2 * OV, parede + 2 * OV, cx_z]);
        canal_y(parede, -1);              // canaleta esquerda
        canal_y(cx_x - parede, +1);       // canaleta direita
        canal_tras();                     // canaleta traseira
        // rebaixo do dente no topo da parede da frente
        translate([cx_x / 2, dente_y, z_canal + OV])
            trapezio(dente_topo + 2 * folga_dente, dente_alt + folga_dente + OV, ling_larg);
    }
}

// ---------- tampa ----------
// Origem no canto frontal esquerdo inferior, face de baixo em z = 0.
module tampa() {
    x0 = tp_x / 2 - ling_larg / 2;          // borda esquerda da lingueta
    difference() {
        // corpo: chanfro de 45 graus nas bordas de cima dos lados e do fundo,
        // acompanhando o teto das canaletas. A frente fica reta.
        hull() {
            cube([tp_x, tp_y, tampa_esp - cb]);
            translate([cb, 0, 0]) cube([tp_x - 2 * cb, tp_y - cb, tampa_esp]);
        }
        // rebaixo para o polegar: oblongo raso na face de cima, sem furar a tampa.
        // Paredes retas, para o polegar ter apoio ao puxar a tampa para a frente.
        translate([tp_x / 2, reb_dist, tampa_esp - reb_prof])
            linear_extrude(reb_prof + OV) hull() {
                translate([0, -(reb_comp - reb_larg) / 2]) circle(d = reb_larg);
                translate([0,  (reb_comp - reb_larg) / 2]) circle(d = reb_larg);
            }
        // dois cortes paralelos a partir da frente soltam a lingueta;
        // ela fica presa a tampa so pela raiz, em y = ling_comp
        translate([x0 - corte, -OV, -OV]) cube([corte, ling_comp + OV, tampa_esp + 2 * OV]);
        translate([x0 + ling_larg, -OV, -OV]) cube([corte, ling_comp + OV, tampa_esp + 2 * OV]);
        // lingueta mais fina: afinada por baixo
        translate([x0 - OV, -OV, -OV]) cube([ling_larg + 2 * OV, ling_comp + OV, ling_sub + OV]);
    }
    // dente sob a ponta da lingueta: bloco que liga a lingueta ate a face
    // da tampa, mais a ponta em trapezio que desce dente_alt abaixo dela
    base = dente_topo + 2 * dente_alt;
    translate([tp_x / 2 - (ling_larg - 2) / 2, dente_y - base / 2, -OV])
        cube([ling_larg - 2, base, ling_sub + 2 * OV]);
    translate([tp_x / 2, dente_y, 0])
        trapezio(dente_topo, dente_alt, ling_larg - 2);
}

// ---------- saida ----------
if (parte == "caixa") {
    caixa();     // imprime em pe, fundo na mesa
} else if (parte == "tampa") {
    // imprime de cabeca para baixo: face de cima na mesa, dente para cima
    translate([0, tp_y, tampa_esp]) rotate([180, 0, 0]) tampa();
} else {
    color("burlywood") caixa();
    color("orange")
        translate([parede - cb, -abertura, z_canal]) tampa();
}
