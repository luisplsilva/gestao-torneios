# Sistema de Gestão de Torneios Eliminatórios

Trabalho Prático de Programação Funcional — **Fase 2: Lógica funcional e transformação de dados**

**Grupo:** PL05GR06

| Nome | Número |
|------|--------|
| Luís SIlva| al2024145446 |
| Hugo Pinheiro | al2024149658 |


## Descrição

Aplicação em Haskell para gerir **torneios eliminatórios de futebol**: as
equipas e os seus jogadores, os jogos de cada fase (oitavos, quartos,
meias-finais e final), quem avança, o campeão e as estatísticas de equipas e
de jogadores.

Num torneio eliminatório a equipa que perde sai. O número de equipas é uma
potência de 2 (2, 4, 8 ou 16), por isso cada ronda reduz as equipas para
metade. A primeira ronda é feita por **seeds**: o melhor com o pior (1 vs 8,
2 vs 7, 3 vs 6, 4 vs 5), para os favoritos só se encontrarem nas rondas finais.

**Regra de empate configurável.** Quando um jogo acaba empatado, é o
administrador do torneio que escolhe o que acontece (campo `regraEmpate` da
`Configuracao`):

| Regra | O que acontece num jogo empatado |
|-------|----------------------------------|
| `Penaltis` | avança quem ganhar nas grandes penalidades |
| `AvancaEquipaA` | avança a primeira equipa do jogo (a "da casa") |
| `AvancaMelhorSeed` | avança a equipa com menor id (melhor seed) |

## O que mudou da Fase 1 para a Fase 2

| Tema | Fase 1 | Fase 2 |
|------|--------|--------|
| Listas | recursão explícita com pattern matching | `map`, `filter`, `sum`, `any`, `foldr` e composição (`.`) |
| Recursão | em quase todas as funções | só onde é natural: fases, emparelhamentos, potências de 2, registar jogos |
| Ausência | `Maybe` em pesquisas e vencedores | `Maybe` e **`Either`** com erros explicados (`ErroTorneio`) |
| Validação | `jogoValido` devolve `Bool` | `validarJogo`, `registarJogo` e `validarTorneio` dizem **o que falhou** |
| Estatísticas | totais por equipa | rankings, médias, classificação final e resumo do torneio (`Stats.hs`) |
| Módulos | `Model`, `Domain`, `Display`, `SampleData` | acrescentam-se `Stats` e `Validation` |
| IO | `Main` com várias funções auxiliares | `Main` só escolhe dados e escreve; o resto é puro |
| Testes | 156 testes | + 129 testes (casos normais, limite e de erro) |

## O que a Fase 2 pede e onde está

| Pedido no enunciado | Onde está |
|---------------------|-----------|
| **Funcionalidades:** maioria da lógica de domínio | `Domain.hs` (regras), `Stats.hs` (estatísticas) e `Validation.hs` (regras de validação e próxima ronda) |
| **HOF:** funções de ordem superior | `Domain.hs`, `Stats.hs`: `filter`, `map`, `any`, `foldr`, `sortBy`, `mapMaybe`, `find`; e funções que recebem funções, como `rankingPor` e `melhorJogoPor` |
| **Pipelines:** `map`, `filter`, folds e composição | `jogosDaFase`, `contarVitorias`, `vencedoresDaFase`, `campeao`, `proximaRonda`, rankings em `Stats.hs` |
| **Erros:** `Maybe` e/ou `Either` | `Validation.hs` (`Either ErroTorneio`), `vencedor`, `campeao`, `melhorMarcador` (`Maybe`) |
| **Dados de teste:** normais, limite e erro | `src/SampleData.hs`, `data/*.csv`, e os casos dos testes |
| **Arquitetura:** separação lógica/IO | funções puras em `src/`; `app/Main.hs` é o único módulo com IO |
| **Documentação:** README atualizado | este ficheiro |

## Requisitos

- GHC (testado com 9.4.7)
- cabal-install (testado com 3.8)

O projeto só usa a biblioteca `base`, por isso não é preciso instalar mais nada.

## Compilar, executar e testar

Na pasta do projeto (onde está o ficheiro `gestao-torneios.cabal`):

```bash
cabal build                  # compila tudo
cabal run gestao-torneios    # executa a demonstração
cabal test                   # corre as duas suites de testes
```

Também é possível experimentar as funções no interpretador:

```bash
cabal repl
ghci> import SampleData
ghci> import Domain
ghci> import Stats
ghci> import Validation
ghci> campeao Penaltis jogosExemplo
Just 1
ghci> map nomeJogador (take 3 (rankingMarcadores equipasExemplo))
["Tiago Ramos","Ruben Costa","Joao Pereira"]
ghci> registarJogo torneioExemplo { jogosTorneio = [] } (Jogo Final 1 5 3 1 Nothing)
Left (EquipaNaoApurada 1 Final)
```

## Estrutura do projeto

