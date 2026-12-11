; ============================================================
; ICMC KAPERS - prototipo v0.13
; Processador ICMC | tela 40x30 | endereco de video = linha*40 + coluna
;
; CONTROLES
;   a / d : anda esquerda/direita enquanto segurados
;   w     : pula (so no pressionar). No pe de uma escada, sobe.
;           Na porta do elevador, entra.
;           Pulo com corrida -> ao pousar continua andando (auto-andar)
;   s     : sai do elevador; no topo de uma escada, desce; senao agacha
;   Auto-andar para ao: apertar a/d, apertar s, escada, elevador, borda do mundo
;   m     : liga/desliga a musica
;
; SOM: o jogo roda no ritmo do som (cada quadro toca 50 ms). Musica 8 bits
;   no titulo e no jogo, bipes no pulo, queda, escada, elevador e alerta.
; DESENHO: sprites desenhados antes de apagar a posicao antiga (nao piscam).
;
; ABERTURA: historia animada (qualquer tecla pula) -> tela de titulo.
;   Depois do fim de jogo, R volta pra tela de titulo.
; EFEITOS VISUAIS: "AI!" quando o policial cai, "!" quando
;   o ladrao ve o policial, borda piscando no fim de jogo.
;
; OBSTACULOS (encostar deixa o policial caido por um tempo):
;   bola    - rola no chao: pule
;   voador  - passa na altura da cabeca: agache (s)
;   caixa   - parada no chao: pule correndo; bater empurra pra tras
; LADRAO: vai pra escada que sobe mais perto. Se o policial chega perto,
;   evita a escada que tem o policial no caminho e pode ate descer.
; ============================================================

jmp main

; ---------- VARIAVEIS ----------
polX       : var #1
polBase    : var #1
tela       : var #1
andar      : var #1
escPassos  : var #1
emElev     : var #1
polDir     : var #1
polAnim    : var #1
polIdle    : var #1
polAlt     : var #1
polPulo    : var #1
puloAvanca : var #1
polAgacha  : var #1
teclaAnt   : var #1   ; tecla do quadro anterior (borda do w)
wNovo      : var #1   ; 1 = w acabou de ser pressionado
heldDir    : var #1   ; 0=segurando d, 1=segurando a, 2=nada
autoAnda   : var #1   ; 1 = continuar andando apos pulo com corrida

elevBase   : var #1
elevAndar  : var #1
elevDir    : var #1
elevEstado : var #1
elevTimer  : var #1
elevPasso  : var #1

ladX       : var #1
ladBase    : var #1   ; inicio da linha dos pes (como polBase)
ladTela    : var #1
ladAndar   : var #1
ladDir     : var #1   ; 0=direita, 1=esquerda
ladAnim    : var #1   ; 0 parado, 1/2 passos
ladEscPassos : var #1 ; degraus faltando (como escPassos)
ladTimer   : var #1   ; anda quando zera (nunca comecar em 0)
ladEstado  : var #1   ; 0=fugindo, 1=preso, 2=escapou

mapaPol    : var #1   ; onde o P foi desenhado no mapinha (pra apagar)
mapaLad    : var #1
mapaElev   : var #1
ladFoge    : var #1   ; 1 = viu o policial no caminho e esta voltando

ladAlvo    : var #1   ; escada escolhida (0..5), 6 = saida, 255 = nenhum
ladUltEsc  : var #1   ; ultima escada usada (pra nao voltar por ela)
ladEscDir  : var #1   ; 0 = subindo, 1 = descendo
escDir     : var #1   ; policial: 0 = subindo, 1 = descendo

obsX       : var #8   ; 8 obstaculos que andam: 4 bolas e 4 voadores
obsTela    : var #8
obsDir     : var #8   ; 0=direita, 1=esquerda
obsAndar   : var #8
obsTipo    : var #8   ; 0 = bola (pular), 1 = voador (agachar)
obsTimer   : var #1   ; todos andam quando zera
polTonto   : var #1   ; quadros que o policial fica caido depois de bater

balPos     : var #2   ; baloes de texto: [0] = policial, [1] = ladrao
balTela    : var #2
balTimer   : var #2   ; quadros que ainda fica na tela (0 = sem balao)
balTxt     : var #2   ; endereco do texto
txtAi      : string "AI!"

polDesTL   : var #1   ; onde o policial foi desenhado no ultimo quadro
polDesTopo : var #1   ; 1 = aquele desenho tinha a linha de cima
polDesOk   : var #1   ; 1 = tem desenho antigo na tela
ladDesTL   : var #1
ladDesOk   : var #1
carDesBase : var #1
carDesOk   : var #1
obsDesPos  : var #8
obsDesOk   : var #8

musPtr     : var #1   ; proxima nota da musica (0 = sem musica)
musInicio  : var #1   ; comeco da musica, pra repetir
musLigada  : var #1   ; 1 = musica ligada (tecla m)
sfxPtr     : var #1   ; proxima nota do efeito (0 = sem efeito)
sfxOnda    : var #1

; musica e efeitos: uma letra por quadro (50 ms), '.' = silencio
musJogo     : string "aa.CC.EE.CC.aa.CC.EE.CC.gg.bb.DD.bb.gg.bb.DD.bb.ff.aa.CC.aa.ff.aa.CC.aa.ee.ss.bb.EE.DD.CC.bb.ss.aa.aa.EE.EE.DD.CC.bb.aa.gg.gg.DD.DD.CC.bb.aa.gg.ff.ff.CC.CC.bb.aa.ss.ee.aa....aa....aaaaa."
musTitulo   : string "CCC.EEE.GGG.EEE.AAA.GGG.EEE.....FFF.AAA.CCC.AAA.GGGGGGG.EEE.GGG.CCC.GGG.AAA.GGG.EEE.CCC.DDD.EEE.FFF.DDD.CCCCCCC."
sfxPulo     : string "CG"
sfxQueda    : string "Gdzyx"
sfxAlerta   : string "A.A"
sfxElev     : string "CE"
sfxEscada   : string "eg"
sfxTecla    : string "3"
sfxComeca   : string "CEG1"
sfxPegou    : string "CCEEGG111111..GG111111111"
sfxFugiu    : string "GGFFEEddcc..xxxxxxxx"
txtAlerta  : string "!"

msgPreso    : string "PEGOU O LADRAO!"
msgEscapou  : string "O LADRAO ESCAPOU!"
msgReinicia : string "APERTE R PARA JOGAR DE NOVO"

; ---------- TEXTOS DA HISTORIA E DO TITULO ----------
hist1       : string "SAO CARLOS - 23H58."
hist2       : string "A LOJA DE DEPARTAMENTOS FECHOU..."
hist3       : string "MAS NAO ESTA VAZIA."
hist4       : string "UM LADRAO LIMPOU O COFRE"
hist5       : string "E VAI FUGIR PELO TELHADO!"
hist6       : string "SO UM POLICIAL ESTA DE PLANTAO..."
hist7       : string "VOCE."
hist8       : string "PEGUE ELE ANTES DA SAIDA NO TELHADO!"

; letras grandes: cada X vira um bloco (char 31). 5 linhas cada.
banIcmc     : string "XXX XXX X   X XXX"
banIcmc1    : string " X  X   XX XX X  "
banIcmc2    : string " X  X   X X X X  "
banIcmc3    : string " X  X   X   X X  "
banIcmc4    : string "XXX XXX X   X XXX"
banKapers   : string "X X XXX XXX XXX XXX XXX"
banKapers1  : string "X X X X X X X   X X X  "
banKapers2  : string "XX  XXX XXX XX  XX  XXX"
banKapers3  : string "X X X X X   X   X X   X"
banKapers4  : string "X X X X X   XXX X X XXX"

txtSub      : string "UM JOGO PARA O PROCESSADOR ICMC"
txtCtrl1    : string "A D  ANDA          M    MUSICA"
txtCtrl2    : string "W    PULA - SOBE - ENTRA NO ELEVADOR"
txtCtrl3    : string "S    AGACHA - DESCE - SAI DO ELEVADOR"
txtAperte   : string "APERTE QUALQUER TECLA PARA COMECAR"
txtBranco   : string "                                  "

cenario    : var #1200

; ============================================================
main:
    call iniciaSom
    call telaHistoria         ; abertura animada (so quando liga)
inicioJogo:
    call telaTitulo
    call iniciaJogo

loopJogo:
    call atualizaPulo
    call entrada
    call movimentoHorizontal
    call atualizaEscalada
    call atualizaElevador
    call atualizaObstaculos
    call atualizaLadrao
    call checaCaptura
    call checaFuga
    call checaObstaculos
    call atualizaAnimacao
    call atualizaTonto
    call atualizaBaloes
    call renderQuadro
    call delay

    load r0, ladEstado        ; preso ou escapou? acaba o jogo
    loadn r1, #0
    cmp r0, r1
    jne fimDeJogo
    jmp loopJogo

; ============================================================
iniciaJogo:
    push r0

    loadn r0, #0
    store andar, r0
    store escPassos, r0
    store escDir, r0
    store emElev, r0
    store elevAndar, r0
    store elevEstado, r0
    store elevPasso, r0
    store polDir, r0
    store polAnim, r0
    store polIdle, r0
    store polAlt, r0
    store polPulo, r0
    store puloAvanca, r0
    store polAgacha, r0
    store wNovo, r0
    store autoAnda, r0

    loadn r0, #2
    store heldDir, r0
    loadn r0, #255
    store teclaAnt, r0

    loadn r0, #1
    store elevDir, r0

    loadn r0, #3
    store tela, r0
    loadn r0, #20
    store polX, r0

    loadn r0, #960
    store polBase, r0         ; linha 24: o mundo subiu 4 linhas pro mapinha
    store elevBase, r0

    loadn r0, #1041           ; qualquer ponto do mapinha serve no comeco
    store mapaPol, r0
    store mapaLad, r0
    store mapaElev, r0

    loadn r0, #40
    store elevTimer, r0

    loadn r0, #musJogo
    call tocaMusica
    call iniciaLadrao
    call iniciaObstaculos
    call iniciaBaloes
    call trocaTela
    pop r0
    rts

; ============================================================
; ENTRADA
; ============================================================
entrada:
    push r0
    push r1
    push r2

    inchar r0
    loadn r1, #109            ; 'm': liga/desliga a musica
    cmp r0, r1
    jne entNaoM
    load r1, musLigada
    loadn r2, #1
    sub r1, r2, r1
    store musLigada, r1
entNaoM:
    load r1, teclaAnt
    cmp r0, r1
    jeq entNaoNovo
    loadn r1, #1
    store wNovo, r1
    jmp entGuarda
entNaoNovo:
    loadn r1, #0
    store wNovo, r1
entGuarda:
    store teclaAnt, r0

    ; --- estado "segurando" a/d ---
    loadn r1, #97             ; 'a'
    cmp r0, r1
    jeq entHeldEsq
    loadn r1, #100            ; 'd'
    cmp r0, r1
    jeq entHeldDir
    loadn r1, #255
    cmp r0, r1
    jne entHeldFim            ; outra tecla: mantem
    load r1, polPulo
    loadn r2, #0
    cmp r1, r2
    jne entHeldFim            ; no ar: ignora soltou
    loadn r1, #2
    store heldDir, r1         ; no chao sem tecla: para o manual
    jmp entHeldFim
entHeldEsq:
    loadn r1, #1
    store heldDir, r1
    loadn r1, #0
    store autoAnda, r1        ; comando manual cancela auto-andar
    jmp entHeldFim
entHeldDir:
    loadn r1, #0
    store heldDir, r1
    store autoAnda, r1
entHeldFim:

    loadn r1, #255
    cmp r0, r1
    jeq entradaFim
    load r2, polTonto
    loadn r1, #0
    cmp r2, r1
    jne entradaFim            ; tonto: nao pula, nao agacha, nao entra no elevador
    load r2, escPassos
    loadn r1, #0
    cmp r2, r1
    jne entradaFim
    load r2, polPulo
    loadn r1, #0
    cmp r2, r1
    jne entradaFim

    loadn r1, #119            ; 'w'
    cmp r0, r1
    jeq entradaW
    loadn r1, #115            ; 's'
    cmp r0, r1
    jeq entradaBaixo
    jmp entradaFim

entradaW:
    load r1, wNovo
    loadn r2, #0
    cmp r1, r2
    jeq entradaFim            ; segurado: nao repete
    call tentaSubirEscada
    load r0, escPassos
    loadn r1, #0
    cmp r0, r1
    jne entradaFim            ; comecou a subir
    call tentaEntrarElevador
    load r0, emElev
    loadn r1, #0
    cmp r0, r1
    jne entradaFim
    call tentaPular
    jmp entradaFim

entradaBaixo:
    load r2, emElev
    loadn r1, #0
    cmp r2, r1
    jeq entradaDesce
    call tentaSairElevador
    jmp entradaFim

entradaDesce:
    call tentaDescerEscada
    load r2, escPassos
    cmp r2, r1
    jne entradaFim            ; comecou a descer

entradaAgacha:
    loadn r1, #2
    store heldDir, r1
    loadn r1, #0
    store autoAnda, r1        ; agachar cancela auto-andar
    call agacha

