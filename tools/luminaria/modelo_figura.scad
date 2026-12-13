// =====================================================================
// Luminária de figura - modelo genérico (modo "figura")
// ---------------------------------------------------------------------
// Este arquivo é o MODELO usado por tools/luminaria_figura.py. O script
// troca os blocos marcados com @@ pelos parâmetros e pelos desenhos
// convertidos das imagens. Sozinho, ele renderiza um exemplo.
//
// Como funciona: a peça é a própria figura, uma "caixa" rasa com a forma
// da silhueta, presa à parede. A frente é a figura (com vazados que
// brilham). Um LED dentro, virado para a parede, fica a H_LED da parede.
// A luz só sai para a parede pelas fendas da saia (a lateral da figura).
//
// Projeção (raios rasantes): o raio que chega ao ponto da parede a uma
// distância R do pé do LED cruza a saia (a uma distância rho do eixo) na
// altura z = H_LED * (1 - rho / R). Ou seja, cada ponto do desenho da
// parede corresponde a um ponto da saia. Em vez de fazer essa conta
// ponto a ponto, o modelo corta a saia com o "cone" que vai do desenho
// na parede até o LED: linear_extrude(scale = 0) do desenho. O resultado
// é exato para qualquer forma de silhueta e qualquer desenho.
//
// Coordenadas de modelagem: z = 0 na parede, frente em z = PROF, LED no
// eixo (0, 0, H_LED). Para imprimir, a peça é virada com a frente na mesa.
// =====================================================================

// @@INICIO PARAMETROS
PARTE = "figura";          // figura (para imprimir) | montagem | parede (2D) | frente (2D)
PROF = 45;                 // mm, distância da frente da figura até a parede
H_LED = 28;                // mm, da parede até a ponta do LED
POSTES = [[0, 45], [0, -45]];  // mm, centros dos postes de fixação (no plano da parede)
FIO = [0, -60];            // mm, ponto da borda por onde sai o fio
// @@FIM PARAMETROS

PAREDE = 2.0;              // mm, espessura da saia (2 mm: fendas de viés deixam lascas)
T_FRENTE = 2.4;            // mm, espessura da frente
Z_MIN = 4;                 // mm, aro inteiro junto da parede (segura a peça)
Z_TOPO = 2;                // mm, folga entre a fenda mais alta e o LED
LED_FURO = 5.2;            // mm, LED de 5 mm
LED_CORPO = 8.6;           // mm, da aba até a ponta do LED (E)
POSTE = [14, 24];          // mm, largura e comprimento do poste (formato pílula)
CABECA = 8.5;              // mm, cabeça do parafuso (E)
PARAFUSO = 4.5;            // mm, corpo do parafuso (E)
LABIO = 2.5;               // mm, espessura do lábio que segura a cabeça
CURSO = 8;                 // mm, quanto a cabeça corre no buraco de fechadura
FIO_LARG = 6;              // mm
OV = 0.1;
$fn = 40;

// =====================================================================
// Desenhos 2D (mm, centrados no eixo do LED)
// =====================================================================
// @@INICIO FIGURA
// Exemplo: figura em forma de gota com um coração vazado.
// contorno() é a silhueta cheia; vazados() são os recortes da frente.
module contorno() {
    hull() { translate([0, 25]) circle(r = 32); translate([0, -55]) circle(r = 12); }
}
module vazados() { translate([0, 5]) scale(0.5) heart(); }
module heart() {
    rotate(45) { square(20, center = true);
                 translate([0, 10]) circle(r = 10); translate([10, 0]) circle(r = 10); }
}
// @@FIM FIGURA

// @@INICIO DESENHO
// Exemplo: duas asas em leque projetadas na parede
module pena(a, r1, r2, w1, w2) {
    hull() { rotate(a) translate([r1, 0]) circle(d = w1);
             rotate(a) translate([r2, 0]) circle(d = w2); }
}
module desenho_parede() {
    for (lado = [0, 1]) mirror([lado, 0])
        for (i = [0 : 8]) pena(-30 + i * 11, 50, 130 + 50 * sin(18 * (i + 1)), 6, 22);
}
// @@FIM DESENHO

