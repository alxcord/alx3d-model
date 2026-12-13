// =====================================================================
// Luminária de parede com desenho de luz - modelo genérico
// ---------------------------------------------------------------------
// Este arquivo é o MODELO usado por tools/luminaria.py. O script troca
// os blocos marcados com @@ pelos parâmetros calculados e pelo desenho
// convertido da imagem. Sozinho, ele renderiza um exemplo (asas).
//
// Como funciona: a caixa fica afastada da parede por 4 espaçadores.
// Um LED pontual dentro dela, voltado para a parede, ilumina a placa de
// trás (o "estêncil"). A luz só passa pelos recortes e projeta o desenho
// ampliado na parede, em volta da caixa. A frente é fechada.
//
// Projeção (triângulos semelhantes, LED como ponto):
//   ampliação K = (D_LED + T_PLACA + AFASTAMENTO) / D_LED
//   o recorte na placa é o desenho da parede dividido por K.
// Os recortes são cônicos (seguem os raios do LED), assim a espessura
// da placa não "come" a luz nas bordas.
//
// Peças (PARTE): corpo | tampa | espacador | montagem | parede (2D).
// Impressão: corpo com o estêncil na mesa, tampa com a frente na mesa,
// espaçador em pé. Nenhuma precisa de suporte.
// =====================================================================

// @@INICIO PARAMETROS
PARTE = "montagem";        // corpo | tampa | espacador | montagem | parede

// --- Caixa (mm) --------------------------------------------------------
LARGURA = 130;             // largura externa da caixa
ALTURA = 130;              // altura externa da caixa
AFASTAMENTO = 60;          // da placa de trás até a parede (= espaçador)

// --- LED (padrão: LED 5 mm de ângulo largo) -----------------------------
D_LED = 30;                // da ponta do LED até a face interna do estêncil
// @@FIM PARAMETROS

PAREDE = 2;                // mm, espessura das paredes laterais
T_PLACA = 1.6;             // mm, espessura do estêncil (fino = borda nítida)
LED_FURO = 5.2;            // mm, furo do LED 5 mm (5,0 + folga)
LED_CORPO = 8.6;           // mm, da aba do LED até a ponta (E, LED 5 mm comum)
SUPORTE_LED = 8;           // mm, comprimento do tubo que segura o LED
FIO_LARG = 6;              // mm, rasgo para o fio na borda de baixo
FIO_ALT = 4;               // mm

// --- Fixação -----------------------------------------------------------
PARAFUSO = 4.6;            // mm, furo para parafuso 4,2 (bucha 6) (E)
CABECA = 9;                // mm, rebaixo para a cabeça do parafuso (E)
BOSS = 16;                 // mm, diâmetro das torres de fixação nos cantos
BOSS_ALT = 6;              // mm, altura da torre acima do estêncil
ESPACADOR_D = 12;          // mm, diâmetro externo do espaçador

// --- Encaixe da tampa --------------------------------------------------
FOLGA = 0.15;              // mm por lado, encaixe justo (perfil kobra-s1-v2)
T_TAMPA = 2.4;             // mm, espessura da tampa
ABA_ALT = 5;               // mm, altura da aba que entra na caixa
ABA_ESP = 1.6;             // mm, espessura da aba

OV = 0.1;                  // mm, sobreposição para unir sólidos
$fn = 48;

// --- Valores derivados (não editar) ------------------------------------
K = (D_LED + T_PLACA + AFASTAMENTO) / D_LED;        // ampliação na parede
PROF_INT = D_LED + LED_CORPO + SUPORTE_LED;         // profundidade interna
ALT_CORPO = T_PLACA + PROF_INT;                     // altura do corpo (eixo Z)
BOSS_POS = [LARGURA / 2 - PAREDE - BOSS / 2,        // centro das torres
            ALTURA / 2 - PAREDE - BOSS / 2];

echo(str("Ampliacao K = ", K, " | parafuso recomendado >= ",
         BOSS_ALT + AFASTAMENTO + 30, " mm"));

// =====================================================================
// Desenho 2D em mm da PAREDE, centrado no eixo do LED
// =====================================================================
// @@INICIO DESENHO
// Exemplo: duas asas em leque, 9 penas de cada lado
module pena(a, r1, r2, w1, w2) {
    hull() {
        rotate(a) translate([r1, 0]) circle(d = w1);
        rotate(a) translate([r2, 0]) circle(d = w2);
    }
}
module desenho_parede() {
    for (lado = [0, 1]) mirror([lado, 0])
        for (i = [0 : 8]) {
            a = -25 + i * 12.5;                        // de -25° a 75°
            pena(a, 75, 120 + 55 * sin(18 * (i + 1)), 4, 14);
        }
}
// @@FIM DESENHO

