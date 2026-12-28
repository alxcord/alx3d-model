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

Veja `utilidades/dispenser-papel-higienico/spec.yaml`. Campos: `nome`, `descricao`, `scad`, `perfil`, `parede_minima` (opcional) e `partes`. Cada parte tem `nome`, `stl`, `scad` (opcional), `parametros` (passados ao OpenSCAD com `-D`), `corpos`, `medidas` e, opcionais, `balanco_area_max_mm2` e `parede_ignorar_mm2` (trocam o tolerado do perfil só nessa parte, com o motivo comentado no spec). Tipos de medida: `largura_x`, `largura_y`, `altura_z`, `volume_cm3`, `diametro_externo` e `diametro_interno` (estes dois com `z`, a altura do corte a partir da mesa).

## Perfil da impressora

`perfis/kobra-s1-v2.yaml` guarda a mesa, o bico, a camada, a parede mínima, o limite de balanço e as folgas (justo, deslizante, rosca, articulação print-in-place). Ajuste conforme medir peças impressas.

## luminaria.py: luminária que projeta uma imagem

`python tools/luminaria.py imagem.png --nome fenix --largura 400`

Recebe uma imagem (figura escura em fundo claro ou transparente) e cria a pasta `decoracao/luminaria-<nome>/` com o `.scad`, o `spec.yaml`, o README, os STLs validados pelo `alx3d.py` e `vistas/simulacao_parede.png`. A peça é uma caixa afastada da parede com um LED pontual dentro; o estêncil de trás projeta a imagem ampliada na parede. O Python só converte a imagem em contornos e calcula as medidas; a modelagem é o `tools/luminaria/modelo.scad`, preenchido pelo script.

| Opção | Efeito |
|---|---|
| `--largura` | Largura do desenho na parede, mm (padrão 400) |
| `--inverter` | A luz passa pelo claro em vez do escuro |
| `--limiar` | Limite claro/escuro, 0 a 1 (padrão 0,5) |
| `--centro-da-tela` | LED no centro da imagem, não no centro da figura |
| `--d-led` | Ponta do LED até o estêncil, mm (padrão 30; maior = mais nítido e caixa maior) |
| `--angulo-led` | Abertura do LED, graus (padrão 120); o afastamento é calculado por ela |
| `--afastamento` | Força o afastamento da parede, mm |
| `--led-fonte` | Tamanho da fonte de luz, mm, para estimar o borrão (padrão 1,5) |
| `--ponte`, `--furo-min` | Largura das pontes e menor recorte no estêncil, mm (1,2 e 0,8) |
| `--versao` | Sufixo dos arquivos (padrão v1; nova versão = arquivo novo) |
| `--sem-render` | Só escreve `.scad`, spec e README |

O script cria pontes radiais nas ilhas (miolos que cairiam do estêncil), aumenta a caixa até as torres de fixação não taparem o desenho, avisa quando o desenho pede mais abertura que o LED, quando muito dele fica escondido atrás da caixa e quando a borda fica borrada. A simulação segue o raio de cada ponto da parede até o LED pelo STL real. Exemplos em `tools/luminaria/exemplos/`.

## luminaria_figura.py: figura que projeta um desenho em volta

`python tools/luminaria_figura.py --figura anjo.png --desenho asas.png --nome anjo --largura-figura 100 --largura 400`

Segundo modo, no estilo das luminárias de anjo e coruja: a peça é a própria figura, presa à parede, com um LED de 5 mm dentro virado para a parede. A luz só sai pelas fendas da lateral (a saia) e projeta o desenho em volta da figura; os furos claros dentro da silhueta viram vazados na frente, que brilham. O `tools/luminaria/modelo_figura.scad` corta a saia com o cone que vai do desenho na parede até o LED, o que dá a projeção exata para qualquer silhueta e qualquer desenho. O script escolhe onde pôr os 2 postes com buraco de fechadura (nas direções com menos desenho), alarga as faixas escuras para sobrar material entre fendas, tira as direções em que o raio passaria rente à saia e simula a luz pelo STL. Opções principais: `--led-x`/`--led-y` (posição do LED na figura), `--desenho-x`/`--desenho-y`, `--centro-da-tela`, `--prof` (45 mm) e `--h-led` (28 mm). Exemplo em `decoracao/luminaria-guardia/`.
