# Suporte de notebook articulado (print-in-place, 2 cores)

Suporte de 200 x 200 x 10 mm que sai da impressora montado e fechado. São três peças que giram entre si:

| Peça | Função |
|---|---|
| Quadro | Moldura externa em U invertido, onde o notebook apoia. Gira na frente (dobradiça A). |
| Base | Placa central com a grelha em seta, faixa da frente com a elevação de apoio do notebook. Fica na mesa. |
| Escora | U interno, pendurado no quadro pelo eixo B. A travessa tem duas linguetas que entram nos rasgos da grelha. |

A trava usa os rasgos da grelha. Nas sete fileiras de trava, a parede da frente do rasgo é uma rampa no ângulo em que a escora chega. A parede de trás é vertical e serve de batente. A ponta da lingueta é cortada para ficar vertical quando apoia. A barra do meio da grelha é a guia central: a escora tem um recorte entre as duas linguetas e não tem folga lateral.

Versão atual: v10 (7 degraus, encaixes para pés de borracha e borda da frente curvada por cima e por baixo).

## Arquivos

| Arquivo | Conteúdo |
|---|---|
| suporte_notebook_v10.scad | Modelo paramétrico (OpenSCAD) |

Para gerar os STLs das duas cores, abra o .scad com `pose = 0` e exporte com `export_mode = "cor1"` (camada de baixo, de 0 a 1,6 mm, com os encaixes dos pés) e depois com `export_mode = "cor2"` (de 1,6 mm até o topo). Para ver o suporte aberto, use `export_mode = "preview"` e `pose` de 1 a 7.

## Medidas

L = pedida, E = estimada pelas fotos de referência.

| Item | Valor | Origem |
|---|---|---|
| Base | 200 x 200 mm | L |
| Espessura | 10 mm (14 mm na elevação da frente) | L |
| Elevação da frente | sobe 4 mm numa curva côncava de raio 8, topo de 1,1 mm na borda | E |
| Fundo da borda da frente | mesma curva de cima, 10 mm abaixo, seguindo até ficar vertical na face da frente | L |
| Moldura do quadro | 24 mm | E |
| Escora (largura externa) | 152 mm | E |
| Rasgos | 4 mm, pontas retas | L |
| Lingueta | 44,7 mm cada, 3 mm de espessura | calculada |
| Recorte da guia central | 5,2 mm | calculada |
| Pinos A e B | Ø5, a 5 mm da ponta, furo Ø5,8 | L |
| Folga entre peças | 0,4 mm | E |
| Troca de cor | 1,6 mm de altura | L |
| Encaixes dos pés | 4 x Ø10,4 mm, 1 mm de fundo, na base | L |

## Degraus

Valores da simulação da trava. Com o peso do notebook, a lingueta escorrega pela rampa até a parede de trás, e o ângulo final fica um pouco abaixo.

| Degrau | Quadro | Altura da borda de trás | Lingueta entra |
|---|---|---|---|
| 1 | 30° | 93 mm | 4,4 mm |
| 2 | 36° | 110 mm | 4,4 mm |
| 3 | 42° | 125 mm | 3,9 mm |
| 4 | 48° | 137 mm | 3,6 mm |
| 5 | 52° | 146 mm | 3,3 mm |
| 6 | 57° | 155 mm | 2,9 mm |
| 7 | 62° | 162 mm | 2,5 mm |

## Impressão (Kobra S1 V2)

| Item | Valor |
|---|---|
| Orientação | plana, como está no arquivo |
| Suporte | desligado |
| Material | PLA |
| Altura de camada | 0,2 mm |
| Perímetros | 3 |
| Preenchimento | 20% |
| Compensação de pé de elefante | 0,2 mm |
| Cores | carregar os 2 STLs juntos como um objeto, cor 1 no de baixo e cor 2 no de cima |

Só há uma troca de filamento, na camada de 1,6 mm. Com extrusora única, use a pausa na altura (M600 ou pausa do fatiador) nessa camada.

## Pés de borracha

Quatro encaixes redondos embaixo da base: dois na faixa da frente e dois entre as fileiras de trás da grelha. Atrás, sobram 0,6 mm de material entre o encaixe e o fundo dos rasgos. Use pés adesivos de 10 mm.

## Uso

1. Levante o quadro pela parte de trás.
2. Deixe a escora cair e encaixe a lingueta no rasgo da altura desejada.
3. Para fechar, levante o quadro, deite a escora e baixe o quadro.

## Ajustes

| Problema | Parâmetro |
|---|---|
| Peças presas depois da impressão | aumente c de 0,4 para 0,5 |
| Pino fraco | aumente H para 12 (o pino passa a 6 mm da ponta) |
| Trava rasa | aumente RAMPA (profundidade da rampa) |
| Ver o suporte aberto | pose = 1 a 7 |
| Pés de outro tamanho | PE_D e PE_P |
