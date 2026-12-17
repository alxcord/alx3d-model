# estojo-tangran

Caixa quadrada de cantos retos com tampa deslizante para guardar o tangran. Substitui a caixa de madeira original. A tampa corre em canaletas nas laterais e no fundo e passa por cima da parede da frente, que é mais baixa.

Versão atual: v6. Todas as paredes têm 4 mm. Uma trava de encaixe segura a tampa fechada, sem ímã e sem cola: um calombo de 0,4 mm no meio do topo da parede da frente entra num rebaixo embaixo da tampa e dá um clique. Um canal embaixo da tampa evita que ela raspe no calombo no resto do curso. A frente da tampa é um bloco da largura da caixa, rente ao topo, que serve de puxador. Os cantos da frente fecham a 45 graus de quina a quina, em meia-esquadria, como caixa de madeira. A tampa leva TANGRAN (com N, como na caixa original) numa moldura e Daniella em letra cursiva, em relevo.

## Arquivos

| Arquivo | Conteúdo |
|---|---|
| estojo_tangran_v6.scad | Modelo OpenSCAD paramétrico atual (caixa, tampa e montagem) |
| estojo_tangran_v6_caixa.stl | Caixa v6, já na posição de impressão |
| estojo_tangran_v6_tampa.stl | Tampa v6, já na posição de impressão (fundo na mesa) |
| estojo_tangran_v6_caixa_2cores.3mf, estojo_tangran_v6_tampa_2cores.3mf | Caixa e tampa divididas em duas partes, já com filamento 1 e 2 (ACE Pro) |
| duas-cores/ | As mesmas partes em STL, para carregar juntas se o 3MF não abrir |
| estojo_tangran_v5.scad, estojo_tangran_v5_caixa.stl, estojo_tangran_v5_tampa.stl | v5: trava por ímãs, parede da frente de 9 mm |
| estojo_tangran_v4.scad, estojo_tangran_v4_tampa.stl | v4: friso como puxador, frente reta (caixa = estojo_tangran_v3_caixa.stl) |
| estojo_tangran_v3_caixa.stl | Caixa da v3 e da v4 |
| estojo_tangran_v3.scad, estojo_tangran_v3_tampa.stl | v3: igual à v4, com TANGRAM (com M) |
| fontes/ | Limelight e Pacifico (.ttf) com as licenças OFL, usadas pelo .scad |
| vistas/ | Elevação, lateral, planta, vistas 3D, pranchas e arte da tampa |
| estojo_tangran_v2.scad, estojo_tangran_v2_tampa.stl | v2: trava por lingueta, rebaixo para o polegar |
| estojo_tangran.scad, estojo_tangran_caixa.stl, estojo_tangran_tampa.stl | v1: trava por lingueta, furo na tampa |

## Medidas

| Medida | Valor (mm) | Origem |
|---|---|---|
| Espaço das peças pedido | 165 x 165 x 30 | L |
| Folga mínima | 2 | L |
| Espaço útil final | 169 x 169 x 32 | calculado |
| Caixa externa | 177 x 177 x 40,6 | calculado |
| Tampa | 176,2 x 174,5 x 3,2 (6,2 no bloco da frente) | calculado |
| Paredes / fundo | 4,0 / 2,4 | E |
| Calombo da trava (altura x largura x base) | 0,4 x 10 x 2,0 | E |
| Rebaixo e canal embaixo da tampa (fundo) | 0,5 | E |
| Bloco da frente (acima da tampa x profundidade) | 3,0 x 3,7 | calculado |
| Folga no corte a 45 graus | 0,3 | E |
| Relevo das letras | 0,6 | E |
| Canaleta (profundidade) / folga da tampa | 1,8 / 0,3 | E |

L = medida informada. E = valor escolhido no projeto.

## Impressão

| Peça | Orientação | Suporte | Observação |
|---|---|---|---|
| Caixa | Em pé, fundo na mesa | Não precisa | Teto das canaletas a 45 graus |
| Tampa | Fundo na mesa, letras para cima | Não precisa | Canal da trava fecha com ponte de 10,4 mm a 0,5 mm da mesa |

Material PLA. Layer height 0,2 mm. Wall loops 3. Infill 15%. Ative Elephant foot compensation (0,15 mm) na tampa para ela não prender na canaleta.

Borda e letras em outra cor com ACE Pro: abra os arquivos _2cores.3mf. Cada peça vem com a parte de baixo no filamento 1 e a parte de cima no filamento 2. Se o 3MF não abrir, importe juntos os dois STL da pasta duas-cores/ de uma peça e responda Yes quando o fatiador perguntar se carrega como um objeto com várias partes. Depois escolha o filamento de cada parte.

Sem ACE Pro, troque à mão: na tampa, adicione uma troca de filamento na primeira camada acima de 3,2 mm. As letras e o bloco da frente saem na segunda cor. Na caixa, adicione a troca na primeira camada acima de 37,6 mm. Os 3 mm de cima das paredes saem na segunda cor. Com a tampa fechada, essa faixa fica na mesma altura da parte colorida do bloco e forma uma borda contínua em volta da caixa.

## Como ajustar

| Problema | Parâmetro | Ajuste |
|---|---|---|
| Tampa justa na canaleta | folga_tampa | subir de 0,3 para 0,4 |
| Bloco da frente raspa nas paredes | folga_mitra | subir de 0,3 para 0,4 |
| Tampa com folga demais | folga_tampa | descer para 0,2 |
| Clique fraco, tampa abre sozinha | cal_alt | subir de 0,4 para 0,5 |
| Clique duro demais | cal_alt | descer para 0,3 |
| Trocar textos ou tamanhos | tit_texto, nome_texto, tit_larg, nome_larg, tit_y, nome_y | trocar os valores |
| Outro tamanho de peças | lado_util, altura_util, folga | trocar os valores |

Para exportar no OpenSCAD, deixe a pasta fontes/ ao lado do .scad, mude `parte` para `caixa` ou `tampa`, renderize (F6) e exporte o STL.
