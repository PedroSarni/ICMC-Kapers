# 🚨 ICMC-Kapers — Jogo em Assembly

**Disciplina:** Organização e Arquitetura de Computadores  
**Projeto:** Jogo de plataforma desenvolvido em Assembly para o processador ICMC

---

## 📄 Introdução

**ICMC-Kapers** é um jogo de perseguição em que o jogador controla um policial que tenta capturar um ladrão antes que ele escape pelo telhado. O jogo foi desenvolvido em Assembly para o processador ICMC e trabalha conceitos como:

- Controle de fluxo e sub-rotinas
- Manipulação de memória e vetores
- Entrada e saída pelo teclado e pela tela
- Atualização de estados, animações e colisões
- Composição de cenários em um buffer de vídeo

---

## 🎮 Como Jogar

A história apresenta um ladrão que acabou de roubar uma loja em São Carlos. Percorra os andares, use escadas e elevador, desvie dos obstáculos e alcance o ladrão para capturá-lo. Se ele chegar à saída no telhado antes de ser pego, ele escapa.

Na abertura, qualquer tecla avança para a tela de título. Depois de uma partida, pressione **r** para voltar ao título e jogar novamente.

---

## 🕹️ Comandos

| Tecla | Ação |
|---|---|
| **a** | Anda para a esquerda enquanto a tecla estiver pressionada |
| **d** | Anda para a direita enquanto a tecla estiver pressionada |
| **w** | Pula; junto a uma escada, começa a subir; na porta do elevador, entra |
| **s** | Agacha; no topo de uma escada, desce; dentro do elevador, sai |
| **r** | Reinicia a partida após a tela de fim de jogo |

Um pulo iniciado enquanto o policial corre pode manter o movimento ao pousar. Esse movimento automático termina ao pressionar **a** ou **d**, pressionar **s**, alcançar uma escada ou elevador, ou chegar ao limite do mundo.

---

## 🚧 Elementos do Jogo

- **Policial:** personagem controlado pelo jogador.
- **Ladrão:** personagem controlado pelo jogo. Ele procura escadas para subir em direção à saída e tenta evitar o policial quando percebe que está sendo perseguido.
- **Bolas:** rolam pelo chão; pule para passar por elas.
- **Objetos voadores:** atravessam a altura da cabeça; agache para evitá-los.
- **Caixas:** ficam paradas no caminho; pule enquanto corre para ultrapassá-las. Ao bater em uma caixa, o policial é empurrado para trás.
- **Escadas e elevador:** conectam os andares e permitem perseguir o ladrão pelo prédio.
- **Mapa:** mostra a posição do policial (**P**), do ladrão (**L**), do elevador (**E**), das escadas (**H**) e da saída (**S**).

Encostar em uma bola ou em um objeto voador faz o policial cair e ficar atordoado por alguns instantes. Dentro do elevador, ele fica protegido contra esses obstáculos. A captura acontece quando o policial alcança o ladrão no mesmo andar; o ladrão vence ao chegar à saída do telhado.

---

## 🛠️ Funcionamento do Código

O programa é organizado em sub-rotinas chamadas com `call` e encerradas com `rts`. O loop principal atualiza os personagens e as regras do jogo a cada quadro.

### 1. Abertura, título e loop principal

- `telaHistoria` apresenta a introdução animada; qualquer tecla permite avançar.
- `telaTitulo` mostra o nome do jogo e os comandos.
- `loopJogo` processa pulo e entrada, movimento do policial, escadas e elevador, obstáculos, inteligência do ladrão, colisões, animações e renderização.
- `fimDeJogo` apresenta o resultado e aguarda **r** para voltar ao título.

### 2. Movimento e perseguição

- As rotinas de entrada distinguem comandos mantidos, como **a** e **d**, de ações acionadas ao pressionar, como o pulo com **w**.
- O policial pode andar, pular, agachar, subir e descer escadas e usar o elevador.
- `atualizaLadrao` e as rotinas relacionadas controlam o movimento do ladrão. Ele escolhe escadas para avançar pelos andares e muda de direção para fugir quando o policial se aproxima.
- `checaCaptura` e `checaFuga` verificam as condições de vitória e derrota.

### 3. Obstáculos e colisões

- As bolas e os objetos voadores têm posições, direções e temporizadores armazenados em vetores.
- `atualizaObstaculos` movimenta esses objetos e `checaObstaculos` detecta colisões com o policial.
- As caixas são posicionadas no cenário e verificadas separadamente; o impacto empurra o policial para trás.
- Ao ser atingido por uma bola ou objeto voador, o policial fica caído por alguns quadros antes de voltar a se mover.

### 4. Cenário, tela e efeitos

- O jogo usa uma tela de **40 × 30** caracteres. O endereço de cada posição segue `linha × 40 + coluna`.
- `montaCenario` prepara um buffer de 1.200 posições com plataformas, escadas, caixas e mapa; `renderCenario` o apresenta na tela.
- Os personagens são desenhados como sprites de caracteres, e as cores são aplicadas por valores somados aos códigos dos caracteres.
- Como o processador não oferece áudio para o jogo, balões com **“AI!”** e **“!”** indicam eventos. No fim, a borda pisca em amarelo quando o ladrão é capturado ou em vermelho quando ele escapa.

---

## 📺 Vídeo Demonstrativo

[Assista ao vídeo demonstrativo](https://youtu.be/FWGVkxwDpqQ)

---

## 📁 Arquivos do Projeto

- [`keystone12.asm`](keystone12.asm): código-fonte do jogo.
- [`charmap_keystone.mif`](charmap_keystone.mif): definição do mapa de caracteres usado pelos gráficos.

---

## 👨‍💻 Autores

- Pedro Sarni
- Gabriel Maia
- Petrus Oliveira

---