entradaFim:
    pop r2
    pop r1
    pop r0
    rts

; ============================================================
; MOVIMENTO HORIZONTAL (manual tem prioridade; senao auto-andar)
; ============================================================
movimentoHorizontal:
    push r0
    push r1

    load r0, polPulo
    loadn r1, #0
    cmp r0, r1
    jne mhFim                 ; no ar: avancaNoAr cuida
    load r0, escPassos
    cmp r0, r1
    jne mhFim
    load r0, emElev
    cmp r0, r1
    jne mhFim
    load r0, polTonto
    cmp r0, r1
    jne mhFim                 ; tonto: nao anda

    load r0, heldDir
    loadn r1, #2
    cmp r0, r1
    jeq mhAuto                ; nada segurado -> tenta auto
    loadn r1, #0
    cmp r0, r1
    jne mhEsq
    call moveDireita
    jmp mhFim
mhEsq:
    call moveEsquerda
    jmp mhFim

mhAuto:
    load r0, autoAnda
    loadn r1, #0
    cmp r0, r1
    jeq mhFim
    ; para nas bordas do mundo
    load r0, polDir
    loadn r1, #0
    cmp r0, r1
    jne mhAutoEsq
    load r0, polX
    loadn r1, #38
    cmp r0, r1
    jne mhAutoMove
    load r0, tela
    loadn r1, #6
    cmp r0, r1
    jne mhAutoMove
    jmp mhAutoClear
mhAutoEsq:
    load r0, polX
    loadn r1, #0
    cmp r0, r1
    jne mhAutoMove
    load r0, tela
    loadn r1, #0
    cmp r0, r1
    jne mhAutoMove
    jmp mhAutoClear
mhAutoMove:
    load r0, polDir
    loadn r1, #0
    cmp r0, r1
    jne mhAutoEsqMove
    call moveDireita
    jmp mhFim
mhAutoEsqMove:
    call moveEsquerda
    jmp mhFim
mhAutoClear:
    loadn r0, #0
    store autoAnda, r0
mhFim:
    pop r1
    pop r0
    rts

; ============================================================
; MOVIMENTO
; ============================================================
moveDireita:
    push r0
    push r1

    loadn r0, #0
    store polDir, r0
    call levanta

    load r0, polX
    loadn r1, #38
    cmp r0, r1
    jne mdAnda

    load r0, tela
    loadn r1, #6
    cmp r0, r1
    jeq mdFim

    inc r0
    store tela, r0
    loadn r1, #0
    store polX, r1
    call animaPasso
    call trocaTela
    jmp mdFim

mdAnda:
    inc r0
    store polX, r0
    call animaPasso

mdFim:
    pop r1
    pop r0
    rts

moveEsquerda:
    push r0
    push r1

    loadn r0, #1
    store polDir, r0
    call levanta

    load r0, polX
    loadn r1, #0
    cmp r0, r1
    jne meAnda

    load r0, tela
    loadn r1, #0
    cmp r0, r1
    jeq meFim

    dec r0
    store tela, r0
    loadn r1, #38
    store polX, r1
    call animaPasso
    call trocaTela
    jmp meFim

meAnda:
    dec r0
    store polX, r0
    call animaPasso

meFim:
    pop r1
    pop r0
    rts

; ============================================================
; ESCADAS
;   6 escadas, 2 entre cada par de andares. A escada k liga o
;   "andar de baixo" ao andar de cima, reta, na mesma tela e coluna.
;   Policial: w no pe da escada sobe, s no topo desce.
; ============================================================

; dadosEscada: r0 = k (0..5) -> r1 = tela, r2 = coluna, r3 = andar de baixo
dadosEscada:
    push r4
    loadn r4, #0
    cmp r0, r4
    jne de1
    loadn r1, #0          ; escada 0: andar 0 <-> 1, tela 0, coluna 5
    loadn r2, #5
    loadn r3, #0
    jmp deFim
de1:
    loadn r4, #1
    cmp r0, r4
    jne de2
    loadn r1, #6          ; escada 1: andar 0 <-> 1, tela 6, coluna 30
    loadn r2, #30
    loadn r3, #0
    jmp deFim
de2:
    loadn r4, #2
    cmp r0, r4
    jne de3
    loadn r1, #2          ; escada 2: andar 1 <-> 2, tela 2, coluna 5
    loadn r2, #5
    loadn r3, #1
    jmp deFim
de3:
    loadn r4, #3
    cmp r0, r4
    jne de4
    loadn r1, #4          ; escada 3: andar 1 <-> 2, tela 4, coluna 30
    loadn r2, #30
    loadn r3, #1
    jmp deFim
de4:
    loadn r4, #4
    cmp r0, r4
    jne de5
    loadn r1, #0          ; escada 4: andar 2 <-> 3, tela 0, coluna 10
    loadn r2, #10
    loadn r3, #2
    jmp deFim
de5:
    loadn r1, #1          ; escada 5: andar 2 <-> 3, tela 1, coluna 25
    loadn r2, #25
    loadn r3, #2
deFim:
    pop r4
    rts

; ------------------------------------------------------------
; achaEscadaPolicial: r1 = "andar de baixo" procurado -> r0 = k da
; escada na frente do policial (coluna da escada -1 ate +1, mesma tela)
; ou 255 se nao tem nenhuma
; ------------------------------------------------------------
achaEscadaPolicial:
    push r1
    push r2
    push r3
    push r4
    push r5

    mov r5, r1
    loadn r0, #0
aepLoop:
    call dadosEscada          ; r1 = tela, r2 = coluna, r3 = andar de baixo
    cmp r3, r5
    jne aepProx
    load r4, tela
    cmp r1, r4
    jne aepProx
    load r4, polX
    inc r4
    cmp r4, r2
    jle aepProx               ; polX + 1 < coluna: longe pela esquerda
    dec r4
    dec r4
    cmp r4, r2
    jgr aepProx               ; polX - 1 > coluna: longe pela direita
    jmp aepFim                ; achou: r0 = k
aepProx:
    inc r0
    loadn r4, #6
    cmp r0, r4
    jne aepLoop
    loadn r0, #255
aepFim:
    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    rts

; tentaSubirEscada: w no pe de uma escada que sobe do andar atual
tentaSubirEscada:
    push r0
    push r1
    push r2
    push r3

    load r0, emElev
    loadn r1, #0
    cmp r0, r1
    jne tseFim
    load r1, andar
    call achaEscadaPolicial
    loadn r1, #255
    cmp r0, r1
    jeq tseFim

    call dadosEscada          ; r2 = coluna da escada
    call levanta
    store polX, r2            ; encaixa o policial na escada
    loadn r1, #0
    store escDir, r1          ; 0 = sobe
    store autoAnda, r1
    loadn r1, #7
    store escPassos, r1
    loadn r0, #sfxEscada
    loadn r1, #2
    call tocaEfeito
tseFim:
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; tentaDescerEscada: s no topo de uma escada que desce do andar atual
tentaDescerEscada:
    push r0
    push r1
    push r2
    push r3

    load r1, andar
    dec r1                    ; escada que desce tem "andar de baixo" = andar - 1
    call achaEscadaPolicial
    loadn r1, #255
    cmp r0, r1
    jeq tdeFim

    call dadosEscada
    call levanta
    store polX, r2
    loadn r1, #1
    store escDir, r1          ; 1 = desce
    loadn r1, #0
    store autoAnda, r1
    loadn r1, #7
    store escPassos, r1
    loadn r0, #sfxEscada
    loadn r1, #2
    call tocaEfeito
tdeFim:
    pop r3
    pop r2
    pop r1
    pop r0
    rts

atualizaEscalada:
    push r0
    push r1
    push r2

    load r0, escPassos
    loadn r1, #0
    cmp r0, r1
    jeq aescFim

    call animaPasso
    load r0, escDir
    loadn r2, #0
    cmp r0, r2
    jne aescDesce
    load r1, polBase
    loadn r2, #40
    sub r1, r1, r2            ; sobe uma linha
    jmp aescGrava
aescDesce:
    load r1, polBase
    loadn r2, #40
    add r1, r1, r2            ; desce uma linha
aescGrava:
    store polBase, r1

    load r0, escPassos
    dec r0
    store escPassos, r0
    loadn r1, #0
    cmp r0, r1
    jne aescFim

    load r0, andar            ; chegou: muda de andar
    load r1, escDir
    loadn r2, #0
    cmp r1, r2
    jne aescMenos
    inc r0
    jmp aescAndar
aescMenos:
    dec r0
aescAndar:
    store andar, r0

aescFim:
    pop r2
    pop r1
    pop r0
    rts

; ============================================================
; ELEVADOR - interacao
; ============================================================
tentaEntrarElevador:
    push r0
    push r1
    push r2

    load r0, tela
    loadn r1, #2
    cmp r0, r1
    jne teFim
    load r0, emElev
    loadn r1, #0
    cmp r0, r1
    jne teFim
    load r0, elevEstado
    cmp r0, r1
    jne teFim
    load r0, elevAndar
    load r2, andar
    cmp r0, r2
    jne teFim
    load r0, polX
    loadn r1, #18
    cmp r0, r1
    jeq teEntra
    loadn r1, #19
    cmp r0, r1
    jeq teEntra
    loadn r1, #20
    cmp r0, r1
    jne teFim

teEntra:
    loadn r0, #19
    store polX, r0
    loadn r0, #1
    store emElev, r0
    loadn r0, #0
    store autoAnda, r0        ; elevador cancela auto-andar

    loadn r0, #sfxElev        ; entrou no elevador
    loadn r1, #1
    call tocaEfeito
teFim:
    pop r2
    pop r1
    pop r0
    rts

tentaSairElevador:
    push r0
    push r1
    load r0, emElev
    loadn r1, #0
    cmp r0, r1
    jeq tsFim
    load r0, elevEstado
    cmp r0, r1
    jne tsFim
    store emElev, r1
    load r0, elevAndar
    store andar, r0
tsFim:
    pop r1
    pop r0
    rts

; ============================================================
; ELEVADOR - maquina de estados
; ============================================================
atualizaElevador:
    push r0
    push r1
    push r2

    load r0, elevTimer
    dec r0
    jnz aeGuarda
    load r1, elevEstado
    loadn r2, #0
    cmp r1, r2
    jeq aeParte
    call moveElevador
    jmp aeFim
aeParte:
    loadn r1, #1
    store elevEstado, r1
    loadn r1, #0
    store elevPasso, r1
    loadn r1, #3
    store elevTimer, r1
    jmp aeFim
aeGuarda:
    store elevTimer, r0
aeFim:
    pop r2
    pop r1
    pop r0
    rts

moveElevador:
    push r0
    push r1
    push r2
    push r3

    loadn r3, #0

    load r0, elevBase
    loadn r1, #40
    load r2, elevDir
    cmp r2, r3
    jeq mvDesce
    sub r0, r0, r1
    jmp mvGrava
mvDesce:
    add r0, r0, r1
mvGrava:
    store elevBase, r0

    load r2, emElev
    cmp r2, r3
    jeq mvConta
    store polBase, r0

mvConta:
    load r0, elevPasso
    inc r0
    loadn r1, #7
    cmp r0, r1
    jeq mvChegou
    store elevPasso, r0
    loadn r1, #3
    store elevTimer, r1
    jmp mvFim

mvChegou:
    load r0, elevAndar
    load r2, elevDir
    cmp r2, r3
    jeq mvChDesce
    inc r0
    jmp mvChGrava
mvChDesce:
    dec r0
mvChGrava:
    store elevAndar, r0

    loadn r1, #2
    cmp r0, r1
    jne mvTestaBaixo
    store elevDir, r3
    jmp mvParado
mvTestaBaixo:
    cmp r0, r3
    jne mvParado
    loadn r1, #1
    store elevDir, r1
mvParado:
    store elevEstado, r3
    loadn r1, #40
    store elevTimer, r1
mvFim:
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; ============================================================
; DESENHO DO ELEVADOR
; ============================================================
apagaCarroSeVisivel:
    push r0
    push r1
    load r0, tela
    loadn r1, #2
    cmp r0, r1
    jne acsvFim
    call apagaCarro
acsvFim:
    pop r1
    pop r0
    rts

desenhaCarro:
    push r0
    push r1
    push r2
    push r3
    push r4

    load r0, elevBase
    loadn r1, #103
    sub r0, r0, r1
    loadn r4, #40

    loadn r1, #24
    loadn r2, #24
    loadn r3, #24
    call linhaCarro
    add r0, r0, r4

    load r2, elevEstado
    loadn r1, #0
    cmp r2, r1
    jeq dcAberta
    loadn r2, #27
    jmp dcMiolo
dcAberta:
    loadn r2, #32
dcMiolo:
    loadn r1, #25
    loadn r3, #26
    call linhaCarro
    add r0, r0, r4
    call linhaCarro
    add r0, r0, r4
    call linhaCarro
    add r0, r0, r4

    loadn r1, #21
    loadn r2, #21
    loadn r3, #21
    call linhaCarro

    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

linhaCarro:
    push r0
    push r4
    outchar r1, r0
    inc r0
    loadn r4, #4
