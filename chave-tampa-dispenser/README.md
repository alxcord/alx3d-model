# Chave de pega para a tampa do dispenser

Botão serrilhado com pino em X, estilo parafuso "thumb". O pino entra no furo em X da tampa do dispenser de papel higiênico (pasta `dispenser-papel-higienico`) e dá apoio para girar a tampa.

## Arquivos

| Arquivo | Conteúdo |
|---|---|
| chave_tampa.scad | Modelo paramétrico |
| chave_tampa.stl | Peça pronta, botão na mesa e pino para cima |
| vistas/ | Elevação, lateral, planta e vistas 3D |

## Medidas

| Medida | Valor (mm) | Origem |
|---|---|---|
| Altura total | 12,1 | E |
| Botão | Ø44 × 8, 16 ranhuras de raio 3,2 | E |
| Pino | X de 35,4 × 6,4, altura 4,2 | E |
| Folga entre pino e furo | 0,3 por lado | E |
| Furo em X da tampa | 36 × 7, a 45°, chapa de 3 | E |

L = lida, E = estimada ou projetada.

## Impressão

| Item | Valor |
|---|---|
| Orientação | Botão na mesa, pino para cima (como no STL) |
| Suporte | Não precisa |
| Material | PLA ou PETG |
| Camada | 0,2 mm |
| Perímetros | 3 |
| Preenchimento | 25% |

## Como ajustar

Se o pino ficar justo, aumente `folga_pino` para 0,4. Se ficar frouxo, reduza para 0,2. As ranhuras mudam com `ranhuras_n` e `ranhura_raio`. Se alterar o X da tampa, copie `x_comprimento`, `x_largura` e `x_angulo` do `dispenser_v7.scad`.
