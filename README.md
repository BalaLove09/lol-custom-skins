# lol-custom-skins

Pacote de **skins customizadas do League of Legends** do nosso grupo de amigos. As skins são feitas pela comunidade (não são oficiais) e são instaladas com o [CS LOL Manager](https://github.com/LeagueToolkit/cslol-manager).

A ideia é ser um **pacote compartilhado**: todo mundo instala o mesmo `loadout.json`, então todos ficam com as mesmas skins ativas e conseguem ver as skins uns dos outros na partida.

> ## ⚠️ Aviso importante
> Skins customizadas **não são oficiais nem suportadas pela Riot Games**. Modificar arquivos do jogo vai contra os Termos de Serviço e **existe risco** (inclusive de punição na conta), mesmo que o CS LOL Manager seja usado há anos pela comunidade. Patches do jogo podem quebrar as skins até elas serem atualizadas. **Use por sua conta e risco.** Só instale mods de fontes em que você confia.
>
> As skins customizadas só aparecem **para quem também tem o mod instalado**. Os outros jogadores veem a skin normal.

> ## 🛑 Alerta do Riot Vanguard (novembro de 2026)
> O Vanguard pode mostrar: *"We've detected that the following software is interrupting the game regularly, consider disabling it to improve performance: ...\cslol-manager\cslol-tools\cslol-dll.dll"*. Esse `cslol-dll.dll` é a DLL que o CS LOL Manager injeta no jogo para carregar as skins. **O Vanguard está identificando e bloqueando essa DLL.**
>
> O que as fontes oficiais dizem (consultado em 27/11/2026):
> - **Os desenvolvedores do cslol/LTK Manager** ([discussão #1101](https://github.com/orgs/LeagueToolkit/discussions/1101), 25/11/2026): uma atualização do Vanguard (`1.19.3.22`/`1.19.3.23`), liberada aos poucos, passou a bloquear a injeção da DLL do patcher. Os mods pararam de funcionar para quem recebeu a atualização. **Ainda não há correção**, e eles mesmos acham improvável que a solução que estão testando funcione. Ver também a [issue #1100 do ltk-manager](https://github.com/LeagueToolkit/ltk-manager/issues/1100).
> - **Versão:** a instalada (`2026-04-15-23f2308`) é a [mais recente do cslol-manager](https://github.com/LeagueToolkit/cslol-manager/releases), que está em **modo de manutenção**; o desenvolvimento passou para o [LTK Manager](https://github.com/LeagueToolkit/ltk-manager), que também é afetado pelo bloqueio. Não existe versão com correção oficial.
> - **Riot** ([Game Memory Access Removed for Third Party Apps](https://support.riotgames.com/en-us/riot/performance/game-memory-access-removed-for-third-party-apps), 29/09/2026): desde 06/10/2026 o acesso à memória do jogo é bloqueado para apps de terceiros desconhecidos, incluindo *"trackers, overlays, or mods"*. Segundo a Riot, o bloqueio *"does not result in bans by itself"*. Ou seja, só o bloqueio não gera banimento, mas isso **não** quer dizer que mods de skin sejam permitidos: continuam fora dos Termos de Serviço.
> - **Sobre banimento**, um colaborador do cslol: *"everything is banable if riot feels like it"* ([issue #51](https://github.com/LeagueToolkit/cslol-manager/issues/51)). Nenhuma fonte oficial garante que seja seguro.
>
> **Recomendação:** se o Vanguard mostrar esse alerta, **pare de usar** (feche o CustomSkin/CS LOL Manager) até os desenvolvedores publicarem uma correção oficial na [discussão #1101](https://github.com/orgs/LeagueToolkit/discussions/1101). **Não** tente esconder, renomear ou contornar a DLL ou o Vanguard: isso é burlar o anti-cheat e aumenta muito o risco para a conta.

---

## Instalação rápida (sem baixar nada antes)

Abra o **PowerShell** (aperte `Win`, digite `PowerShell`, Enter) e cole:

```powershell
irm https://raw.githubusercontent.com/BalaLove09/lol-custom-skins/main/web-install.ps1 | iex
```

Isso baixa o CS LOL Manager, o pacote de skins, instala tudo do loadout e abre o programa.

Com opções (ex.: listar as skins):

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/BalaLove09/lol-custom-skins/main/web-install.ps1))) -List
```

---

## Passo a passo para leigos

1. **Baixe o pacote**: nesta página, clique no botão verde **Code** > **Download ZIP**.
2. **Extraia** o ZIP (botão direito > *Extrair tudo...*) em qualquer lugar, por exemplo na Área de Trabalho.
3. Abra a pasta extraída e dê **dois cliques em `install.bat`**.
   - Se aparecer a tela azul "O Windows protegeu o computador", clique em **Mais informações** > **Executar assim mesmo**.
   - Se o antivírus reclamar do CS LOL Manager, é comum com programas de mod; libere se confiar.
4. O script vai:
   - baixar a versão mais nova do CS LOL Manager em `%LOCALAPPDATA%\lol-custom-skins`;
   - achar o seu League of Legends (se não achar, ele pergunta a pasta — normalmente `C:\Riot Games\League of Legends`);
   - instalar e ativar todas as skins do grupo;
   - abrir o CS LOL Manager.
   - criar o atalho **CustomSkin for LoL** na Área de Trabalho (é o CS LOL Manager).
5. No CS LOL Manager, confira se as skins estão marcadas e clique em **Run** (▶ no canto superior direito).
   - Nas próximas vezes, é só abrir pelo atalho **CustomSkin for LoL** (um duplo clique só; se aparecer o erro "Acquire lock", ele já está aberto).
6. Deixe o CS LOL Manager **aberto** e jogue normalmente. Feche-o depois de jogar, se quiser.

**Quando o grupo mudar as skins**, rode de novo o `install.bat` (se baixou o ZIP, baixe de novo) ou use `install.ps1 -Update` se clonou com git.

---

## Comandos

Na pasta do repositório, no PowerShell:

| Comando | O que faz |
|---|---|
| `.\install.bat` ou `.\install.ps1` | Instala e ativa **todo o loadout** |
| `.\install.ps1 -Skin "Ahri - Neon Fox"` | Instala e ativa só uma skin de `skins/` |
| `.\install.ps1 -List` | Lista as skins disponíveis e quais estão no loadout |
| `.\install.ps1 -Update` | `git pull` + instala as novas e **remove as que saíram do loadout** (deixa todos os PCs iguais) |
| `.\install.ps1 -NoLaunch` | Não abre o CS LOL Manager no final |

Se o PowerShell bloquear o `.ps1`, use: `powershell -ExecutionPolicy Bypass -File .\install.ps1 -List`

Mods que você instalou por conta própria no CS LOL Manager **não são apagados** pelo `-Update`; o script só mexe nas skins do grupo.

---

## Estrutura

```
lol-custom-skins/
├── install.ps1        # script principal
├── install.bat        # dois cliques
├── web-install.ps1    # usado pelo "irm | iex" (baixa o pacote e chama o install.ps1)
├── loadout.json       # skins ATIVAS do grupo
└── skins/
    └── Ahri - Neon Fox/
        ├── Ahri - Neon Fox.fantome   (ou .zip)
        └── info.json
```

`info.json`:

```json
{
  "nome": "Naruto Ezreal",
  "campeao": "Ezreal",
  "tipo": "campeao",
  "tema": "Naruto",
  "autor": "matth",
  "link": "https://runeforge.dev/mods/naruto-ezreal",
  "download": null,
  "licenca": "CC-BY-NC-ND-4.0"
}
```

- `tipo`: `campeao`, `som` ou `outro` (pets, mapa...). Só `campeao` conta para a regra de uma skin por campeão.
- `download`: URL direta do arquivo, se existir. O `install.ps1` baixa na hora e guarda em cache (`%LOCALAPPDATA%\lol-custom-skins\cache\<pasta>\`). Com `null`, o arquivo precisa estar em `skins/<pasta>/` ou no cache.

### Skins que precisam ser baixadas na mão

O RuneForge não permite download automático (o link de download é gerado na hora e bloqueia scripts). Por isso as skins do loadout vêm só com o `info.json`. Para cada uma:

1. Rode `.\install.ps1 -List`. As que estão com **(falta arquivo)** precisam ser baixadas.
2. Abra o `link` do `info.json` e clique em **Download**.
3. Coloque o `.fantome` em `skins/<pasta>/` (para subir para o grupo) **ou** em `%LOCALAPPDATA%\lol-custom-skins\cache\<pasta>\` (só no seu PC).
4. Rode o `install.bat` de novo.

Ao instalar, o script lista no final as skins que ainda faltam, com o link de cada uma.

`loadout.json`:

```json
{
  "skins": [
    { "campeao": "Ahri", "skin": "Neon Fox", "pasta": "Ahri - Neon Fox", "escolhidoPor": "Fulano" }
  ]
}
```

> **Uma skin por campeão.** O jogo só aceita um mod por campeão. Se o loadout tiver duas skins para o mesmo campeão, o script avisa e usa só a primeira.
>
> **Conflito de arquivo.** Alguns mods usam o mesmo arquivo com conteúdo diferente (o CS LOL Manager mostra `Conflicting file`). Antes de ativar, o script testa isso com a ferramenta do próprio CS LOL Manager, avisa quais mods brigam e desativa o que vem depois no `loadout.json`.

---

## Como adicionar uma skin nova

1. Baixe a skin (`.fantome` ou `.zip`) de uma fonte confiável da comunidade.
2. Crie a pasta `skins/<Campeão> - <Nome da skin>/` e coloque o arquivo dentro.
3. Crie o `info.json` nessa pasta (copie de `skins/_exemplo/info.json`) com nome, campeão, autor e link de origem — dê crédito a quem fez.
4. Adicione a skin no `loadout.json` com o seu nome em `escolhidoPor`. Confira se ninguém já escolheu skin para o mesmo campeão.
5. Teste: `.\install.ps1 -List` e depois `.\install.ps1`.
6. Faça commit e push (ou mande o arquivo para quem cuida do repositório). Avise o grupo para rodar `-Update`.

Arquivos acima de 100 MB não sobem no GitHub; nesse caso use [Git LFS](https://git-lfs.com/): `git lfs install` e `git lfs track "skins/<pasta>/*.fantome"` antes do `git add`.

Antes de subir um `.fantome`, confira a licença no `info.json`: a maioria é Creative Commons não comercial (pode compartilhar sem fins lucrativos, dando crédito ao autor). As `-ND` não permitem alterar o arquivo.

---

## Para quem usa Claude Code

Se você usa o [Claude Code](https://claude.com/claude-code), não precisa decorar nada. Basta pedir:

> instala o repositório lol-custom-skins e coloca a skin X

O Claude clona o repositório, lê o `CLAUDE.md` (que explica como tudo funciona aqui) e roda os comandos certos. Outros pedidos que funcionam:

- "lista as skins do lol-custom-skins"
- "atualiza as skins do grupo"
- "adiciona essa skin (arquivo .fantome) ao loadout no meu nome"

---

## Créditos

- [CS LOL Manager](https://github.com/LeagueToolkit/cslol-manager) — LeagueToolkit.
- Cada skin tem o autor e o link de origem no seu `info.json`.

Este projeto não é afiliado à Riot Games. League of Legends é marca registrada da Riot Games, Inc.