lcLoop:
    outchar r2, r0
    inc r0
    dec r4
    jnz lcLoop
    outchar r3, r0
    pop r4
    pop r0
    rts

apagaCarro:
    push r0
    push r1
    push r2
    load r0, elevBase
    loadn r1, #103
    sub r0, r0, r1
    loadn r1, #40
    loadn r2, #5
acLoop:
    call restauraLinha6
    add r0, r0, r1
    dec r2
    jnz acLoop
    pop r2
    pop r1
    pop r0
    rts

restauraLinha6:
    push r0
    push r1
    push r2
    push r3
    loadn r1, #cenario
    add r1, r1, r0
    loadn r2, #6
rl6Loop:
    loadi r3, r1
    outchar r3, r0
    inc r0
    inc r1
    dec r2
    jnz rl6Loop
    pop r3
    pop r2
    pop r1
    pop r0
    rts

restauraLinha2:
    push r0
    push r1
    push r2
    push r3
    loadn r1, #cenario
    add r1, r1, r0
    loadn r2, #2
rl2Loop:
    loadi r3, r1
    outchar r3, r0
    inc r0
    inc r1
    dec r2
    jnz rl2Loop
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; ============================================================
; RENDER
; ============================================================
renderQuadro:
    push r0
    push r1
    load r0, tela
    loadn r1, #2
    cmp r0, r1
    jne rqPolicial
    call desenhaCarroSemPisca
rqPolicial:
    call desenhaObstaculos
    call desenhaLadrao        ; ladrao antes: o policial fica por cima
    call desenhaPolicial
    call desenhaBaloes        ; texto por cima de tudo
    call desenhaMapa
    pop r1
    pop r0
    rts


apagaPolicial:
    push r0
    push r1
    call calculaTL
    loadn r1, #40
    call restauraLinha2
    add r0, r0, r1
    call restauraLinha2
    pop r1
    pop r0
    rts

calculaTL:
    push r1
    push r2
    push r3
    load r0, polBase
    load r1, polX
    add r0, r0, r1
    loadn r1, #40
    sub r0, r0, r1
    load r2, polAlt
    loadn r3, #0
ctLoop:
    cmp r2, r3
    jeq ctFim
    sub r0, r0, r1
    dec r2
    jmp ctLoop
ctFim:
    pop r3
    pop r2
    pop r1
    rts

animaPasso:
    push r0
    push r1
    load r0, polPulo
    loadn r1, #0
    cmp r0, r1
    jne apIdle
    load r0, polAnim
    loadn r1, #1
    cmp r0, r1
    jeq apDois
    store polAnim, r1
    jmp apIdle
apDois:
    loadn r1, #2
    store polAnim, r1
apIdle:
    loadn r0, #4
    store polIdle, r0
    pop r1
    pop r0
    rts

atualizaAnimacao:
    push r0
    push r1
    loadn r1, #0
    load r0, polPulo
    cmp r0, r1
    jeq aanSolo
    loadn r0, #3
    store polAnim, r0
    jmp aanFim
aanSolo:
    load r0, polAgacha
    cmp r0, r1
    jeq aanAndar
    dec r0
    store polAgacha, r0
    cmp r0, r1
    jne aanAgachado
    store polAnim, r1
    jmp aanFim
aanAgachado:
    loadn r0, #4
    store polAnim, r0
    jmp aanFim
aanAndar:
    load r0, polIdle
    cmp r0, r1
    jeq aanFim
    dec r0
    store polIdle, r0
    cmp r0, r1
    jne aanFim
    store polAnim, r1
aanFim:
    pop r1
    pop r0
    rts

levanta:
    push r0
    push r1
    load r0, polAgacha
    loadn r1, #0
    cmp r0, r1
    jeq lvFim
    store polAgacha, r1
    store polAnim, r1
lvFim:
    pop r1
    pop r0
    rts

agacha:
    push r0
    push r1
    load r0, polPulo
    loadn r1, #0
    cmp r0, r1
    jne agFim
    load r0, polAgacha
    cmp r0, r1
    jne agRearma
agRearma:
    loadn r0, #4
    store polAgacha, r0
    store polAnim, r0
agFim:
    pop r1
    pop r0
    rts

tentaPular:
    push r0
    push r1
    load r0, polPulo
    loadn r1, #0
    cmp r0, r1
    jne tpFim
    load r0, emElev
    cmp r0, r1
    jne tpFim

    call levanta

    load r0, polIdle
    cmp r0, r1
    jeq tpParado
    loadn r0, #1
    jmp tpGrava
tpParado:
    loadn r0, #0
tpGrava:
    store puloAvanca, r0
    loadn r0, #1
    store polPulo, r0
    store polAlt, r0
    loadn r0, #3
    store polAnim, r0
    loadn r0, #sfxPulo        ; som do pulo
    loadn r1, #1
    call tocaEfeito
tpFim:
    pop r1
    pop r0
    rts

atualizaPulo:
    push r0
    push r1
    push r2
    load r0, polPulo
    loadn r1, #0
    cmp r0, r1
    jeq apuFim

    inc r0
    loadn r1, #6
    cmp r0, r1
    jeq apuPousa

    store polPulo, r0
    loadn r1, #5
    cmp r0, r1
    jeq apuDesce
    loadn r2, #2
    jmp apuAltura
apuDesce:
    loadn r2, #1
apuAltura:
    store polAlt, r2

    load r0, puloAvanca
    loadn r1, #0
    cmp r0, r1
    jeq apuFim
    call avancaNoAr
    jmp apuFim

apuPousa:
    load r0, puloAvanca
    store autoAnda, r0        ; pulo com corrida -> auto-andar ao pousar
    loadn r1, #0
    store polPulo, r1
    store polAlt, r1
    store polAnim, r1
    store puloAvanca, r1
apuFim:
    pop r2
    pop r1
    pop r0
    rts

avancaNoAr:
    push r0
    push r1
    load r0, polDir
    loadn r1, #0
    cmp r0, r1
    jne anEsq
    call moveDireita
    jmp anFim
anEsq:
    call moveEsquerda
anFim:
    pop r1
    pop r0
    rts

; ============================================================
; CENARIO FIXO
; ============================================================
trocaTela:
    call montaCenario
    call renderCenario
    call zeraDesenhos         ; tela nova: nada antigo pra apagar
    rts

montaCenario:
    push r0
    push r1
    push r2
    push r3

    loadn r0, #cenario
    loadn r1, #1200
    loadn r2, #32
mcLimpa:
    storei r0, r2
    inc r0
    dec r1
    jnz mcLimpa

    loadn r0, #cenario
    loadn r1, #1000           ; plataforma do terreo na linha 25
    add r0, r0, r1
    loadn r1, #21
    loadn r2, #4
    loadn r3, #280
mcPlat:
    call linha40
    sub r0, r0, r3
    dec r2
    jnz mcPlat

    call montaEscadas
    call montaCaixas
    call montaMapa
    pop r3
    pop r2
    pop r1
    pop r0
    rts

montaEscadas:
    push r0
    push r1
    push r2
    push r3
    push r4
    push r5

    loadn r0, #0              ; r0 = k (escada)
mesLoop:
    call dadosEscada          ; r1 = tela, r2 = coluna, r3 = andar de baixo
    load r4, tela
    cmp r1, r4
    jne mesProx

    loadn r4, #280
    mul r3, r3, r4
    loadn r4, #960
    sub r4, r4, r3            ; linha dos pes do andar de baixo
    add r4, r4, r2
    loadn r5, #cenario
    add r4, r4, r5
    push r0
    mov r0, r4
    loadn r1, #22
    call escada
    inc r0
    loadn r1, #23
    call escada
    pop r0

mesProx:
    inc r0
    loadn r4, #6
    cmp r0, r4
    jne mesLoop

    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

renderCenario:
    push r0
    push r1
    push r2
    push r3
    loadn r0, #cenario
    loadn r1, #0
    loadn r2, #1200
rcLoop:
    loadi r3, r0
    outchar r3, r1
    inc r0
    inc r1
    cmp r1, r2
    jne rcLoop
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; ============================================================
; PRIMITIVAS
; ============================================================
linha40:
    push r0
    push r2
    loadn r2, #40
l40Loop:
    storei r0, r1
    inc r0
    dec r2
    jnz l40Loop
    pop r2
    pop r0
    rts

escada:
    push r0
    push r2
    push r3
    loadn r2, #7
    loadn r3, #40
escLoop:
    storei r0, r1
    sub r0, r0, r3
    dec r2
    jnz escLoop
    pop r3
    pop r2
    pop r0
    rts

; ============================================================
; DELAY
; ============================================================

; ============================================================
; LADRAO
; Foge pelas escadas: andar 0 -> tela 0, andar 1 -> tela 6,
; andar 2 -> tela 0, andar 3 -> sai pela ponta direita da tela 6.
; Usa os mesmos tiles do policial, pintados de vermelho.
; ============================================================
iniciaLadrao:
    push r0

    loadn r0, #0
    store ladEstado, r0
    store ladEscPassos, r0
    store ladAnim, r0
    store ladDir, r0          ; escada do andar 1 fica na tela 6: corre pra direita
    store ladFoge, r0
    store ladEscDir, r0
    loadn r0, #255
    store ladAlvo, r0         ; ainda nao escolheu
    store ladUltEsc, r0
    loadn r0, #0

    loadn r0, #1
    store ladAndar, r0        ; comeca um andar acima do policial
    store ladTimer, r0        ; nunca comecar em 0 (dec daria a volta)

    loadn r0, #3
    store ladTela, r0         ; mesma tela do policial: da pra ver ele la em cima
    loadn r0, #20
    store ladX, r0            ; bem em cima do policial

    loadn r0, #680
    store ladBase, r0         ; linha dos pes do andar 1 (960 - 280)

    pop r0
    rts

; ------------------------------------------------------------
; atualizaLadrao: anda um passo (ou um degrau) quando o timer zera
; ------------------------------------------------------------
atualizaLadrao:
    push r0
    push r1

    load r0, ladEstado
    loadn r1, #0
    cmp r0, r1
    jne alFim                 ; preso ou escapou: nao se mexe

    load r0, ladTimer
    dec r0
    jnz alGuarda
    loadn r0, #2              ; VELOCIDADE: 1 = igual ao policial, 2 = metade
    store ladTimer, r0

    load r0, ladEscPassos
    cmp r0, r1
    jeq alAnda
    call andaEscadaLadrao
    jmp alFim
alAnda:
    call decideLadrao
    call checaEscadaLadrao    ; ja esta em cima da escada escolhida?
    load r0, ladEscPassos
    cmp r0, r1
    jne alFim
    call moveLadrao
    jmp alFim
alGuarda:
    store ladTimer, r0
alFim:
    pop r1
    pop r0
    rts

; ------------------------------------------------------------
; decideLadrao: escolhe pra onde ir.
;   Alvos possiveis (k): escadas 0..5 e a saida (k = 6).
;   - Sempre serve: escada que SOBE do andar dele, e a saida no andar 3.
;   - Se o policial esta perto (fugindo): escada que DESCE tambem serve,
;     e qualquer alvo com o policial no caminho deixa de servir.
;   - A escada que ele acabou de usar so serve se estiver fugindo
;     (senao ficava sobe-desce na mesma escada).
;   Pega o alvo que serve mais perto. Se nenhum serve e ele esta
;   fugindo, corre pro lado contrario do policial.
; ------------------------------------------------------------
decideLadrao:
    push r0
    push r1
    push r2
    push r4
    push r5
    push r6
    push r7

    loadn r5, #39
    load r4, ladTela
    mul r4, r4, r5
    load r6, ladX
    add r4, r4, r6            ; r4 = ladrao no mundo
    call fugaLadrao           ; liga/desliga ladFoge; r7 = policial no mundo

    loadn r6, #65535          ; r6 = menor distancia ate agora
    loadn r5, #255            ; r5 = melhor alvo ate agora (255 = nenhum)
    loadn r0, #0
dlLoop:
    call avaliaAlvo           ; r1 = distancia ate o alvo k (65535 = nao serve)
    cmp r1, r6
    jle dlPega
    jmp dlProx
dlPega:
    mov r6, r1
    mov r5, r0
dlProx:
    inc r0
    loadn r1, #7
    cmp r0, r1
    jne dlLoop

    store ladAlvo, r5
    loadn r1, #255
    cmp r5, r1
    jeq dlSemAlvo

    mov r0, r5
    call alvoNoMundo          ; r1 = alvo no mundo
    cmp r4, r1
    jle dlDireita             ; alvo a direita
    jgr dlEsquerda            ; alvo a esquerda
    jmp dlFim                 ; ja esta em cima do alvo
dlSemAlvo:
    load r1, ladFoge
    loadn r2, #0
    cmp r1, r2
    jeq dlFim
    cmp r7, r4
    jgr dlEsquerda            ; policial a direita: corre pra esquerda
    jmp dlDireita
dlDireita:
    loadn r0, #0
    store ladDir, r0
    jmp dlFim
dlEsquerda:
    loadn r0, #1
    store ladDir, r0
dlFim:
    pop r7
    pop r6
    pop r5
    pop r4
    pop r2
    pop r1
    pop r0
    rts

