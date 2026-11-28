# lol-custom-skins — instruções para o Claude Code

Pacote compartilhado de skins customizadas (feitas pela comunidade, não oficiais) do League of Legends para um grupo de amigos, instaladas via CS LOL Manager (https://github.com/LeagueToolkit/cslol-manager). Só Windows. Responder ao usuário em português.

## Estrutura
- `install.ps1` — script principal (UTF-8 **com BOM**, senão o PowerShell 5.1 quebra os acentos). `install.bat` — chama o `.ps1` com `ExecutionPolicy Bypass`.
- `web-install.ps1` — entrada do `irm | iex`; deve ficar **só ASCII** (BOM quebra o `iex`). Baixa/atualiza o repo em `%LOCALAPPDATA%\lol-custom-skins\repo` e roda o `install.ps1` de lá.
- `loadout.json` — lista das skins ATIVAS do grupo: `{ "skins": [ { "campeao", "skin", "pasta", "tema", "escolhidoPor" } ] }`. `pasta` = nome exato da subpasta em `skins/`.
- `skins/<Campeão> - <Skin>/` — `info.json` (`nome`, `campeao`, `tipo`, `tema`, `autor`, `link`, `download`, `licenca`, `runeforge{modId,releaseId,versao}`) e, opcionalmente, o `.fantome`/`.zip`. Pastas começando com `_` (ex.: `_exemplo`) são ignoradas.
- `tipo`: `campeao` | `som` | `outro`. Só `campeao` entra na regra de um mod por campeão (`campeao` fica `null` nos outros).
- Ordem de busca do arquivo: `skins/<pasta>/*.fantome|zip` > cache `%LOCALAPPDATA%\lol-custom-skins\cache\<pasta>\` > baixar de `download` (salva no cache). Sem nenhum, a skin é pulada e listada no fim como "baixe na mão".
- Git LFS: `.fantome` > 100 MB vai para o LFS (`git lfs track "skins/<pasta>/*.fantome"`, que grava no `.gitattributes`). Se o PC não tiver git-lfs (ou baixou ZIP), o arquivo vem como ponteiro de texto; o `install.ps1` detecta e baixa o arquivo real de `media.githubusercontent.com` para o cache.
- RuneForge: o download real é `POST /api/mods/{modId}/releases/{releaseId}/download-link`, que responde 403 para scripts. Não tentar contornar (headers falsos, cookies etc.). Pedir para o usuário baixar no navegador.
- `loadout.json` → cada entrada tem `campeao`, `skin`, `pasta`, `tema` (Naruto, Dragon Ball, Pokémon, Minecraft, Avulsa), `escolhidoPor`.
- No PC: CS LOL Manager em `%LOCALAPPDATA%\lol-custom-skins\cslol-manager`; mods extraídos em `...\cslol-manager\installed\<pasta>`; perfil ativo em `...\profiles\<perfil>.profile` (um mod por linha) e `current.profile`; caminho do jogo em `config.ini` (`[General] leaguePath=.../League of Legends/Game`). `%LOCALAPPDATA%\lol-custom-skins\managed.json` = mods que o script gerencia (os do usuário fora dessa lista não são tocados).

## Comandos (rodar na raiz do repositório)
- Instalar todo o loadout: `powershell -ExecutionPolicy Bypass -File .\install.ps1`
- Instalar uma skin: `powershell -ExecutionPolicy Bypass -File .\install.ps1 -Skin "<pasta ou nome>"`
- Listar: `powershell -ExecutionPolicy Bypass -File .\install.ps1 -List`
- Atualizar (git pull + sincroniza, removendo o que saiu do loadout): `... -Update`
- `-NoLaunch` evita abrir o CS LOL Manager no final (útil para testes).
- Sem clone: `irm https://raw.githubusercontent.com/BalaLove09/lol-custom-skins/main/web-install.ps1 | iex` (baixa o repo em `%LOCALAPPDATA%\lol-custom-skins\repo`).

## Pedido "instala o repositório lol-custom-skins e coloca a skin X"
1. Se não houver clone: `git clone https://github.com/BalaLove09/lol-custom-skins.git` e entrar na pasta (ou usar o `irm | iex`).
2. Rodar `-List` e achar X. Se X estiver em `skins/`, rodar `-Skin "X"`. Se o usuário quiser que todo o grupo tenha X, seguir "Adicionar skin" abaixo.
3. Se X não existir no repositório, pedir ao usuário o arquivo `.fantome`/`.zip` (ou link). Não baixar mods de sites desconhecidos sem o usuário confirmar a fonte.

## Adicionar skin ao grupo
1. Criar `skins/<Campeão> - <Skin>/` com o arquivo `.fantome`/`.zip` e o `info.json`.
2. Adicionar a entrada em `loadout.json`. Se já houver skin do mesmo campeão, avisar: o jogo só aceita um mod por campeão — perguntar qual fica.
3. Rodar `-List` para validar, depois `install.ps1` para testar.
4. Commit e push só com confirmação do usuário. Arquivos > 100 MB não sobem no GitHub (sugerir Git LFS).

## Conflitos de arquivo
- Além de "um mod por campeão", dois mods não podem ter o mesmo arquivo (path hash) com conteúdo diferente: o CS LOL Manager dá `Conflicting file: 0x...`. Arquivo idêntico não conflita.
- O `install.ps1` (`Test-ModConflicts`) roda `cslol-tools\mod-tools.exe mkoverlay` antes de ativar; em conflito, avisa o par e o arquivo (nome via `cslol-tools\hashes.game.txt`) e desativa o mod que vem depois no `loadout.json`. Repete até passar.
- Não editar `.fantome` com licença `-ND` (não pode redistribuir alterado). Se editar outro, registrar em `info.json` no campo `modificado`.
- Conflitos conhecidos (assets reais, remover quebra uma das skins): Nasus×Sion (24 arquivos), Riven×Zaahen (9, `riven/skins/skin23`), Kennen×Viego (2, texturas do Kennen), Swain×Ambessa (1, `shared/particles/defaultfalloff.dds`).

## Atalho
- `install.ps1` (`New-DesktopShortcut`) cria/corrige `CustomSkin for LoL.lnk` na Área de Trabalho (`[Environment]::GetFolderPath('Desktop')`) apontando para `cslol-manager.exe`. "CustomSkin for LoL" é o título da janela do CS LOL Manager.
- Erro "Acquire lock" = já existe outra instância aberta (lockfile em `cslol-manager\`). Fechar a duplicada.

## Vanguard (nov/2026)
- Atualização do Vanguard 1.19.3.22/23 bloqueia a injeção da `cslol-dll.dll` (alerta "software is interrupting the game regularly"). Sem correção oficial em 27/11/2026: https://github.com/orgs/LeagueToolkit/discussions/1101
- Nunca esconder, renomear ou contornar a DLL ou o Vanguard. Recomendar parar de usar até haver correção oficial. Conferir a discussão e as releases antes de dizer que voltou a funcionar.

## Regras
- Nunca editar arquivos dentro de `cslol-manager/` além de `installed/`, `profiles/`, `current.profile` e `leaguePath` no `config.ini`.
- O CS LOL Manager precisa estar fechado ao mudar perfil (o script fecha sozinho).
- Sempre lembrar o usuário de clicar em "Run" no CS LOL Manager antes da partida.
- Skins customizadas não são suportadas pela Riot; não prometer que é livre de risco.