// =====================================================================
// Corpo: estêncil na mesa (z = 0 é a face voltada para a parede)
// =====================================================================

// Volume a remover do estêncil: o desenho reduzido por K na face interna
// e alargado seguindo os raios do LED até a face externa.
module recorte_conico() {
    z0 = -OV;
    z1 = T_PLACA + OV;
    s0 = (D_LED + T_PLACA - z0) / D_LED;   // escala do raio em z0
    s1 = (D_LED + T_PLACA - z1) / D_LED;   // escala do raio em z1
    translate([0, 0, z0])
        linear_extrude(height = z1 - z0, scale = s1 / s0)
            scale(s0 / K) desenho_parede();
}

// Torres dos cantos: furo do parafuso e rebaixo da cabeça por dentro.
// O próprio parafuso centraliza o espaçador.
module torres(solido) {
    for (sx = [-1, 1], sy = [-1, 1])
        translate([sx * BOSS_POS[0], sy * BOSS_POS[1], 0])
            if (solido)
                cylinder(d = BOSS, h = T_PLACA + BOSS_ALT);
            else {
                translate([0, 0, -OV]) cylinder(d = PARAFUSO, h = 50);
                translate([0, 0, 3]) cylinder(d = CABECA, h = 50);  // 3 mm de piso
            }
}

module corpo() {
    difference() {
        union() {
            difference() {                       // caixa aberta em cima
                translate([-LARGURA / 2, -ALTURA / 2, 0])
                    cube([LARGURA, ALTURA, ALT_CORPO]);
                translate([-LARGURA / 2 + PAREDE, -ALTURA / 2 + PAREDE, T_PLACA])
                    cube([LARGURA - 2 * PAREDE, ALTURA - 2 * PAREDE, ALT_CORPO]);
            }
            torres(true);
        }
        recorte_conico();
        torres(false);
        // rasgo do fio na borda de baixo (lado -Y), junto da tampa
        translate([-FIO_LARG / 2, -ALTURA / 2 - OV, ALT_CORPO - FIO_ALT])
            cube([FIO_LARG, PAREDE + 2 * OV, FIO_ALT + OV]);
    }
}

// =====================================================================
// Tampa: face da frente na mesa, aba e suporte do LED para cima
// =====================================================================
module tampa() {
    li = LARGURA - 2 * PAREDE - 2 * FOLGA;    // medida externa da aba
    ai = ALTURA - 2 * PAREDE - 2 * FOLGA;
    translate([-LARGURA / 2, -ALTURA / 2, 0]) cube([LARGURA, ALTURA, T_TAMPA]);
    // aba que entra na caixa, com o rasgo do fio
    difference() {
        translate([-li / 2, -ai / 2, T_TAMPA - OV]) cube([li, ai, ABA_ALT + OV]);
        translate([-li / 2 + ABA_ESP, -ai / 2 + ABA_ESP, T_TAMPA - 2 * OV])
            cube([li - 2 * ABA_ESP, ai - 2 * ABA_ESP, ABA_ALT + 3 * OV]);
        translate([-FIO_LARG / 2, -ai / 2 - OV, T_TAMPA])
            cube([FIO_LARG, ABA_ESP + 2 * OV, ABA_ALT + OV]);
    }
    // tubo do LED: a aba do LED apoia na ponta do tubo, as pernas
    // entram no tubo e saem pela fenda lateral
    difference() {
        translate([0, 0, T_TAMPA - OV]) cylinder(d = LED_FURO + 3.2, h = SUPORTE_LED + OV);
        translate([0, 0, T_TAMPA]) cylinder(d = LED_FURO, h = SUPORTE_LED + OV);
        translate([-1.5, -LED_FURO, T_TAMPA]) cube([3, LED_FURO, SUPORTE_LED + OV]);
    }
}

// Espaçador: tubo entre a caixa e a parede (imprimir 4)
module espacador() {
    difference() {
        cylinder(d = ESPACADOR_D, h = AFASTAMENTO);
        translate([0, 0, -OV]) cylinder(d = PARAFUSO, h = AFASTAMENTO + 10);
    }
}

// Montagem (só para visualizar; não imprimir)
module montagem() {
    corpo();
    translate([0, 0, ALT_CORPO + T_TAMPA]) mirror([0, 0, 1]) tampa();
    for (sx = [-1, 1], sy = [-1, 1])
        translate([sx * BOSS_POS[0], sy * BOSS_POS[1], -AFASTAMENTO]) espacador();
    %translate([0, 0, -AFASTAMENTO - 1]) linear_extrude(1) desenho_parede();
}

if (PARTE == "corpo") corpo();
else if (PARTE == "tampa") tampa();
else if (PARTE == "espacador") espacador();
else if (PARTE == "parede") desenho_parede();
else montagem();