; ------------------------------------------------------------
; fugaLadrao: r4 = ladrao no mundo -> r7 = policial no mundo.
; Liga ladFoge quando o policial chega a 12 colunas no mesmo andar.
; Depois de ligado, so desliga quando um dos dois sai do andar
; (senao ele ficava indo e voltando, indeciso).
; ------------------------------------------------------------
fugaLadrao:
    push r1
    push r2
    push r5

    loadn r5, #39
    load r1, tela
    mul r1, r1, r5
    load r2, polX
    add r7, r1, r2            ; r7 = policial no mundo

    load r1, polBase
    load r2, ladBase
    cmp r1, r2
    jne flNao                 ; outro andar (ou na escada)

    load r5, ladFoge
    loadn r2, #0
    cmp r5, r2
    jne flFim                 ; ja fugindo: continua

    cmp r7, r4
    jle flEsq
    sub r1, r7, r4            ; r1 = distancia entre os dois
    jmp flTesta
flEsq:
    sub r1, r4, r7
flTesta:
    loadn r2, #12             ; DISTANCIA em que ele ve o policial
    cmp r1, r2
    jgr flNao
    loadn r1, #1
    store ladFoge, r1
    call balaoLadrao          ; "!" em cima dele: viu o policial
    push r0
    loadn r0, #sfxAlerta
    loadn r1, #2
    call tocaEfeito
    pop r0
    jmp flFim
flNao:
    loadn r1, #0
    store ladFoge, r1
flFim:
    pop r5
    pop r2
    pop r1
    rts

; alvoNoMundo: r0 = k (0..5 escada, 6 saida) -> r1 = posicao no mundo
alvoNoMundo:
    push r2
    push r3
    loadn r1, #6
    cmp r0, r1
    jne anmEscada
    loadn r1, #272            ; saida: tela 6 * 39 + coluna 38
    jmp anmFim
anmEscada:
    call dadosEscada          ; r1 = tela, r2 = coluna
    loadn r3, #39
    mul r1, r1, r3
    add r1, r1, r2
anmFim:
    pop r3
    pop r2
    rts

; ------------------------------------------------------------
; avaliaAlvo: r0 = k, r4 = ladrao no mundo, r7 = policial no mundo
;   -> r1 = distancia ate o alvo, ou 65535 se o alvo nao serve
; ------------------------------------------------------------
avaliaAlvo:
    push r2
    push r3
    push r5

    loadn r5, #6
    cmp r0, r5
    jne aaEscada
    load r2, ladAndar         ; saida: so serve no andar 3
    loadn r3, #3
    cmp r2, r3
    jne aaNao
    jmp aaPosicao
aaEscada:
    load r2, ladUltEsc
    cmp r0, r2
    jne aaDados
    load r5, ladFoge          ; acabou de usar essa: so volta por ela fugindo
    loadn r3, #0
    cmp r5, r3
    jeq aaNao
aaDados:
    call dadosEscada          ; r3 = andar de baixo da escada
    load r5, ladAndar
    cmp r3, r5
    jeq aaPosicao             ; escada que sobe daqui: serve
    inc r3
    cmp r3, r5
    jne aaNao                 ; escada de outro andar
    load r5, ladFoge          ; escada que desce: so fugindo
    loadn r3, #0
    cmp r5, r3
    jeq aaNao
aaPosicao:
    call alvoNoMundo          ; r1 = alvo no mundo
    mov r2, r1
    cmp r2, r4
    jle aaEsquerda

    sub r1, r2, r4            ; alvo a direita (ou em cima): distancia
    load r5, ladFoge
    loadn r3, #0
    cmp r5, r3
    jeq aaFim                 ; sem fugir, o policial nao importa
    cmp r7, r4
    jel aaFim                 ; policial nao esta a direita
    inc r2
    cmp r7, r2
    jgr aaFim                 ; policial depois do alvo
    jmp aaNao                 ; policial no caminho
aaEsquerda:
    sub r1, r4, r2            ; alvo a esquerda: distancia
    load r5, ladFoge
    loadn r3, #0
    cmp r5, r3
    jeq aaFim
    cmp r7, r4
    jeg aaFim                 ; policial nao esta a esquerda
    mov r3, r7
    inc r3
    cmp r3, r2
    jle aaFim                 ; policial depois do alvo
aaNao:
    loadn r1, #65535
aaFim:
    pop r5
    pop r3
    pop r2
    rts

; ------------------------------------------------------------
; checaEscadaLadrao: chegou na escada que escolheu? Sobe se ela
; sai do andar dele, desce se ele esta no topo dela.
; ------------------------------------------------------------
checaEscadaLadrao:
    push r0
    push r1
    push r2
    push r3
    push r4

    load r0, ladAlvo
    loadn r1, #6
    cmp r0, r1
    jeg celFim                ; alvo e a saida (6) ou nenhum (255)

    call dadosEscada          ; r1 = tela, r2 = coluna, r3 = andar de baixo
    load r4, ladTela
    cmp r4, r1
    jne celFim
    load r4, ladX
    cmp r4, r2
    jne celFim

    load r4, ladAndar
    loadn r1, #0              ; 0 = sobe
    cmp r3, r4
    jeq celVai
    loadn r1, #1              ; 1 = desce (ele esta no topo)
celVai:
    store ladEscDir, r1
    loadn r1, #7
    store ladEscPassos, r1
    store ladUltEsc, r0
celFim:
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; ------------------------------------------------------------
; andaEscadaLadrao: um degrau pra cima ou pra baixo
; ------------------------------------------------------------
andaEscadaLadrao:
    push r0
    push r1
    push r2

    call animaLadrao
    load r0, ladEscDir
    loadn r2, #0
    cmp r0, r2
    jne aelDesce
    load r1, ladBase
    loadn r2, #40
    sub r1, r1, r2
    jmp aelGrava
aelDesce:
    load r1, ladBase
    loadn r2, #40
    add r1, r1, r2
aelGrava:
    store ladBase, r1

    load r0, ladEscPassos
    dec r0
    store ladEscPassos, r0
    loadn r1, #0
    cmp r0, r1
    jne aelFim

    load r0, ladAndar         ; chegou: muda de andar
    load r1, ladEscDir
    loadn r2, #0
    cmp r1, r2
    jne aelMenos
    inc r0
    jmp aelAndar
aelMenos:
    dec r0
aelAndar:
    store ladAndar, r0
aelFim:
    pop r2
    pop r1
    pop r0
    rts

; ------------------------------------------------------------
; moveLadrao: um passo na direcao ladDir. Troca de tela sozinho,
; sem trocaTela (a tela desenhada e sempre a do policial)
; ------------------------------------------------------------
moveLadrao:
    push r0
    push r1


    load r0, ladDir
    loadn r1, #0
    cmp r0, r1
    jne mlEsq

    load r0, ladX
    loadn r1, #38
    cmp r0, r1
    jne mlDirAnda
    load r0, ladTela
    loadn r1, #6
    cmp r0, r1
    jeq mlFim                 ; fim do mundo
    inc r0
    store ladTela, r0
    loadn r0, #0
    store ladX, r0
    jmp mlPasso
mlDirAnda:
    inc r0
    store ladX, r0
    jmp mlPasso

mlEsq:
    load r0, ladX
    loadn r1, #0
    cmp r0, r1
    jne mlEsqAnda
    load r0, ladTela
    cmp r0, r1
    jeq mlFim                 ; fim do mundo
    dec r0
    store ladTela, r0
    loadn r0, #38
    store ladX, r0
    jmp mlPasso
mlEsqAnda:
    dec r0
    store ladX, r0

mlPasso:
    call animaLadrao
    call checaEscadaLadrao
mlFim:
    pop r1
    pop r0
    rts

; ------------------------------------------------------------
; animaLadrao: alterna as poses de passo 1 e 2
; ------------------------------------------------------------
animaLadrao:
    push r0
    push r1
    load r0, ladAnim
    loadn r1, #1
    cmp r0, r1
    jeq anlDois
    store ladAnim, r1
    jmp anlFim
anlDois:
    loadn r1, #2
    store ladAnim, r1
anlFim:
    pop r1
    pop r0
    rts

; ------------------------------------------------------------
; checaCaptura: mesma linha dos pes e no maximo 1 coluna de distancia.
; Usa a posicao no mundo (tela*39 + x) pra pegar tambem na borda
; entre duas telas.
; ------------------------------------------------------------
checaCaptura:
    push r0
    push r1
    push r2

    load r0, ladEstado
    loadn r1, #0
    cmp r0, r1
    jne ccFim

    load r0, ladBase
    load r1, polBase
    cmp r0, r1
    jne ccFim                 ; linhas diferentes (outro andar ou na escada)

    loadn r2, #39
    load r0, ladTela
    mul r0, r0, r2
    load r1, ladX
    add r0, r0, r1            ; r0 = x do ladrao no mundo
    load r1, tela
    mul r1, r1, r2
    load r2, polX
    add r1, r1, r2            ; r1 = x do policial no mundo

    cmp r0, r1
    jeq ccPegou
    inc r0                    ; ladrao 1 coluna a esquerda?
    cmp r0, r1
    jeq ccPegou
    dec r0
    dec r0                    ; ladrao 1 coluna a direita?
    cmp r0, r1
    jne ccFim
ccPegou:
    loadn r0, #1
    store ladEstado, r0
ccFim:
    pop r2
    pop r1
    pop r0
    rts

; ------------------------------------------------------------
; checaFuga: andar 3, tela 6, coluna 38 -> escapou
; ------------------------------------------------------------
checaFuga:
    push r0
    push r1

    load r0, ladEstado
    loadn r1, #0
    cmp r0, r1
    jne cfFim
    load r0, ladAndar
    loadn r1, #3
    cmp r0, r1
    jne cfFim
    load r0, ladTela
    loadn r1, #6
    cmp r0, r1
    jne cfFim
    load r0, ladX
    loadn r1, #38
    cmp r0, r1
    jne cfFim

    loadn r0, #2
    store ladEstado, r0
cfFim:
    pop r1
    pop r0
    rts

; ------------------------------------------------------------
; Desenho do ladrao (so quando esta na tela do policial)
; ------------------------------------------------------------
calculaTLLadrao:
    push r1
    load r0, ladBase
    load r1, ladX
    add r0, r0, r1
    loadn r1, #40
    sub r0, r0, r1
    pop r1
    rts

apagaLadrao:
    push r0
    push r1
    load r0, ladTela
    load r1, tela
    cmp r0, r1
    jne aldFim
    call calculaTLLadrao
    loadn r1, #40
    call restauraLinha2
    add r0, r0, r1
    call restauraLinha2
aldFim:
    pop r1
    pop r0
    rts


; ============================================================
; FIM DE JOGO (pulado direto do loopJogo, nao e call)
; ============================================================
fimDeJogo:
    call paraMusica
    load r0, ladEstado
    loadn r1, #1
    cmp r0, r1
    jne fjEscapou
    loadn r0, #sfxPegou       ; musiquinha de vitoria (toca durante a borda)
    loadn r1, #1
    call tocaEfeito
    loadn r2, #2816           ; pegou: borda amarela piscando
    loadn r3, #6
    call piscaBorda
    loadn r0, #52             ; linha 1, coluna 12
    loadn r1, #msgPreso
    call imprimeTexto
    jmp fjReinicia
fjEscapou:
    loadn r0, #sfxFugiu       ; musiquinha triste
    loadn r1, #3
    call tocaEfeito
    loadn r2, #2304           ; fugiu: borda vermelha piscando
    loadn r3, #6
    call piscaBorda
    loadn r0, #51             ; linha 1, coluna 11
    loadn r1, #msgEscapou
    call imprimeTexto
fjReinicia:
    loadn r0, #86             ; linha 2, coluna 6
    loadn r1, #msgReinicia
    call imprimeTexto

    loadn r1, #114            ; 'r'
fjEspera:
    inchar r0
    cmp r0, r1
    jne fjEspera
    jmp inicioJogo            ; volta pra tela de titulo

; imprimeTexto: r0 = posicao na tela, r1 = endereco da string (termina em 0)
imprimeTexto:
    push r0
    push r1
    push r2
    push r3
    loadn r3, #0
itLoop:
    loadi r2, r1
    cmp r2, r3
    jeq itFim
    outchar r2, r0
    inc r0
    inc r1
    jmp itLoop
itFim:
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; ============================================================
; MAPINHA (linhas 26 a 29)
;   uma linha por andar (andar 3 em cima), 5 colunas por tela
;   P = policial, L = ladrao, E = elevador, H = escada, S = saida
; ============================================================

; montaMapa: grava o fundo do mapa no cenario (chamada pelo montaCenario)
montaMapa:
    push r0
    push r1
    push r2
    push r3
    push r4
    push r5

    loadn r0, #cenario
    loadn r1, #1042           ; linha 26, coluna 2
    add r0, r0, r1
    loadn r5, #4              ; 4 linhas: andar 3, 2, 1, 0
mmLinha:
    loadn r3, #47
    add r3, r3, r5            ; '0' + andar (r5 vai de 4 a 1)
    loadn r1, #2
    sub r1, r0, r1            ; coluna 0 da linha
    storei r1, r3

    loadn r4, #7              ; 7 telas
    loadn r1, #45             ; '-' branco
    loadn r2, #2093           ; '-' cinza (45 + 2048)