```
gestao-torneios/
├── README.md
├── cabal.project
├── gestao-torneios.cabal
├── src/
│   ├── Model.hs        -- tipos de dados do domínio (e dos erros)
│   ├── Domain.hs       -- regras do domínio (funções puras)
│   ├── Stats.hs        -- estatísticas e rankings (pipelines)
│   ├── Validation.hs   -- validação de jogos e torneios com Either
│   ├── Display.hs      -- formatação de dados em texto (funções puras)
│   └── SampleData.hs   -- dados de teste (8 equipas, 7 jogos)
├── app/
│   └── Main.hs         -- demonstração (único módulo com IO)
├── test/
│   ├── Spec.hs         -- testes da Fase 1 (agora de regressão)
│   └── SpecFase2.hs    -- testes da Fase 2
└── data/
    ├── equipas.csv     -- as mesmas 8 equipas de SampleData.hs
    ├── jogadores.csv   -- os 24 jogadores
    └── jogos.csv       -- os 7 jogos
```

Os ficheiros de `data/` ainda **não são lidos** pelo programa: os dados usados
são os de `src/SampleData.hs`. Os CSV guardam os mesmos dados no formato que se
prevê ler na Fase 3.

## Modelo de dados

Definido em `src/Model.hs`:

| Tipo | Descrição |
|------|-----------|
| `IdEquipa` (`type`) | Identificador de uma equipa (`Int`). Serve também de seed. |
| `Posicao` | `GuardaRedes`, `Defesa`, `MedioCampo`, `Avancado`. |
| `Jogador` (record) | Nome, camisola, posição e estatísticas individuais: golos, assistências, cartões amarelos e vermelhos, jogos. |
| `Equipa` (record) | Id, nome, cidade e plantel (`[Jogador]`). |
| `Fase` | `OitavosFinal`, `QuartosFinal`, `MeiaFinal`, `Final`. |
| `RegraEmpate` | `Penaltis`, `AvancaEquipaA`, `AvancaMelhorSeed`. |
| `Configuracao` (record) | Regra de empate e número de equipas, escolhidos pelo administrador. |
| `Jogo` (record) | Fase, ids das equipas A e B, golos de cada uma e penalidades (`Maybe (Int, Int)`). |
| `EstatisticasEquipa` (record) | Jogos, vitórias, derrotas, golos marcados e sofridos de uma equipa. |
| `Torneio` (record) | Nome, configuração, equipas e jogos. |
| `ErroTorneio` (**novo**) | Os erros de validação: `GolosNegativos`, `EquipaInexistente`, `EquipaNaoApurada`, `FaseIncompleta`, ... |
| `ResultadoNoTorneio` (**novo**) | `Campeao`, `EliminadaEm Fase`, `EmCompeticao`, `NaoJogou`. |
| `ResumoTorneio` (**novo**, record) | Jogos, golos, média, penalidades, maior goleada, campeão e melhor marcador. |

**Relações entre entidades.** Uma `Equipa` contém uma lista de `Jogador`
(composição). Um `Jogo` não contém as equipas, apenas os seus `IdEquipa`;
assim os dados não se repetem e a equipa obtém-se com `procurarEquipaPorId`.
Um `Torneio` agrega a configuração, as equipas e os jogos. As estatísticas de
uma equipa não são guardadas: calculam-se a partir dos jogos.

## Programação funcional na Fase 2

### Funções de ordem superior, pipelines e composição

As funções sobre listas passaram de recursão explícita para pipelines, por
exemplo em `src/Domain.hs`:

```haskell
-- Fase 1 (recursão explícita)
contarVitorias _ _ [] = 0
contarVitorias r e (j : js)
  | vencedor r j == Just e = 1 + contarVitorias r e js
  | otherwise              = contarVitorias r e js

-- Fase 2 (filter, composição e length)
contarVitorias :: RegraEmpate -> IdEquipa -> [Jogo] -> Int
contarVitorias r e = length . filter ((== Just e) . vencedor r)
```

Outros exemplos: `jogosDaFase f = filter ((== f) . fase)`,
`vencedoresDaFase r f = mapMaybe (vencedor r) . jogosDaFase f` e
`proximaRonda r f = emparelhar . vencedoresDaFase r f`, que liga três funções
num pipeline. Os rankings de `src/Stats.hs` usam uma função que recebe a
medida a ordenar:

```haskell
rankingPor :: (Jogador -> Int) -> [Equipa] -> [Jogador]
rankingPor medida = sortBy (comparing (Down . medida)) . concatMap plantel

rankingMarcadores = rankingPor golosJogador
rankingAssistentes = rankingPor assistenciasJogador
```

`melhorMarcador` e `melhorMarcadorTorneio` usam `foldr`.

### Onde se manteve a recursão

Onde a recursão é a solução natural: `fasesDesde` (percorre as fases),
`emparelhar` e `emparelharSeeds` (a primeira ronda), `potenciaDeDois` e
`numeroDeRondas` (dividir por 2), e `registarTodos`, `primeiroErro` e
`procurarFaseAJogar` em `Validation.hs`.