// =====================================================================
// Partes
// =====================================================================

// Cones de luz: do desenho na parede até o LED, só na faixa útil da saia
// (para antes do LED: scale = 0 deixa a malha aberta no OpenSCAD 2021)
module cones() {
    z0 = -OV;
    z1 = H_LED - 1;
    intersection() {
        translate([0, 0, z0])
            linear_extrude(height = z1 - z0, scale = (H_LED - z1) / (H_LED - z0))
                scale((H_LED - z0) / H_LED) desenho_parede();
        translate([-1000, -1000, Z_MIN]) cube([2000, 2000, H_LED - Z_TOPO - Z_MIN]);
    }
}

// Saia: a lateral da figura, da parede até a frente
module saia() {
    linear_extrude(PROF)
        difference() { contorno(); offset(delta = -PAREDE) contorno(); }
}

// Frente: a figura com os vazados (os vazados não invadem a saia)
module frente() {
    translate([0, 0, PROF - T_FRENTE]) linear_extrude(T_FRENTE)
        difference() {
            contorno();
            intersection() { offset(delta = -PAREDE - 0.8) contorno(); vazados(); }
        }
}

// Tubo do LED: sai da frente para dentro; a aba do LED apoia na ponta
// e o LED fica virado para a parede com a ponta em H_LED
module tubo_led() {
    z0 = H_LED + LED_CORPO;
    difference() {
        translate([0, 0, z0]) cylinder(d = LED_FURO + 3.2, h = PROF - z0);
        translate([0, 0, z0 - OV]) cylinder(d = LED_FURO, h = PROF - T_FRENTE - z0 + OV);
        translate([-1.5, -LED_FURO, z0 - OV]) cube([3, LED_FURO, PROF - T_FRENTE - z0 + OV]);
    }
}

// Poste com buraco de fechadura na ponta da parede: a cabeça do parafuso
// entra no furo largo e desce pela fenda
module pilula(l, c) { hull() { translate([0, c / 2 - l / 2]) circle(d = l);
                              translate([0, -c / 2 + l / 2]) circle(d = l); } }
module postes(solido) {
    for (p = POSTES) translate([p[0], p[1], 0])
        if (solido) linear_extrude(PROF) pilula(POSTE[0], POSTE[1]);
        else {
            // furo de entrada da cabeça embaixo: a peça desce e o
            // parafuso fica na ponta de cima da fenda
            translate([0, -CURSO / 2, -OV]) cylinder(d = CABECA, h = LABIO + 2 * OV);
            translate([0, 0, -OV]) linear_extrude(LABIO + 2 * OV) pilula(PARAFUSO, CURSO + PARAFUSO);
            // câmara onde a cabeça corre
            translate([0, 0, LABIO]) linear_extrude(4) pilula(CABECA, CURSO + CABECA);
        }
}

// Rasgo do fio na borda junto da parede
module rasgo_fio() {
    translate([FIO[0], FIO[1], -OV]) rotate(atan2(FIO[1], FIO[0]))
        translate([-10, -FIO_LARG / 2, 0]) cube([20, FIO_LARG, Z_MIN - 1]);
}

// A luminária em coordenadas da parede
module luminaria() {
    difference() {
        union() {
            difference() { saia(); cones(); }
            frente();
            intersection() { postes(true); linear_extrude(PROF) contorno(); }
            tubo_led();
        }
        postes(false);
        rasgo_fio();
    }
}

if (PARTE == "figura")
    translate([0, 0, PROF]) rotate([180, 0, 0]) luminaria();   // frente na mesa
else if (PARTE == "parede") desenho_parede();
else if (PARTE == "frente") difference() { contorno(); vazados(); }
else {
    luminaria();
    %translate([0, 0, -1]) linear_extrude(1) desenho_parede();
}