mmTela:
    loadn r3, #5
mmCel:
    storei r0, r1
    inc r0
    dec r3
    jnz mmCel
    mov r3, r1                ; troca a cor pra proxima tela
    mov r1, r2
    mov r2, r3
    dec r4
    jnz mmTela

    loadn r3, #5              ; 40 - 35: vai pro comeco da proxima linha
    add r0, r0, r3
    dec r5
    jnz mmLinha

    ; as 6 escadas, marcadas no andar de baixo delas
    loadn r5, #0
mmEscada:
    mov r0, r5
    call dadosEscada          ; r1 = tela, r2 = coluna, r3 = andar de baixo
    call posMapa              ; r0 = posicao no mapa
    loadn r4, #cenario
    add r0, r0, r4
    loadn r4, #328            ; 'H' marrom (72 + 256)
    storei r0, r4
    inc r5
    loadn r4, #6
    cmp r5, r4
    jne mmEscada

    ; saida do ladrao: andar 3, tela 6, coluna 38
    loadn r1, #6
    loadn r2, #38
    loadn r3, #3
    call posMapa
    loadn r4, #cenario
    add r0, r0, r4
    loadn r4, #595            ; 'S' verde (83 + 512)
    storei r0, r4

    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; posMapa: r1 = tela, r2 = coluna (0..38), r3 = andar -> r0 = posicao na tela
posMapa:
    push r1
    push r2
    push r3
    push r4
    loadn r0, #1162           ; linha 29 (andar 0), coluna 2
    loadn r4, #40
    mul r3, r3, r4
    sub r0, r0, r3            ; sobe uma linha por andar
    loadn r4, #5
    mul r1, r1, r4
    add r0, r0, r1            ; 5 colunas por tela
    loadn r4, #8
    div r2, r2, r4            ; coluna 0..38 vira 0..4
    add r0, r0, r2
    pop r4
    pop r3
    pop r2
    pop r1
    rts

; andarDaBase: r1 = base (polBase, ladBase ou elevBase) -> r0 = andar
; no meio da escada ou do elevador arredonda pra baixo
andarDaBase:
    push r2
    loadn r0, #960
    sub r0, r0, r1
    loadn r2, #280
    div r0, r0, r2
    pop r2
    rts

; restauraChar: copia 1 caractere do cenario pra tela na posicao r0
restauraChar:
    push r1
    push r2
    loadn r1, #cenario
    add r1, r1, r0
    loadi r2, r1
    outchar r2, r0
    pop r2
    pop r1
    rts

; desenhaMapa: apaga as marcas do quadro anterior e desenha as novas
desenhaMapa:
    push r0
    push r1
    push r2
    push r3
    push r4

    load r0, mapaElev
    call restauraChar
    load r0, mapaLad
    call restauraChar
    load r0, mapaPol
    call restauraChar

    load r1, elevBase         ; elevador: sempre tela 2, coluna 19
    call andarDaBase
    mov r3, r0
    loadn r1, #2
    loadn r2, #19
    call posMapa
    store mapaElev, r0
    loadn r4, #2885           ; 'E' amarelo (69 + 2816)
    outchar r4, r0

    load r1, ladBase          ; ladrao
    call andarDaBase
    mov r3, r0
    load r1, ladTela
    load r2, ladX
    call posMapa
    store mapaLad, r0
    loadn r4, #2380           ; 'L' vermelho (76 + 2304)
    outchar r4, r0

    load r1, polBase          ; policial por ultimo: fica por cima
    call andarDaBase
    mov r3, r0
    load r1, tela
    load r2, polX
    call posMapa
    store mapaPol, r0
    loadn r4, #3664           ; 'P' azul-claro (80 + 3584)
    outchar r4, r0

    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts


; ============================================================
; OBSTACULOS QUE ANDAM
;   8 obstaculos: 4 bolas (no chao, tem que pular) e 4 voadores
;   (na altura da cabeca, tem que agachar). Cada um anda num andar,
;   vai ate a ponta do mundo e volta.
;   Vetores de 8 posicoes: obsX, obsTela, obsDir, obsAndar, obsTipo.
; ============================================================

; guardaObs: r0 = i, r1 = andar, r2 = tipo, r3 = tela, r4 = coluna, r5 = direcao
guardaObs:
    push r6
    loadn r6, #obsAndar
    add r6, r6, r0
    storei r6, r1
    loadn r6, #obsTipo
    add r6, r6, r0
    storei r6, r2
    loadn r6, #obsTela
    add r6, r6, r0
    storei r6, r3
    loadn r6, #obsX
    add r6, r6, r0
    storei r6, r4
    loadn r6, #obsDir
    add r6, r6, r0
    storei r6, r5
    pop r6
    rts

iniciaObstaculos:
    push r0
    push r1
    push r2
    push r3
    push r4
    push r5

    ;              i        andar    tipo     tela     coluna    direcao
    loadn r0, #0
    loadn r1, #0
    loadn r2, #0
    loadn r3, #1
    loadn r4, #10
    loadn r5, #0
    call guardaObs            ; bola, andar 0

    loadn r0, #1
    loadn r1, #1
    loadn r2, #0
    loadn r3, #4
    loadn r4, #20
    loadn r5, #1
    call guardaObs            ; bola, andar 1

    loadn r0, #2
    loadn r1, #2
    loadn r2, #0
    loadn r3, #1
    loadn r4, #30
    loadn r5, #0
    call guardaObs            ; bola, andar 2

    loadn r0, #3
    loadn r1, #3
    loadn r2, #0
    loadn r3, #4
    loadn r4, #5
    loadn r5, #1
    call guardaObs            ; bola, andar 3

    loadn r0, #4
    loadn r1, #0
    loadn r2, #1
    loadn r3, #6
    loadn r4, #10
    loadn r5, #1
    call guardaObs            ; voador, andar 0

    loadn r0, #5
    loadn r1, #1
    loadn r2, #1
    loadn r3, #0
    loadn r4, #30
    loadn r5, #0
    call guardaObs            ; voador, andar 1

    loadn r0, #6
    loadn r1, #2
    loadn r2, #1
    loadn r3, #5
    loadn r4, #15
    loadn r5, #1
    call guardaObs            ; voador, andar 2

    loadn r0, #7
    loadn r1, #3
    loadn r2, #1
    loadn r3, #2
    loadn r4, #20
    loadn r5, #0
    call guardaObs            ; voador, andar 3

    loadn r0, #1
    store obsTimer, r0
    loadn r0, #0
    store polTonto, r0

    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; ------------------------------------------------------------
; atualizaObstaculos: quando o timer zera, move os 8
; ------------------------------------------------------------
atualizaObstaculos:
    push r0
    push r1

    load r0, obsTimer
    dec r0
    jnz aobGuarda
    loadn r0, #1              ; VELOCIDADE DOS OBSTACULOS: 1 = igual ao policial
    store obsTimer, r0

    loadn r0, #0              ; r0 = i
aobLoop:
    call moveObstaculo
    inc r0
    loadn r1, #8
    cmp r0, r1
    jne aobLoop
    jmp aobFim
aobGuarda:
    store obsTimer, r0
aobFim:
    pop r1
    pop r0
    rts

; ------------------------------------------------------------
; moveObstaculo: r0 = i. Anda 1 coluna; na ponta do mundo, vira.
; r1, r2, r3 apontam pra obsX[i], obsTela[i], obsDir[i]
; ------------------------------------------------------------
moveObstaculo:
    push r1
    push r2
    push r3
    push r4
    push r5


    loadn r1, #obsX
    add r1, r1, r0
    loadn r2, #obsTela
    add r2, r2, r0
    loadn r3, #obsDir
    add r3, r3, r0

    loadi r4, r3
    loadn r5, #0
    cmp r4, r5
    jne moEsq

    loadi r4, r1              ; indo pra direita
    loadn r5, #38
    cmp r4, r5
    jne moDirAnda
    loadi r4, r2
    loadn r5, #6
    cmp r4, r5
    jne moDirTela
    loadn r5, #1              ; ponta direita do mundo: vira
    storei r3, r5
    jmp moFim
moDirTela:
    inc r4                    ; proxima tela, coluna 0
    storei r2, r4
    loadn r4, #0
    storei r1, r4
    jmp moFim
moDirAnda:
    inc r4
    storei r1, r4
    jmp moFim

moEsq:
    loadi r4, r1              ; indo pra esquerda
    loadn r5, #0
    cmp r4, r5
    jne moEsqAnda
    loadi r4, r2
    cmp r4, r5
    jne moEsqTela
    storei r3, r5             ; ponta esquerda do mundo: vira (r5 = 0)
    jmp moFim
moEsqTela:
    dec r4                    ; tela anterior, coluna 38
    storei r2, r4
    loadn r4, #38
    storei r1, r4
    jmp moFim
moEsqAnda:
    dec r4
    storei r1, r4

moFim:
    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    rts

; ------------------------------------------------------------
; posObstaculo: r0 = i -> r1 = posicao na tela, r2 = tela dele.
; Bola: linha dos pes do andar. Voador: uma linha acima (cabeca).
;   posicao = 960 - 280*andar - 40*tipo + coluna
; ------------------------------------------------------------
posObstaculo:
    push r3
    push r4
    loadn r3, #obsAndar
    add r3, r3, r0
    loadi r3, r3
    loadn r4, #280
    mul r3, r3, r4
    loadn r1, #960
    sub r1, r1, r3            ; linha dos pes do andar
    loadn r3, #obsTipo
    add r3, r3, r0
    loadi r3, r3
    loadn r4, #40
    mul r3, r3, r4
    sub r1, r1, r3            ; voador: sobe uma linha
    loadn r3, #obsX
    add r3, r3, r0
    loadi r4, r3
    add r1, r1, r4            ; + coluna
    loadn r3, #obsTela
    add r3, r3, r0
    loadi r2, r3
    pop r4
    pop r3
    rts

; apagaObstaculo: r0 = i. So apaga se esta na tela do policial
apagaObstaculo:
    push r0
    push r1
    push r2
    call posObstaculo
    load r0, tela
    cmp r2, r0
    jne apoFim
    mov r0, r1
    call restauraChar
apoFim:
    pop r2
    pop r1
    pop r0
    rts

; desenhaObstaculos: desenha os que estao na tela do policial

; ============================================================
; CAIXAS PARADAS
;   Ficam gravadas no cenario (char 29 marrom). So se passa pulando
;   com corrida. Bater empurra o policial 3 colunas pra tras.
; ============================================================

; dadosCaixa: r0 = k (0..9) -> r1 = tela, r2 = coluna, r3 = andar
dadosCaixa:
    push r4
    loadn r4, #0
    cmp r0, r4
    jne dc1
    loadn r1, #2
    loadn r2, #30
    loadn r3, #0
    jmp dcxFim
dc1:
    loadn r4, #1
    cmp r0, r4
    jne dc2
    loadn r1, #4
    loadn r2, #15
    loadn r3, #0
    jmp dcxFim
dc2:
    loadn r4, #2
    cmp r0, r4
    jne dc3
    loadn r1, #5
    loadn r2, #20
    loadn r3, #0
    jmp dcxFim
dc3:
    loadn r4, #3
    cmp r0, r4
    jne dc4
    loadn r1, #1
    loadn r2, #20
    loadn r3, #1
    jmp dcxFim
dc4:
    loadn r4, #4
    cmp r0, r4
    jne dc5
    loadn r1, #5
    loadn r2, #12
    loadn r3, #1
    jmp dcxFim
dc5:
    loadn r4, #5
    cmp r0, r4
    jne dc6
    loadn r1, #3
    loadn r2, #20
    loadn r3, #2
    jmp dcxFim
dc6:
    loadn r4, #6
    cmp r0, r4
    jne dc7
    loadn r1, #5
    loadn r2, #30
    loadn r3, #2
    jmp dcxFim
dc7:
    loadn r4, #7
    cmp r0, r4
    jne dc8
    loadn r1, #1
    loadn r2, #30
    loadn r3, #3
    jmp dcxFim
dc8:
    loadn r4, #8
    cmp r0, r4
    jne dc9
    loadn r1, #4
    loadn r2, #10
    loadn r3, #3
    jmp dcxFim
dc9:
    loadn r1, #5
    loadn r2, #25
    loadn r3, #3
dcxFim:
    pop r4
    rts

; montaCaixas: grava no cenario as caixas da tela atual
montaCaixas:
    push r0
    push r1
    push r2
    push r3
    push r4

    loadn r0, #0
mcxLoop:
    call dadosCaixa
    load r4, tela
    cmp r1, r4
    jne mcxProx
    loadn r4, #280
    mul r3, r3, r4
    loadn r4, #960
    sub r4, r4, r3            ; linha dos pes do andar
    add r4, r4, r2
    loadn r1, #cenario
    add r4, r4, r1
    loadn r1, #285            ; caixa: char 29 marrom (29 + 256)
    storei r4, r1
mcxProx:
    inc r0
    loadn r4, #10
    cmp r0, r4
    jne mcxLoop

    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; ============================================================
