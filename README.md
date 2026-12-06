# ☕ Acordado

Um app minúsculo para a barra de menus do macOS que impede o Mac de dormir. Um clique liga, outro desliga.

É o `caffeinate -dims` com um botão: nativo, em Swift, sem dependências e sem processo rodando escondido no terminal.

```
 ☕  clique: liga ou desliga · botão direito: opções
┌──────────────────────────────┐
│ ✓ Manter o Mac acordado      │
│   Desliga às 18:30           │
│   Ligar por                ▸ │  30 minutos · 1 hora · 2 horas · 4 horas
├──────────────────────────────┤
│   Abrir ao iniciar sessão    │
├──────────────────────────────┤
│   Sair                    ⌘Q │
└──────────────────────────────┘
```

## Por que existe

Quem usa `caffeinate` no terminal conhece o problema: você liga, esquece, e depois não sabe mais se está ligado. Rodar o comando duas vezes deixa dois processos empilhados, e nada na tela avisa.

O Acordado resolve isso com um ícone: xícara cheia quer dizer ligado, xícara vazia quer dizer desligado.

## Recursos

- **Liga e desliga com um clique** no ícone.
- **Liga com prazo** (30 minutos, 1, 2 ou 4 horas) e desliga sozinho no fim.
- **Controle pelo terminal** por URL, para usar em atalhos e scripts.
- **Abre ao iniciar sessão**, se você quiser.
- **Sem ícone no Dock** e sem janela: só a xícara na barra.

## Requisitos

- macOS 14 (Sonoma) ou mais novo
- Xcode 16 ou mais novo, para compilar

## Instalação

Ainda não há versão pronta para baixar; o app é compilado na sua máquina, o que leva alguns segundos.

```bash
git clone https://github.com/dfcapistrano/acordado.git
cd acordado
./build.sh
cp -R build/Acordado.app /Applications/
open /Applications/Acordado.app
```

A xícara aparece na barra de menus. Para o app abrir sozinho quando você liga o Mac, clique nela com o botão direito e marque **Abrir ao iniciar sessão**.

### Atualização

Feche o app (botão direito na xícara, **Sair**) e repita a instalação a partir de `git pull`:

```bash
git pull
./build.sh
rm -rf /Applications/Acordado.app
cp -R build/Acordado.app /Applications/
open /Applications/Acordado.app
```

### Remoção

No menu do botão direito, desmarque **Abrir ao iniciar sessão**, escolha **Sair** e apague o app:

```bash
rm -rf /Applications/Acordado.app
```

## Uso

### Pela barra de menus

| Gesto no ícone | O que faz |
| --- | --- |
| **Clique** | Liga ou desliga na hora. |
| **Botão direito** (ou Control-clique, ou Option-clique) | Abre o menu de opções. |

Deixe o ponteiro parado sobre a xícara para ver se está ligado e até quando.

O menu de opções:

| Item | O que faz |
| --- | --- |
| **Manter o Mac acordado** | Liga ou desliga, sem prazo. |
| **Ligar por** | Liga por um tempo fixo. O menu e a dica do ícone passam a mostrar a hora em que desliga. |
| **Abrir ao iniciar sessão** | Abre o app sozinho quando você entra no Mac. |
| **Sair** | Fecha o app. O Mac volta a dormir normalmente. |

### Pelo terminal

O app responde a endereços `acordado://`, e abre sozinho se estiver fechado:

| Comando | O que faz |
| --- | --- |
| `open -g acordado://on` | Liga, sem prazo. |
| `open -g "acordado://on?minutes=90"` | Liga por 90 minutos. |
| `open -g acordado://off` | Desliga. |
| `open -g acordado://toggle` | Alterna. |

O `-g` evita que o app roube o foco da janela em que você está.

Para ter atalhos curtos, coloque no seu `~/.zshrc`:

```bash
alias cfon='open -g acordado://on'
alias cfoff='open -g acordado://off'
```

Assim o terminal e a xícara ficam sempre em sincronia.

### Conferindo se está ligado

```bash
pmset -g assertions | grep Acordado
```

Com o app ligado, aparecem quatro linhas. Desligado, nenhuma.

## Como funciona

O Acordado pede ao macOS as mesmas travas de energia que o `caffeinate -dims` usa, direto pelo IOKit:

| Trava | Equivale a | Efeito |
| --- | --- | --- |
| `PreventUserIdleDisplaySleep` | `-d` | A tela não apaga por inatividade. |
| `PreventUserIdleSystemSleep` | `-i` | O Mac não dorme por inatividade. |
| `PreventDiskIdle` | `-m` | O disco não entra em repouso. |
| `PreventSystemSleep` | `-s` | O Mac não dorme, **só quando está na tomada**. |

As travas pertencem ao processo do app. Se ele fechar, por qualquer motivo, o macOS as libera na hora: não sobra nada preso.

Duas coisas que ele **não** faz, assim como o `caffeinate`:

- Não impede o Mac de dormir quando você fecha a tampa.
- Não impede que você mesmo coloque o Mac para dormir pelo menu Apple.

## Estrutura do código

| Arquivo | Conteúdo |
| --- | --- |
| [`Sources/Acordado/KeepAwake.swift`](Sources/Acordado/KeepAwake.swift) | As travas de energia, o prazo e os comandos por URL. |
| [`Sources/Acordado/StatusItemController.swift`](Sources/Acordado/StatusItemController.swift) | O ícone, os cliques e o menu, em AppKit. |
| [`Sources/Acordado/AcordadoApp.swift`](Sources/Acordado/AcordadoApp.swift) | A entrada do app, em SwiftUI, e o recebimento dos endereços `acordado://`. |
| [`Support/Info.plist`](Support/Info.plist) | Identidade do app e o registro do endereço `acordado://`. |
| [`build.sh`](build.sh) | Compila e monta o `Acordado.app`. |

O ícone é feito em AppKit porque o `MenuBarExtra` do SwiftUI sempre abre um menu no clique, e a ideia aqui é o clique já ligar.

O projeto é um pacote Swift comum. Para compilar sem montar o app:

```bash
swift build
```

## Licença

[MIT](LICENSE). Use, modifique e distribua à vontade.
