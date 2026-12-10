# tools: fábrica de peças 3D

`alx3d.py` transforma o `.scad` de uma peça em um STL validado, pronto para fatiar. Não fatia, não gera G-code e não chama API de IA.

## Instalação

Precisa de Python 3.10+ e do OpenSCAD. Depois: `pip install -r tools/requirements.txt`. Se o `openscad` não estiver no PATH, passe `--openscad <caminho>` ou defina a variável `OPENSCAD`.

## Uso

`python tools/alx3d.py utilidades/dispenser-papel-higienico/spec.yaml`

| Opção | Efeito |
|---|---|
| `--parte NOME` | Processa só uma parte do spec |
| `--sem-render` | Usa o STL que já existe |
| `--forcar` | Renderiza mesmo se o STL for mais novo que o .scad |
| `--sem-vistas` | Não gera as imagens |

O comando renderiza cada parte, grava as vistas em `vistas/<stl>/` (elevação, lateral, planta, três 3D e uma prancha), valida e escreve `relatorio.md` na pasta da peça. Sai com código 0 se tudo passou e 1 se algo reprovou.

## Validações

| Item | Como é checado |
|---|---|
| Malha fechada | Estanque, normais coerentes e volume positivo |
| Mesa | Caixa da peça contra a mesa do perfil, menos a margem |
| Medidas | Cada medida do spec com sua tolerância |
| Paredes finas | Camada a camada, abertura morfológica com a parede mínima |
| Partes soltas | Número de corpos contra `corpos` do spec, e corpos que não tocam a mesa |
| Balanços | Camada a camada, área que não apoia na camada de baixo além do ângulo do perfil |

As checagens de parede e balanço fatiam a peça (camada do perfil) em vez de olhar triângulos, porque roscas e extrusões torcidas geram facetas quase horizontais que dariam alarme falso.

## spec.yaml

Veja `utilidades/dispenser-papel-higienico/spec.yaml`. Campos: `nome`, `descricao`, `scad`, `perfil`, `parede_minima` (opcional) e `partes`. Cada parte tem `nome`, `stl`, `scad` (opcional), `parametros` (passados ao OpenSCAD com `-D`), `corpos` e `medidas`. Tipos de medida: `largura_x`, `largura_y`, `altura_z`, `volume_cm3`, `diametro_externo` e `diametro_interno` (estes dois com `z`, a altura do corte a partir da mesa).

## Perfil da impressora

`perfis/kobra-s1-v2.yaml` guarda a mesa, o bico, a camada, a parede mínima, o limite de balanço e as folgas (justo, deslizante, rosca, articulação print-in-place). Ajuste conforme medir peças impressas.