; BATIDAS
; ============================================================
; checaObstaculos: o policial esta parado num andar (fora do elevador
; e da escada)? Entao confere os 8 que andam e as 10 caixas.
;   bola:   pega se ele esta no chao (polAlt = 0)
;   voador: pega se ele nao esta agachado e nao esta no alto do pulo
;   caixa:  pega se ele esta no chao; empurra pra tras
; ------------------------------------------------------------
checaObstaculos:
    push r0
    push r1
    push r2
    push r3
    push r4
    push r5
    push r6

    loadn r2, #0
    load r0, polTonto
    cmp r0, r2
    jne cobFim                ; ja esta tonto
    load r0, emElev
    cmp r0, r2
    jne cobFim                ; dentro do elevador: protegido

    load r1, polBase
    call andarDaBase          ; r0 = andar
    loadn r2, #280
    mul r2, r2, r0
    loadn r3, #960
    sub r3, r3, r2
    cmp r3, r1
    jne cobFim                ; no meio da escada
    mov r6, r0                ; r6 = andar do policial

    loadn r3, #39
    load r5, tela
    mul r5, r5, r3
    load r4, polX
    add r5, r5, r4            ; r5 = coluna esquerda do policial no mundo

    loadn r0, #0
cobLoop:
    loadn r1, #obsAndar
    add r1, r1, r0
    loadi r1, r1
    cmp r1, r6
    jne cobProx               ; outro andar

    loadn r1, #obsTela
    add r1, r1, r0
    loadi r2, r1
    loadn r3, #39
    mul r2, r2, r3
    loadn r1, #obsX
    add r1, r1, r0
    loadi r1, r1
    add r2, r2, r1            ; r2 = obstaculo no mundo
    cmp r2, r5
    jeq cobEncostou
    mov r1, r5
    inc r1
    cmp r2, r1
    jne cobProx
cobEncostou:
    loadn r1, #obsTipo
    add r1, r1, r0
    loadi r1, r1
    loadn r3, #0
    cmp r1, r3
    jne cobVoador
    load r1, polAlt           ; bola
    cmp r1, r3
    jne cobProx               ; pulando: passa por cima
    jmp cobBateu
cobVoador:
    load r1, polAgacha
    cmp r1, r3
    jne cobProx               ; agachado: passa por baixo
    load r1, polAlt
    loadn r3, #2
    cmp r1, r3
    jeq cobProx               ; no alto do pulo: passa por cima
    jmp cobBateu
cobProx:
    inc r0
    loadn r1, #8
    cmp r0, r1
    jne cobLoop

    load r1, polAlt           ; caixas: so pega no chao
    loadn r3, #0
    cmp r1, r3
    jne cobFim
    loadn r0, #0
cbxLoop:
    call dadosCaixa           ; r1 = tela, r2 = coluna, r3 = andar
    cmp r3, r6
    jne cbxProx
    loadn r3, #39
    mul r1, r1, r3
    add r1, r1, r2            ; r1 = caixa no mundo
    cmp r1, r5
    jeq cbxBateu
    mov r4, r5
    inc r4
    cmp r1, r4
    jne cbxProx
cbxBateu:
    call tontear
    call empurraPolicial
    jmp cobFim
cbxProx:
    inc r0
    loadn r4, #10
    cmp r0, r4
    jne cbxLoop
    jmp cobFim

cobBateu:
    call tontear
cobFim:
    pop r6
    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; tontear: derruba o policial (cancela pulo, agachado e auto-andar)
tontear:
    push r0
    call levanta
    loadn r0, #0
    store polPulo, r0
    store polAlt, r0
    store puloAvanca, r0
    store autoAnda, r0
    loadn r0, #2
    store heldDir, r0
    loadn r0, #30             ; TEMPO TONTO em quadros
    store polTonto, r0
    loadn r0, #4
    store polAnim, r0         ; caido (pose de agachado)
    call balaoPolicial        ; "AI!"
    push r1
    loadn r0, #sfxQueda
    loadn r1, #3
    call tocaEfeito
    pop r1
    pop r0
    rts

; empurraPolicial: 3 colunas pra tras de onde ele olha (caixa)
empurraPolicial:
    push r0
    push r1
    load r0, polDir
    loadn r1, #0
    cmp r0, r1
    jne epDireita
    load r0, polX
    loadn r1, #3
    sub r0, r0, r1            ; olhando pra direita: volta pra esquerda
    jmp epGrava
epDireita:
    load r0, polX
    loadn r1, #3
    add r0, r0, r1            ; olhando pra esquerda: volta pra direita
epGrava:
    store polX, r0
    pop r1
    pop r0
    rts

; ------------------------------------------------------------
; atualizaTonto: conta o tempo caido. Roda depois do
; atualizaAnimacao pra manter a pose 4 ate acabar.
; ------------------------------------------------------------
atualizaTonto:
    push r0
    push r1
    load r0, polTonto
    loadn r1, #0
    cmp r0, r1
    jeq atFim
    dec r0
    store polTonto, r0
    loadn r1, #4
    store polAnim, r1         ; continua caido
    loadn r1, #0
    cmp r0, r1
    jne atFim
    store polAnim, r1         ; acabou: levanta
atFim:
    pop r1
    pop r0
    rts

; ============================================================
; HISTORIA (abertura animada) - qualquer tecla pula
; ============================================================
telaHistoria:
    push r0
    push r1
    push r2
    push r3

    call paraMusica
    call limpaTela
    loadn r3, #0              ; r3 = 0 pra comparar com o "pulou?"

    loadn r0, #122            ; linha 3, coluna 2
    loadn r1, #hist1
    call imprimeLento
    cmp r0, r3
    jne thFim
    loadn r0, #202            ; linha 5
    loadn r1, #hist2
    call imprimeLento
    cmp r0, r3
    jne thFim
    loadn r0, #282            ; linha 7
    loadn r1, #hist3
    call imprimeLento
    cmp r0, r3
    jne thFim
    loadn r0, #15
    call esperaQuadros
    cmp r0, r3
    jne thFim

    loadn r0, #840            ; chao do "palco" na linha 21
    call chaoNaTela

    loadn r0, #760            ; ladrao (vermelho) atravessa a tela
    loadn r1, #2305           ; char 1 + vermelho (2304)
    loadn r2, #39
    call correSprite
    cmp r0, r3
    jne thFim

    loadn r0, #402            ; linha 10
    loadn r1, #hist4
    call imprimeLento
    cmp r0, r3
    jne thFim
    loadn r0, #482            ; linha 12
    loadn r1, #hist5
    call imprimeLento
    cmp r0, r3
    jne thFim

    loadn r0, #760            ; policial vai atras
    loadn r1, #1
    loadn r2, #39
    call correSprite
    cmp r0, r3
    jne thFim

    loadn r0, #562            ; linha 14
    loadn r1, #hist6
    call imprimeLento
    cmp r0, r3
    jne thFim
    loadn r0, #10
    call esperaQuadros
    cmp r0, r3
    jne thFim
    loadn r0, #642            ; linha 16
    loadn r1, #hist7
    call imprimeLento
    cmp r0, r3
    jne thFim
    loadn r0, #15
    call esperaQuadros
    cmp r0, r3
    jne thFim
    loadn r0, #962            ; linha 24
    loadn r1, #hist8
    call imprimeLento
    cmp r0, r3
    jne thFim
    loadn r0, #40
    call esperaQuadros
thFim:
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; ============================================================
; TELA DE TITULO - espera uma tecla; embaixo o policial
; corre atras do ladrao sem parar
; ============================================================
telaTitulo:
    push r0
    push r1
    push r2
    push r3
    push r5
    push r6

    call limpaTela
    loadn r0, #musTitulo
    call tocaMusica

    loadn r0, #91             ; "ICMC" amarelo: linha 2, coluna 11
    loadn r1, #banIcmc
    loadn r2, #2816
    loadn r3, #5
    call imprimeBloco
    loadn r0, #328            ; "KAPERS" vermelho: linha 8, coluna 8
    loadn r1, #banKapers
    loadn r2, #2304
    loadn r3, #5
    call imprimeBloco

    loadn r0, #564            ; linha 14, coluna 4
    loadn r1, #txtSub
    call imprimeTexto
    loadn r0, #682            ; linha 17, coluna 2
    loadn r1, #txtCtrl1
    call imprimeTexto
    loadn r0, #722            ; linha 18
    loadn r1, #txtCtrl2
    call imprimeTexto
    loadn r0, #762            ; linha 19
    loadn r1, #txtCtrl3
    call imprimeTexto
    loadn r0, #1080           ; chao na linha 27
    call chaoNaTela

    call esperaSoltar         ; tecla que pulou a historia ainda pode estar apertada
    loadn r5, #0              ; r5 = posicao da corrida
    loadn r6, #0              ; r6 = contador de quadros
ttLoop:
    call delay
    inchar r0
    loadn r1, #255
    cmp r0, r1
    jne ttFim                 ; apertou: comeca o jogo

    inc r6
    loadn r1, #16
    and r1, r6, r1            ; pisca a cada 16 quadros
    loadn r2, #0
    cmp r1, r2
    jne ttApaga
    loadn r0, #883            ; linha 22, coluna 3
    loadn r1, #txtAperte
    call imprimeTexto
    jmp ttCorre
ttApaga:
    loadn r0, #883
    loadn r1, #txtBranco
    call imprimeTexto
ttCorre:
    loadn r1, #1
    and r1, r6, r1
    cmp r1, r2
    jne ttLoop                ; a corrida anda so nos quadros pares
    call passoTitulo
    jmp ttLoop
ttFim:
    loadn r0, #sfxComeca
    loadn r1, #1
    call tocaEfeito
    pop r6
    pop r5
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; passoTitulo: r5 = posicao. Ladrao em r5, policial 10 colunas atras.
; Quando os dois saem da tela, recomeca do 0.
passoTitulo:
    push r0
    push r1
    push r4

    call apagaCorridaTitulo
    inc r5
    loadn r1, #49
    cmp r5, r1
    jne ptDesenha
    loadn r5, #0
ptDesenha:
    loadn r1, #1
    and r4, r5, r1            ; 0 ou 1
    loadn r1, #4
    mul r4, r4, r1
    add r4, r4, r1            ; r4 = 4 ou 8: pose de passo 1 ou 2

    loadn r1, #38
    cmp r5, r1
    jgr ptPolicial            ; ladrao ja saiu da tela
    loadn r0, #1000           ; linha 25
    add r0, r0, r5
    push r4
    loadn r1, #2305           ; char 1 + vermelho
    add r4, r4, r1
    call desenhaSprite
    pop r4
ptPolicial:
    loadn r1, #10
    cmp r5, r1
    jle ptFim                 ; policial ainda nao entrou
    loadn r0, #990            ; linha 25, 10 colunas atras
    add r0, r0, r5
    inc r4                    ; char 1 + pose (branco)
    call desenhaSprite
ptFim:
    pop r4
    pop r1
    pop r0
    rts

apagaCorridaTitulo:
    push r0
    push r1
    loadn r1, #38
    cmp r5, r1
    jgr actPolicial
    loadn r0, #1000
    add r0, r0, r5
    call apagaSprite
actPolicial:
    loadn r1, #10
    cmp r5, r1
    jle actFim
    loadn r0, #990
    add r0, r0, r5
    call apagaSprite
actFim:
    pop r1
    pop r0
    rts

; ============================================================
; AJUDANTES DAS TELAS
; ============================================================

; limpaTela: espaco nas 1200 posicoes
limpaTela:
    push r0
    push r1
    push r2
    loadn r0, #0
    loadn r1, #32
    loadn r2, #1200
ltLoop:
    outchar r1, r0
    inc r0
    cmp r0, r2
    jne ltLoop
    pop r2
    pop r1
    pop r0
    rts

; chaoNaTela: r0 = inicio da linha. Desenha 40 tiles de chao (21)
chaoNaTela:
    push r0
    push r1
    push r2
    loadn r1, #21
    loadn r2, #40
cntLoop:
    outchar r1, r0
    inc r0
    dec r2
    jnz cntLoop
    pop r2
    pop r1
    pop r0
    rts

; esperaQuadros: r0 = quantos quadros -> r0 = 1 se apertou tecla, 0 se nao
esperaQuadros:
    push r1
    push r2
    mov r1, r0
eqLoop:
    call delay
    inchar r2
    loadn r0, #255
    cmp r2, r0
    jne eqTecla
    dec r1
    jnz eqLoop
    loadn r0, #0
    jmp eqFim
eqTecla:
    loadn r0, #1
eqFim:
    pop r2
    pop r1
    rts

; esperaSoltar: espera ate nenhuma tecla estar apertada
esperaSoltar:
    push r0
    push r1
    loadn r1, #255
esLoop:
    inchar r0
    cmp r0, r1
    jne esLoop
    pop r1
    pop r0
    rts

; imprimeLento: efeito de maquina de escrever.
; r0 = posicao, r1 = texto -> r0 = 1 se apertou tecla (pular), 0 se nao
imprimeLento:
    push r1
    push r2
    push r3
    push r4
    mov r3, r0
    loadn r4, #0