### Tratamento de erros com Maybe e Either

- **`Maybe`** quando "não existir" não é um erro: `vencedor` (um empate sem
  forma de decidir), `campeao` (a final ainda não foi jogada),
  `mediaGolosPorJogo` (sem jogos), `melhorMarcador` (plantel vazio).
- **`Either ErroTorneio`** quando é preciso saber **o que falhou**:

| Função | O que faz |
|--------|-----------|
| `validarJogo` | verifica um jogo (golos, equipas, penalidades, fase, apuramento, jogos repetidos) e devolve o primeiro erro |
| `registarJogo` | valida e acrescenta o jogo ao torneio |
| `registarTodos` | regista uma lista de jogos e pára no primeiro erro |
| `validarTorneio` | verifica a configuração, o número de equipas e todos os jogos |
| `proximaRondaPorJogar` | devolve a próxima fase e os jogos a fazer, ou um erro (`FaseIncompleta`, `TorneioTerminado`) |
| `procurarEquipaE` | converte um `Maybe` num `Either` com `EquipaInexistente` |

Exemplo: um jogo só é válido se as equipas se tiverem apurado. Numa meia-final,
só podem jogar as equipas que venceram os quartos de final; caso contrário,
`validarJogo` devolve `Left (EquipaNaoApurada equipa MeiaFinal)`. A regra de
empate também conta: com `AvancaEquipaA`, o torneio de exemplo deixa de ser
válido, porque a final 1-5 passa a ter a equipa errada.

## Funções principais

| Módulo | Funções |
|--------|---------|
| `Domain` | `jogosDaFase`, `jogosDaEquipa`, `contarJogos`, `contarVitorias`, `contarDerrotas`, `foiEliminada`, `vencedor`, `perdedor`, `vencedoresDaFase`, `campeao`, `estatisticasEquipa`, `tabelaEstatisticas`, `primeiraRonda`, `proximaRonda`, `procurarJogador`, `melhorMarcador`, ... |
| `Stats` | `rankingMarcadores`, `rankingAssistentes`, `rankingDisciplina`, `golosPorFase`, `mediaGolosPorJogo`, `jogosAPenaltis`, `jogoComMaisGolos`, `maiorGoleada`, `equipasInvictas`, `faseAlcancada`, `resultadoNoTorneio`, `classificacaoFinal`, `resumoTorneio` |
| `Validation` | `validarJogo`, `registarJogo`, `registarTodos`, `validarTorneio`, `proximaRondaPorJogar`, `procurarEquipaE` |
| `Display` | `mostrarJogo`, `mostrarEstatisticas`, `mostrarRanking`, `mostrarResultado`, `formatarMedia`, `descreverErro` |

## Dados de teste

Em `src/SampleData.hs`: um torneio de exemplo com 8 equipas (`Aguias FC`,
`Dragoes FC`, `Leoes FC`, `Falcoes FC`, `Lobos FC`, `Tubaroes FC`, `Touros FC`
e `Corvos FC`), 3 jogadores por equipa e 7 jogos. Os golos dos jogadores de
cada equipa somam os golos que a equipa marcou nos jogos.

| Fase | Jogos | Quem avança |
|------|-------|-------------|
| Quartos de final | 1-8: 3-0 · 2-7: 1-1 (penaltis 4-3) · 3-6: 2-1 · 4-5: 0-2 | 1, 2, 3, 5 |
| Meias-finais | 1-2: 2-0 · 3-5: 1-1 (penaltis 3-4) | 1, 5 |
| Final | 1-5: 3-1 | **campeão: Aguias FC (1)** |

Para os casos limite e de erro, os testes constroem outros torneios a partir
deste (sem jogos, só com os quartos, só com um jogo, com 4 ou 2 equipas, com
outra regra de empate ou com uma configuração inválida) e jogos inválidos.

## Testes

`cabal test` corre duas suites, ambas só com a biblioteca `base`:

- `test/Spec.hs`: os 156 testes da Fase 1. Depois de reescrever o `Domain` com
  funções de ordem superior, continuam todos a passar, o que mostra que o
  comportamento se manteve.
- `test/SpecFase2.hs`: 129 testes novos, com **casos normais** (jogos e
  torneios válidos, rankings, classificação), **casos limite** (listas vazias,
  empates nos rankings, torneios de 2 e 4 equipas, fases incompletas, regras de
  empate diferentes) e **situações de erro** (um teste para cada `ErroTorneio`
  e para a ordem em que as verificações são feitas).

## Próxima fase (previsão)

- **Fase 3:** leitura e escrita de ficheiros (os CSV de `data/`), parsing com
  tratamento de erros, menu no terminal, relatórios e apresentação final.

## Trabalho em grupo (Git)

O repositório está no GitHub e todos os elementos contribuem com commits.
Fluxo de trabalho: `git pull` antes de começar, depois `git add .`,
`git commit -m "..."` e `git push`.
