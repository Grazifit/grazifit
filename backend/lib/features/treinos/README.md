# `treinos` — backend

Feature de domínio do GraziFit. Recorte, dependências e propriedade de tabela em `docs/arquitetura.md` §3; ordem e método de construção em `docs/guia-desenvolvimento.md`.

## Jornadas

F-06, F-07, F-14, F-22

## Tabelas que possui

`treino` · `treino_exercicio` · `historico_treino`

## Views lidas

`vw_aluno_medida_atual` para a data da última avaliação na seleção de alunos.

## Nota

Livre e personalizado não se separam: `ck_treino_origem` é um XOR na mesma tabela. `historico_treino` fica aqui porque **D29** amarra a confirmação de execução à geração do histórico. Treino personalizado exige vínculo **ativo** (**D16**) — nenhuma constraint garante isso — **exceto quando quem escreve é o admin** (veja *Escopo* abaixo).

> **Exceção à D16 (decisão do time, 2026-11-29).** O Admin ainda não controla vínculos, só os visualiza. Por isso ele liga **qualquer** aluno e professor a um treino personalizado (os dois só precisam existir). O professor continua sujeito à D16. Um treino do admin para um par sem vínculo não aparece para o professor, que só vê o que tem vínculo ativo.

## Rotas

| Rota | Quem | O que faz |
|---|---|---|
| `GET /treinos/livres` | todos os perfis autenticados | Lista os treinos livres (id, nome, tipo). |
| `GET /treinos/livres/{id}` | todos os perfis autenticados | Detalhe de um treino **livre**, com os exercícios. Personalizado não é achado aqui (404). |
| `GET /treinos/alunos-vinculados` | professor | Lista os alunos com vínculo ativo com o professor da sessão, com nome, ID e data da última avaliação, quando houver. |
| `POST /treinos` | admin, professor | Cria o treino com a lista de exercícios, numa transação. |
| `GET /treinos` | todos | Lista o que o perfil pode ler; filtros opcionais `id_aluno` e `origem` (`livre` ou `personalizado`); `limit`/`offset`. Cada treino traz `aluno_nome` e `professor_nome` (nulos no livre). |
| `GET /treinos/{id}` | todos, dentro do escopo | Treino com `exercicios`. |
| `PATCH /treinos/{id}` | admin, professor | Altera `nome`, `tipo` e/ou substitui `exercicios`. Só o **admin** troca `id_aluno` e `id_professor`, sempre **juntos** (o schema exige o par) e só em treino personalizado. Livre e personalizado não se convertem. |
| `DELETE /treinos/{id}` | admin, professor | Exclusão real. Com execução em `historico_treino`: 409 `REGISTRO_EM_USO`. |
| `POST /treinos/{id}/execucoes` | **aluno** | O aluno confirma que executou um treino que ele pode ler (livre ou dele). Sem corpo: o aluno vem do token e a data é a de hoje (`status` verdadeiro). Confirmar de novo no mesmo dia registra outra execução (o schema não tem unicidade). Responde 201 com `id_historico`, `id_treino`, `treino_nome`, `data_execucao`, `status`. Admin e professor: 403 (`historico_treino` não guarda quem confirmou, L7). |
| `GET /treinos/historico` | **aluno** | Execuções **do próprio aluno** nos últimos 30 dias (hoje e os 29 anteriores), da mais recente para a mais antiga; `limit`/`offset`. `total` é o da janela inteira. Admin e professor: 403 (a visão do professor sobre o histórico de um aluno ainda não existe). |

**Escopo (D16).** Admin cria e gerencia livres e personalizados; no personalizado informa `id_aluno` **e** `id_professor`, que só precisam existir (sem exigir vínculo, ver a exceção acima). Professor só cria e gerencia personalizados **dele**, de aluno com vínculo ativo; livre é só leitura. Aluno só lê os próprios e os livres.

**Exercícios.** Na escrita, cada item traz `id_exercicio` e a prescrição, que tem a forma do **tipo do exercício** (`exercicio.tipo`, migration `004`):

| Tipo do exercício | Campos obrigatórios | Campos que não podem vir |
|---|---|---|
| `musculacao` | `series`, `repeticoes`, `carga` | `duracao_minutos`, `duracao_segundos` |
| `cardio` | `duracao_minutos` | `series`, `repeticoes`, `carga`, `duracao_segundos` |
| `mobilidade` | `series`, `duracao_segundos` | `repeticoes`, `carga`, `duracao_minutos` |

Campo obrigatório ausente → `400 CAMPO_OBRIGATORIO`; campo que não é do tipo → `400 CAMPO_INVALIDO` (`campo`: `exercicios[i].<campo>`). Valores inteiros são positivos; `carga` tem de 1 a 30 caracteres. Na leitura, a resposta acrescenta `nome`, `dificuldade` e `tipo` do exercício (vêm de `exercicio`) e traz `null` no que não é do tipo. A `ordem` é a posição na lista (1, 2, 3…) e vem do servidor. `exercicios` no `PATCH` substitui a lista inteira.

## Arquivos

A partir da Fase 4, direto nesta pasta e sem subpastas: `*_table.dart` · `*_repository.dart` · `*_service.dart` · `*_controller.dart`, com o nome de domínio em pt-BR e o papel em inglês (**D67**).

## Regra de propriedade

Uma tabela, um dono. Só o repository desta feature escreve nas tabelas acima. Ler tabela ou view de outra feature é livre; escrever em tabela alheia acontece só **service → service**, e existem exatamente duas escritas assim em todo o sistema.