ilLoop:
    loadi r2, r1
    cmp r2, r4
    jeq ilAcabou
    outchar r2, r3
    loadn r0, #32
    cmp r2, r0
    jeq ilSemTique            ; espaco nao faz barulho
    push r1
    loadn r0, #sfxTecla       ; tique da maquina de escrever
    loadn r1, #2
    call tocaEfeito
    pop r1
ilSemTique:
    inc r3
    inc r1
    loadn r0, #1              ; VELOCIDADE DO TEXTO: quadros por letra
    call esperaQuadros
    cmp r0, r4
    jne ilFim                 ; apertou tecla: r0 = 1
    jmp ilLoop
ilAcabou:
    loadn r0, #0
ilFim:
    pop r4
    pop r3
    pop r2
    pop r1
    rts

; imprimeBloco: letras grandes. r0 = posicao, r1 = primeira linha,
; r2 = cor, r3 = quantas linhas. Cada 'X' vira um bloco (char 31).
imprimeBloco:
    push r0
    push r1
    push r3
    push r4
    push r5
    push r6
    loadn r6, #31
    add r6, r6, r2            ; bloco colorido
ibLinha:
    push r0
ibChar:
    loadi r4, r1
    inc r1
    loadn r5, #0
    cmp r4, r5
    jeq ibFimLinha            ; fim da string: r1 ja aponta pra proxima linha
    loadn r5, #88             ; 'X'
    cmp r4, r5
    jne ibPula
    outchar r6, r0
ibPula:
    inc r0
    jmp ibChar
ibFimLinha:
    pop r0
    loadn r5, #40
    add r0, r0, r5
    dec r3
    jnz ibLinha
    pop r6
    pop r5
    pop r4
    pop r3
    pop r1
    pop r0
    rts

; correSprite: r0 = canto de cima a esquerda, r1 = char base (com cor),
; r2 = quantos passos pra direita -> r0 = 1 se apertou tecla
correSprite:
    push r1
    push r2
    push r3
    push r4
    push r5
    mov r3, r0
    loadn r5, #4              ; pose de passo 1 (char base + 4)
csLoop:
    add r4, r1, r5
    mov r0, r3
    call desenhaSprite
    loadn r0, #1              ; VELOCIDADE DA CORRIDA: quadros por passo
    call esperaQuadros
    loadn r4, #0
    cmp r0, r4
    jne csFim                 ; apertou tecla: r0 = 1
    mov r0, r3
    call apagaSprite
    inc r3
    loadn r4, #12
    sub r5, r4, r5            ; troca a perna: 4 <-> 8
    dec r2
    jnz csLoop
    loadn r0, #0
csFim:
    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    rts

; desenhaSprite: r0 = canto de cima a esquerda, r4 = primeiro char (2x2)
desenhaSprite:
    push r0
    push r1
    push r4
    outchar r4, r0
    inc r0
    inc r4
    outchar r4, r0
    loadn r1, #39
    add r0, r0, r1
    inc r4
    outchar r4, r0
    inc r0
    inc r4
    outchar r4, r0
    pop r4
    pop r1
    pop r0
    rts

; apagaSprite: r0 = canto de cima a esquerda. Escreve espaco no 2x2
apagaSprite:
    push r0
    push r1
    push r2
    loadn r1, #32
    outchar r1, r0
    inc r0
    outchar r1, r0
    loadn r2, #39
    add r0, r0, r2
    outchar r1, r0
    inc r0
    outchar r1, r0
    pop r2
    pop r1
    pop r0
    rts

; ============================================================
; EFEITOS (no lugar do som, que o ICMC nao tem)
;   Baloes de texto que aparecem por alguns quadros:
;     slot 0 = policial ("AI!" amarelo quando cai)
;     slot 1 = ladrao   ("!" vermelho quando ve o policial)
;   Borda piscando no fim de jogo: amarela se pegou, vermelha se fugiu.
; ============================================================

iniciaBaloes:
    push r0
    push r1
    loadn r0, #0
    loadn r1, #balTimer
    storei r1, r0
    inc r1
    storei r1, r0
    pop r1
    pop r0
    rts

; mostraBalao: r0 = slot, r1 = posicao na tela, r2 = texto
mostraBalao:
    push r3
    push r4
    call apagaBalao           ; se ja tinha um nesse slot, apaga
    loadn r3, #balPos
    add r3, r3, r0
    storei r3, r1
    loadn r3, #balTxt
    add r3, r3, r0
    storei r3, r2
    loadn r3, #balTela
    add r3, r3, r0
    load r4, tela
    storei r3, r4
    loadn r3, #balTimer
    add r3, r3, r0
    loadn r4, #15             ; TEMPO DO BALAO em quadros
    storei r3, r4
    pop r4
    pop r3
    rts

; apagaBalao: r0 = slot. Restaura o fundo embaixo do texto
; (so se o balao esta na tela que aparece)
apagaBalao:
    push r0
    push r1
    push r2
    push r3
    loadn r1, #balTimer
    add r1, r1, r0
    loadi r1, r1
    loadn r2, #0
    cmp r1, r2
    jeq abFim                 ; nao tem balao nesse slot
    loadn r1, #balTela
    add r1, r1, r0
    loadi r1, r1
    load r2, tela
    cmp r1, r2
    jne abFim
    loadn r1, #balTxt
    add r1, r1, r0
    loadi r1, r1              ; r1 = texto
    loadn r2, #balPos
    add r2, r2, r0
    loadi r0, r2              ; r0 = posicao
    loadn r3, #0
abLoop:
    loadi r2, r1
    cmp r2, r3
    jeq abFim
    call restauraChar
    inc r0
    inc r1
    jmp abLoop
abFim:
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; atualizaBaloes: conta o tempo dos 2 baloes; quando acaba, apaga
atualizaBaloes:
    push r0
    push r1
    push r2
    push r3
    loadn r0, #0
atbLoop:
    loadn r1, #balTimer
    add r1, r1, r0
    loadi r2, r1
    loadn r3, #0
    cmp r2, r3
    jeq atbProx
    loadn r3, #1
    cmp r2, r3
    jne atbConta
    call apagaBalao           ; ultimo quadro: apaga antes de zerar
atbConta:
    dec r2
    storei r1, r2
atbProx:
    inc r0
    loadn r1, #2
    cmp r0, r1
    jne atbLoop
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; desenhaBaloes: redesenha os baloes ativos todo quadro (um sprite
; passando por cima apaga um pedaco, aqui ele volta)
desenhaBaloes:
    push r0
    push r1
    push r2
    push r3
    push r4
    loadn r4, #0
dbLoop:
    loadn r1, #balTimer
    add r1, r1, r4
    loadi r1, r1
    loadn r2, #0
    cmp r1, r2
    jeq dbProx
    loadn r1, #balTela
    add r1, r1, r4
    loadi r1, r1
    load r2, tela
    cmp r1, r2
    jne dbProx
    loadn r1, #balPos
    add r1, r1, r4
    loadi r0, r1
    loadn r1, #balTxt
    add r1, r1, r4
    loadi r1, r1
    loadn r2, #2816           ; slot 0: amarelo
    loadn r3, #0
    cmp r4, r3
    jeq dbCor
    loadn r2, #2304           ; slot 1: vermelho
dbCor:
    call imprimeTextoCor
dbProx:
    inc r4
    loadn r1, #2
    cmp r4, r1
    jne dbLoop
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; balaoPolicial: "AI!" em cima da cabeca do policial
balaoPolicial:
    push r0
    push r1
    push r2
    call calculaTL            ; r0 = cabeca do policial
    loadn r1, #40
    sub r1, r0, r1            ; uma linha acima
    load r0, polX
    loadn r2, #38
    cmp r0, r2
    jne bpPoe
    dec r1                    ; na ultima coluna: puxa 1 pra esquerda
bpPoe:
    loadn r0, #0
    loadn r2, #txtAi
    call mostraBalao
    pop r2
    pop r1
    pop r0
    rts

; balaoLadrao: "!" em cima da cabeca do ladrao (so se ele esta na tela)
balaoLadrao:
    push r0
    push r1
    push r2
    load r0, ladTela
    load r1, tela
    cmp r0, r1
    jne blFim
    load r1, ladBase
    load r0, ladX
    add r1, r1, r0
    loadn r0, #80
    sub r1, r1, r0            ; duas linhas acima dos pes
    loadn r0, #1
    loadn r2, #txtAlerta
    call mostraBalao
blFim:
    pop r2
    pop r1
    pop r0
    rts

; imprimeTextoCor: r0 = posicao, r1 = texto, r2 = cor
imprimeTextoCor:
    push r0
    push r1
    push r3
    push r4
    loadn r4, #0
itcLoop:
    loadi r3, r1
    cmp r3, r4
    jeq itcFim
    add r3, r3, r2
    outchar r3, r0
    inc r0
    inc r1
    jmp itcLoop
itcFim:
    pop r4
    pop r3
    pop r1
    pop r0
    rts

; ------------------------------------------------------------
; piscaBorda: r2 = cor, r3 = quantas piscadas. Moldura de blocos
; em volta da tela inteira, acende e apaga, termina acesa.
; ------------------------------------------------------------
piscaBorda:
    push r0
    push r3
    push r4
pbLoop:
    loadn r4, #31
    add r4, r4, r2
    call bordaCom
    loadn r0, #3
    call esperaFixo
    loadn r4, #32
    call bordaCom
    loadn r0, #3
    call esperaFixo
    dec r3
    jnz pbLoop
    loadn r4, #31
    add r4, r4, r2
    call bordaCom
    pop r4
    pop r3
    pop r0
    rts

; bordaCom: r4 = caractere. Linhas 0 e 29 inteiras, colunas 0 e 39.
bordaCom:
    push r0
    push r1
    push r2
    loadn r0, #0              ; linha 0
    loadn r1, #1160           ; linha 29
    loadn r2, #40
bcHoriz:
    outchar r4, r0
    outchar r4, r1
    inc r0
    inc r1
    dec r2
    jnz bcHoriz
    loadn r0, #40             ; coluna 0, linha 1
    loadn r1, #79             ; coluna 39, linha 1
    loadn r2, #28
bcVert:
    outchar r4, r0
    outchar r4, r1
    push r2
    loadn r2, #40
    add r0, r0, r2
    add r1, r1, r2
    pop r2
    dec r2
    jnz bcVert
    pop r2
    pop r1
    pop r0
    rts

; esperaFixo: r0 = quantos quadros. Espera sem olhar o teclado.
esperaFixo:
    push r0
efLoop:
    call delay
    dec r0
    jnz efLoop
    pop r0
    rts

; ============================================================
; DESENHO SEM PISCAR
;   Antes, o sprite era apagado no meio do quadro (quando andava) e
;   so redesenhado no fim. Se o simulador atualizava a janela nesse
;   meio tempo, o sprite sumia. Agora o sprite e desenhado na posicao
;   nova primeiro, e so depois sao apagadas as celulas da posicao
;   antiga que o desenho novo nao cobriu. Cada sprite lembra onde foi
;   desenhado da ultima vez (polDes..., ladDes..., obsDes..., carDes...).
; ============================================================

; apagaSobras2x2: r1 = canto antigo, r2 = 1 se o antigo tinha linha de cima,
;                 r0 = canto novo,   r5 = 1 se o novo tem linha de cima
apagaSobras2x2:
    push r3
    push r6
    loadn r6, #0
    cmp r2, r6
    jeq as2Baixo
    mov r3, r1
    call sobraCelula
    inc r3
    call sobraCelula
as2Baixo:
    loadn r6, #40
    add r3, r1, r6
    call sobraCelula
    inc r3
    call sobraCelula
    pop r6
    pop r3
    rts

; sobraCelula: r3 = celula do desenho antigo. Se o desenho novo
; (r0 = canto, r5 = tem linha de cima) nao cobre ela, restaura o fundo.
sobraCelula:
    push r0
    push r4
    push r6
    loadn r6, #40
    add r4, r0, r6
    cmp r3, r4
    jeq scFim                 ; coberta pela linha de baixo nova
    inc r4
    cmp r3, r4
    jeq scFim
    loadn r6, #0
    cmp r5, r6
    jeq scApaga
    cmp r3, r0
    jeq scFim                 ; coberta pela linha de cima nova
    mov r4, r0
    inc r4
    cmp r3, r4
    jeq scFim
scApaga:
    mov r0, r3
    call restauraSobra
scFim:
    pop r6
    pop r4
    pop r0
    rts

; restauraSobra: r0 = celula. Restaura o fundo, menos dentro do elevador
; (o carro ja foi redesenhado neste quadro; restaurar faria um buraco)
restauraSobra:
    push r1
    push r2
    call celulaNoCarro
    loadn r2, #0
    cmp r1, r2
    jne rsFim
    call restauraChar
rsFim:
    pop r2
    pop r1
    rts

; celulaNoCarro: r0 = celula -> r1 = 1 se fica dentro do carro do elevador
celulaNoCarro:
    push r2
    push r3
    loadn r1, #0
    load r2, tela
    loadn r3, #2
    cmp r2, r3
    jne cncFim
    load r2, elevBase
    loadn r3, #103
    sub r2, r2, r3            ; canto do teto do carro
    cmp r0, r2
    jle cncFim                ; antes do carro
    sub r2, r0, r2            ; distancia ate o canto
    loadn r3, #200
    cmp r2, r3
    jeg cncFim                ; depois das 5 linhas do carro
    loadn r3, #40
    mod r2, r2, r3            ; coluna dentro do carro
    loadn r3, #6
    cmp r2, r3
    jeg cncFim
    loadn r1, #1
