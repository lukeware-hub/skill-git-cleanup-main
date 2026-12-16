# skill-git-cleanup-main

[English](README.md) | Português

Um plugin do Claude Code com uma skill, `git-cleanup-main`: ela limpa o seu repositório git **local** até sobrar só
uma branch `main` atualizada, sem perder nenhum trabalho.

Tudo o que não está na `main` (branches, worktrees, arquivos não commitados, stashes, tags) é antes **salvo como uma
branch no remoto**, com a sua aprovação, e só depois removido do local. Branches do remoto nunca são apagadas.

## Sumário

- [Como funciona](#como-funciona)
- [O que você tem no fim](#o-que-você-tem-no-fim)
- [Requisitos](#requisitos)
- [Instalação](#instalação)
- [Como usar](#como-usar)
- [Regras que a skill segue](#regras-que-a-skill-segue)
- [Atualizar e desinstalar](#atualizar-e-desinstalar)
- [Nome antigo: git-cleanup-main](#nome-antigo-git-cleanup-main)
- [Limites](#limites)
- [Privacidade e segurança](#privacidade-e-segurança)
- [Desenvolver e testar](#desenvolver-e-testar)
- [Licença](#licença)

## Como funciona

1. **Inventário (só leitura).** `scripts/inventory.sh` busca o `origin`, descobre a branch padrão e classifica cada
   branch, worktree, stash e tag como já está na `main`, já está no remoto, ou precisa de decisão. Você vê uma
   tabela curta antes de qualquer mudança.
2. **Uma decisão por item.** Salvar no remoto e limpar (recomendado), descartar ou manter. Você escolhe o nome de
   cada backup (um nome é sugerido). Cada push é conferido com `git ls-remote` antes de a cópia local sair.
3. **Junção opcional.** Dois ou mais itens salvos podem ser juntados numa branch do remoto, num worktree
   temporário que depois é removido.
4. **Limpeza local.** Remove os outros worktrees, troca para a `main`, atualiza ela pelo `origin/main`
   (fast-forward, ou `git reset --keep` depois de salvar os commits locais dela), apaga branches locais, tags
   locais e stashes, e roda `git gc`. Também oferece parar de buscar tags nesse repositório, para que elas não
   voltem no próximo `git fetch`.
5. **Resumo.** O que foi salvo e onde, o que foi juntado, o que foi apagado, o que foi descartado com a sua
   aprovação e o que ficou pendente.

Toda pergunta é de múltipla escolha. A primeira opção é a recomendada, com o motivo em palavras simples.

Como cada tipo de trabalho é salvo:

| Trabalho | Salvo como |
| --- | --- |
| Branch local, ou commits locais na `main` | A branch enviada com o nome do backup |
| Branch já enviada com os mesmos commits | Nada novo: a branch do remoto já é o backup |
| Branch com commits que a do remoto não tem | Enviada para a sua própria branch do remoto, ou com um novo nome de backup |
| Worktree solto (detached) com commits | Aquele commit enviado com o nome do backup |
| Worktree com arquivos não commitados ou novos | Uma nova branch de backup com um commit com esses arquivos; a sua branch não muda |
| Stash | Refeito como um commit normal (com os arquivos novos) e enviado com o nome do backup |
| Tag local | Enviada ao remoto (uma tag diferente da do remoto vai com um novo nome) |

Ela reconhece trabalho que chegou à `main` por squash merge ou cherry-pick, então essas branches são apagadas sem
perguntas.

## O que você tem no fim

- Repositório local: só a `main`, igual ao `origin/main`. Sem outras branches locais, sem tags locais, sem worktrees
  extras, sem stashes.
- Todo trabalho que não estava na `main` fica numa branch do remoto (por padrão `backup/<branch>-<AAAAMMDD>`; você
  escolhe o nome).
- Se você quiser, todas essas partes juntas numa branch do remoto (por exemplo `backup/uniao-20261201`), com os
  conflitos resolvidos e explicados.
- Um resumo curto em palavras simples, como este (o texto do resumo sai no idioma da sua sessão):

```
Final state
  Local repository has only `main`, equal to origin/main (6b0bccb).

Saved on the remote
  feat-x            -> backup/feat-x-20261201
  worktree wt-dirty -> backup/wip-20261201 (2 uncommitted files)
  feature-pushed    -> already on origin/feature-pushed (no copy needed)

Joined branch
  backup/uniao-20261201 = feat-x + feat-y, 1 conflict in app.txt solved, tests: not run

Deleted locally
  6 branches, 3 worktrees, 2 tags, 1 stash

Pending
  nothing

Safety net: deleted local commits stay in the local reflog for about 90 days.
```

## Requisitos

| Precisa de | Para quê |
| --- | --- |
| [Claude Code](https://docs.claude.com/en/docs/claude-code) | roda a skill |
| Git 2.38 ou mais novo (`git --version`) | a skill usa `git merge-tree --write-tree` para achar squash merges |
| Bash (Git Bash no Windows, qualquer shell no macOS e Linux) | roda o `scripts/inventory.sh` |
| Um remoto chamado `origin` onde você possa fazer push | os backups são enviados para lá |
| GitHub CLI `gh` (opcional) | confere a sua permissão de push em repositórios do GitHub |

## Instalação

**Opção A: dentro do Claude Code** (digite na caixa de mensagem):

```
/plugin marketplace add lukeware-hub/skill-git-cleanup-main
/plugin install skill-git-cleanup-main@skill-git-cleanup-main
```

**Opção B: pelo terminal:**

```
claude plugin marketplace add lukeware-hub/skill-git-cleanup-main
claude plugin install skill-git-cleanup-main@skill-git-cleanup-main
```

**Opção C: peça ao Claude.** Diga: "instala o plugin skill-git-cleanup-main do marketplace
lukeware-hub/skill-git-cleanup-main". O Claude roda os comandos da opção B.

Depois **abra uma sessão nova do Claude Code** (ou reinicie o app) para a skill carregar. Para conferir, rode
`claude plugin list`: deve aparecer `skill-git-cleanup-main@skill-git-cleanup-main`, ativo.

Se você tinha uma cópia manual antiga da skill em `~/.claude/skills/git-cleanup-main`, apague essa pasta para a skill
não carregar duas vezes. Ela pode ter regras mais antigas.

## Como usar

Dentro de um repositório, peça com as suas palavras, ou digite o comando. O comando é
`/skill-git-cleanup-main:git-cleanup-main`.

| você pede | você recebe |
| --- | --- |
| "limpa o repositório, deixa só a main" | o inventário, uma decisão por item e um repositório só com a `main` |
| "clean up my local branches and worktrees" | o mesmo fluxo |
| "delete merged branches and sync main" | branches já juntadas apagadas e a `main` atualizada pelo `origin/main` |

A skill fala o idioma da sua sessão.

## Regras que a skill segue

1. Limpar é limpar o ambiente local inteiro (branches, tags, worktrees, stashes) e deixar só uma `main`
   atualizada.
2. Antes de apagar qualquer coisa, ela confere cada branch, worktree, stash e tag. Para cada um com trabalho que não
   está na `main`, pergunta se salva numa branch de backup no remoto e limpa, se descarta ou se mantém.
3. Quando dois ou mais itens salvos têm código, ela avisa ("notei que há mudanças na branch X e na branch Y que não
   estão na main") e pergunta se junta numa branch do remoto. Se sim, faz o merge, resolve os conflitos (pergunta
   quando a resposta certa não é clara) e pergunta antes de rodar qualquer teste.
4. Quando tudo está seguro, apaga todas as branches locais e mantém no remoto só o que você pediu. Branches e tags do
   remoto nunca são apagadas.
5. Estado final: git local limpo, só com a `main`; todo backup e a branch juntada ficam no remoto, não no local.
6. No fim mostra um resumo curto e simples do que fez.

## Atualizar e desinstalar

Atualizar (depois abra uma sessão nova):

```
claude plugin marketplace update skill-git-cleanup-main
claude plugin update skill-git-cleanup-main@skill-git-cleanup-main
```

Desinstalar:

```
claude plugin uninstall skill-git-cleanup-main@skill-git-cleanup-main
claude plugin marketplace remove skill-git-cleanup-main
```

## Nome antigo: git-cleanup-main

Até a versão 1.0.1 este plugin se chamava `git-cleanup-main`. Se você instalou com esse nome, tire a instalação
antiga e instale de novo com os comandos acima:

```
claude plugin uninstall git-cleanup-main@git-cleanup-main
claude plugin marketplace remove git-cleanup-main
```

A skill é a mesma; só o nome do plugin mudou, então agora ela aparece como
`skill-git-cleanup-main:git-cleanup-main`.

## Limites

- Ela trabalha no repositório da pasta atual, e só no lado local. Nunca apaga branches nem tags do remoto.
- Sem permissão de push no `origin`, nada que precise de backup é apagado.
- Se a branch padrão não for `main`, a skill avisa e usa essa branch no lugar.
- Se algo não puder ser salvo (o push falhou), fica no local e é avisado; o estado final então não é "só a main".

As [notas de release](https://github.com/lukeware-hub/skill-git-cleanup-main/releases) dizem o que mudou em cada
versão.

## Privacidade e segurança

- Nada de `git push --force`, `git reset --hard` nem `git clean -fdx`.
- Um item local só é apagado depois que o trabalho dele está na `main`, ou que o backup foi confirmado no remoto com
  `git ls-remote`, ou que você aprovou descartar pelo nome.
- Arquivos ignorados, como `.env`, nunca são enviados. A skill lista e pergunta antes de apagar junto com o
  worktree.
- Nada é enviado para outro lugar além das branches de backup que você aprovar, enviadas ao seu próprio `origin`.

## Desenvolver e testar

`tests/make-sandbox.sh` monta um repositório descartável com todos os casos acima (squash merge, stash com arquivos
novos, worktree sujo com `.env`, branches em conflito, `main` à frente do remoto, tags locais):

```bash
bash tests/make-sandbox.sh /tmp/git-cleanup-sandbox
bash skills/git-cleanup-main/scripts/inventory.sh /tmp/git-cleanup-sandbox/work
claude plugin validate .
```

Depois abra o Claude Code em `/tmp/git-cleanup-sandbox/work` e rode `/git-cleanup-main`.

## Licença

[MIT](LICENSE)