cncFim:
    pop r3
    pop r2
    rts

; zeraDesenhos: depois de redesenhar a tela inteira, ninguem tem
; desenho antigo pra apagar (chamada pelo trocaTela)
zeraDesenhos:
    push r0
    push r1
    push r2
    loadn r0, #0
    store polDesOk, r0
    store ladDesOk, r0
    store carDesOk, r0
    loadn r1, #obsDesOk
    loadn r2, #8
zdLoop:
    storei r1, r0
    inc r1
    dec r2
    jnz zdLoop
    pop r2
    pop r1
    pop r0
    rts

; ------------------------------------------------------------
desenhaPolicial:
    push r0
    push r1
    push r2
    push r3
    push r4
    push r5

    load r0, polAnim
    add r0, r0, r0
    add r0, r0, r0            ; pose * 4
    load r1, polDir
    loadn r2, #0
    cmp r1, r2
    jeq dpDireita
    loadn r4, #96
    jmp dpBase
dpDireita:
    loadn r4, #1
dpBase:
    add r4, r4, r0            ; r4 = primeiro caractere da pose

    call calculaTL            ; r0 = canto de cima a esquerda
    loadn r5, #1              ; r5 = 1: tem linha de cima
    load r2, polAnim
    loadn r3, #4
    cmp r2, r3
    jne dpCima
    loadn r5, #0              ; agachado ou caido: so a linha de baixo
    inc r4
    inc r4
    jmp dpBaixo
dpCima:
    mov r1, r0
    outchar r4, r1
    inc r1
    inc r4
    outchar r4, r1
    inc r4
dpBaixo:
    loadn r3, #40
    add r1, r0, r3
    outchar r4, r1
    inc r1
    inc r4
    outchar r4, r1

    load r1, polDesOk         ; agora apaga o que sobrou do desenho anterior
    loadn r3, #0
    cmp r1, r3
    jeq dpGuarda
    load r1, polDesTL
    load r2, polDesTopo
    call apagaSobras2x2
dpGuarda:
    store polDesTL, r0
    store polDesTopo, r5
    loadn r1, #1
    store polDesOk, r1

    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; ------------------------------------------------------------
desenhaLadrao:
    push r0
    push r1
    push r2
    push r3
    push r4
    push r5

    load r0, ladTela
    load r1, tela
    cmp r0, r1
    jeq ddlVis
    load r1, ladDesOk         ; saiu da tela: apaga o ultimo desenho dele
    loadn r2, #0
    cmp r1, r2
    jeq ddlFim
    load r1, ladDesTL
    loadn r2, #1
    loadn r0, #2000           ; "desenho novo" fora da tela: apaga as 4 celulas
    loadn r5, #0
    call apagaSobras2x2
    loadn r1, #0
    store ladDesOk, r1
    jmp ddlFim

ddlVis:
    load r2, ladAnim
    add r2, r2, r2
    add r2, r2, r2            ; pose * 4
    load r1, ladDir
    loadn r3, #0
    cmp r1, r3
    jeq ddlDireita
    loadn r4, #96
    jmp ddlBase
ddlDireita:
    loadn r4, #1
ddlBase:
    add r4, r4, r2
    loadn r2, #2304           ; vermelho (9 x 256)
    add r4, r4, r2

    call calculaTLLadrao      ; r0 = canto
    mov r1, r0
    outchar r4, r1
    inc r1
    inc r4
    outchar r4, r1
    loadn r3, #39
    add r1, r1, r3            ; linha de baixo
    inc r4
    outchar r4, r1
    inc r1
    inc r4
    outchar r4, r1

    load r1, ladDesOk
    loadn r3, #0
    cmp r1, r3
    jeq ddlGuarda
    load r1, ladDesTL
    loadn r2, #1
    loadn r5, #1
    call apagaSobras2x2
ddlGuarda:
    store ladDesTL, r0
    loadn r1, #1
    store ladDesOk, r1
ddlFim:
    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; ------------------------------------------------------------
desenhaObstaculos:
    push r0
    push r1
    push r2
    push r3
    push r4
    push r5
    push r6

    load r3, tela
    loadn r0, #0
dobLoop:
    call posObstaculo         ; r1 = posicao, r2 = tela dele
    loadn r5, #obsDesOk
    add r5, r5, r0
    loadn r6, #obsDesPos
    add r6, r6, r0
    cmp r2, r3
    jne dobFora

    loadn r4, #obsTipo
    add r4, r4, r0
    loadi r4, r4
    loadn r2, #0
    cmp r4, r2
    jne dobVoador
    loadn r4, #2844           ; bola: char 28 amarelo
    jmp dobDesenha
dobVoador:
    loadn r4, #2590           ; voador: char 30 verde-limao
dobDesenha:
    outchar r4, r1
    loadi r4, r5              ; tinha desenho antes?
    cmp r4, r2
    jeq dobGuarda
    loadi r4, r6
    cmp r4, r1
    jeq dobGuarda             ; nao andou
    push r0
    mov r0, r4
    call restauraSobra        ; apaga a posicao antiga
    pop r0
dobGuarda:
    storei r6, r1
    loadn r4, #1
    storei r5, r4
    jmp dobProx

dobFora:
    loadi r4, r5              ; saiu da tela: apaga o ultimo desenho
    loadn r2, #0
    cmp r4, r2
    jeq dobProx
    loadi r4, r6
    push r0
    mov r0, r4
    call restauraSobra
    pop r0
    loadn r4, #0
    storei r5, r4
dobProx:
    inc r0
    loadn r1, #8
    cmp r0, r1
    jne dobLoop

    pop r6
    pop r5
    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; ------------------------------------------------------------
; desenhaCarroSemPisca: desenha o carro e depois apaga a linha
; que sobrou da posicao antiga (quando ele andou)
; ------------------------------------------------------------
desenhaCarroSemPisca:
    push r0
    push r1
    push r2
    push r3
    push r4

    call desenhaCarro
    load r0, carDesOk
    loadn r1, #0
    cmp r0, r1
    jeq dcsGuarda
    load r0, carDesBase
    load r1, elevBase
    cmp r0, r1
    jeq dcsGuarda             ; nao andou
    loadn r2, #103
    sub r0, r0, r2            ; canto antigo
    sub r1, r1, r2            ; canto novo
    loadn r3, #5              ; 5 linhas do carro antigo
dcsLinha:
    cmp r0, r1
    jle dcsApaga              ; linha antiga acima do carro novo
    loadn r4, #160
    add r4, r1, r4
    cmp r0, r4
    jgr dcsApaga              ; linha antiga abaixo do carro novo
    jmp dcsProx
dcsApaga:
    call restauraLinha6       ; r0 = inicio da linha
dcsProx:
    loadn r4, #40
    add r0, r0, r4
    dec r3
    jnz dcsLinha
dcsGuarda:
    load r0, elevBase
    store carDesBase, r0
    loadn r0, #1
    store carDesOk, r0

    pop r4
    pop r3
    pop r2
    pop r1
    pop r0
    rts

; ============================================================
; SOM
;   O jogo roda no ritmo do som: cada quadro (o "delay") toca 50 ms
;   de alguma coisa e o simulador espera a nota acabar. Assim a
;   velocidade e a mesma em qualquer computador.
;   Prioridade: efeito tocando > musica > silencio.
;   Notas: uma letra por quadro, '.' = silencio (ver tabela em freqNota).
; ============================================================

iniciaSom:
    push r0
    loadn r0, #0
    store musPtr, r0
    store sfxPtr, r0
    loadn r0, #1
    store musLigada, r0
    pop r0
    rts

; delay: o "relogio" do jogo. Toca 50 ms (efeito, musica ou silencio).
delay:
    push r0
    push r1
    push r2
    push r3

    loadn r3, #0
    load r0, sfxPtr           ; tem efeito tocando?
    cmp r0, r3
    jeq dlyMusica
    loadi r1, r0
    cmp r1, r3
    jeq dlyFimEfeito
    inc r0
    store sfxPtr, r0
    load r2, sfxOnda
    jmp dlyToca
dlyFimEfeito:
    store sfxPtr, r3          ; efeito acabou

dlyMusica:
    load r0, musLigada
    cmp r0, r3
    jeq dlySilencio
    load r0, musPtr
    cmp r0, r3
    jeq dlySilencio           ; nenhuma musica escolhida
    loadi r1, r0
    cmp r1, r3
    jne dlyNota
    load r0, musInicio        ; acabou a musica: volta pro comeco
    loadi r1, r0
dlyNota:
    inc r0
    store musPtr, r0
    loadn r2, #1              ; onda quadrada: som de 8 bits
    jmp dlyToca
dlySilencio:
    loadn r1, #46             ; '.'
    loadn r2, #0

dlyToca:
    call freqNota             ; r1 = letra -> r0 = frequencia
    loadn r1, #50             ; DURACAO DO QUADRO em ms (maior = jogo mais lento)
    sound r0, r1, r2

    pop r3
    pop r2
    pop r1
    pop r0
    rts

; tocaEfeito: r0 = texto do efeito, r1 = onda (0 seno, 1 quadrada,
; 2 triangulo, 3 dente de serra). Toca por cima da musica.
tocaEfeito:
    store sfxPtr, r0
    store sfxOnda, r1
    rts

; tocaMusica: r0 = texto da musica (toca em loop)
tocaMusica:
    store musInicio, r0
    store musPtr, r0
    rts

paraMusica:
    push r0
    loadn r0, #0
    store musPtr, r0
    pop r0
    rts

; freqNota: r1 = letra -> r0 = frequencia em Hz (0 = silencio)
;   c d e f g a b s  = do re mi fa sol la si sol#  (oitava 4)
;   C D E F G A B S  = as mesmas uma oitava acima  (oitava 5)
;   1 2 3            = do mi sol                   (oitava 6)
;   x y z            = la re sol graves
freqNota:
    push r2
    loadn r0, #0
    loadn r2, #99             ; c
    cmp r1, r2
    jne fn1
    loadn r0, #262
    jmp fnFim
fn1:
    loadn r2, #100            ; d
    cmp r1, r2
    jne fn2
    loadn r0, #294
    jmp fnFim
fn2:
    loadn r2, #101            ; e
    cmp r1, r2
    jne fn3
    loadn r0, #330
    jmp fnFim
fn3:
    loadn r2, #102            ; f
    cmp r1, r2
    jne fn4
    loadn r0, #349
    jmp fnFim
fn4:
    loadn r2, #103            ; g
    cmp r1, r2
    jne fn5
    loadn r0, #392
    jmp fnFim
fn5:
    loadn r2, #97             ; a
    cmp r1, r2
    jne fn6
    loadn r0, #440
    jmp fnFim
fn6:
    loadn r2, #98             ; b
    cmp r1, r2
    jne fn7
    loadn r0, #494
    jmp fnFim
fn7:
    loadn r2, #115            ; s (sol#)
    cmp r1, r2
    jne fn8
    loadn r0, #415
    jmp fnFim
fn8:
    loadn r2, #67             ; C
    cmp r1, r2
    jne fn9
    loadn r0, #523
    jmp fnFim
fn9:
    loadn r2, #68             ; D
    cmp r1, r2
    jne fn10
    loadn r0, #587
    jmp fnFim
fn10:
    loadn r2, #69             ; E
    cmp r1, r2
    jne fn11
    loadn r0, #659
    jmp fnFim
fn11:
    loadn r2, #70             ; F
    cmp r1, r2
    jne fn12
    loadn r0, #698
    jmp fnFim
fn12:
    loadn r2, #71             ; G
    cmp r1, r2
    jne fn13
    loadn r0, #784
    jmp fnFim
fn13:
    loadn r2, #65             ; A
    cmp r1, r2
    jne fn14
    loadn r0, #880
    jmp fnFim
fn14:
    loadn r2, #66             ; B
    cmp r1, r2
    jne fn15
    loadn r0, #988
    jmp fnFim
fn15:
    loadn r2, #83             ; S (sol# agudo)
    cmp r1, r2
    jne fn16
    loadn r0, #831
    jmp fnFim
fn16:
    loadn r2, #49             ; 1
    cmp r1, r2
    jne fn17
    loadn r0, #1047
    jmp fnFim
fn17:
    loadn r2, #50             ; 2
    cmp r1, r2
    jne fn18
    loadn r0, #1319
    jmp fnFim
fn18:
    loadn r2, #51             ; 3
    cmp r1, r2
    jne fn19
    loadn r0, #1568
    jmp fnFim
fn19:
    loadn r2, #120            ; x
    cmp r1, r2
    jne fn20
    loadn r0, #110
    jmp fnFim
fn20:
    loadn r2, #121            ; y
    cmp r1, r2
    jne fn21
    loadn r0, #147
    jmp fnFim
fn21:
    loadn r2, #122            ; z
    cmp r1, r2
    jne fnFim
    loadn r0, #196
fnFim:
    pop r2
    rts
