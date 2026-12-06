-- |
-- Módulo      : Stats
-- Descrição   : Estatísticas do torneio, feitas com pipelines de funções
--               de ordem superior (@map@, @filter@, @foldr@, @sortBy@) e
--               composição de funções.
--
-- Todas as funções são puras. Quando um resultado pode não existir
-- (por exemplo, a média de golos sem jogos) devolve-se 'Maybe'.
module Stats
  ( -- * Rankings de jogadores
    rankingMarcadores
  , rankingAssistentes
  , rankingDisciplina
    -- * Estatísticas dos jogos
  , golosPorFase
  , mediaGolosPorJogo
  , jogosAPenaltis
  , jogoComMaisGolos
  , maiorGoleada
    -- * Estatísticas das equipas
  , equipasInvictas
  , faseAlcancada
  , resultadoNoTorneio
  , classificacaoFinal
    -- * Resumo
  , resumoTorneio
  ) where

import Data.List (sortBy)
import Data.Ord (Down (..), comparing)

import Domain
import Model

-- ---------------------------------------------------------------------------
-- Rankings de jogadores
-- ---------------------------------------------------------------------------

-- | Todos os jogadores de todas as equipas, ordenados do maior para o menor
-- valor de uma medida. A ordenação é estável: em caso de empate mantém-se a
-- ordem original (equipas e plantéis).
rankingPor :: (Jogador -> Int) -> [Equipa] -> [Jogador]
rankingPor medida = sortBy (comparing (Down . medida)) . concatMap plantel

-- | Ranking de marcadores (golos).
rankingMarcadores :: [Equipa] -> [Jogador]
rankingMarcadores = rankingPor golosJogador

-- | Ranking de assistentes (assistências).
rankingAssistentes :: [Equipa] -> [Jogador]
rankingAssistentes = rankingPor assistenciasJogador

-- | Ranking de disciplina (cartões amarelos mais vermelhos): quem tem
-- mais cartões fica primeiro.
rankingDisciplina :: [Equipa] -> [Jogador]
rankingDisciplina = rankingPor (\j -> amarelosJogador j + vermelhosJogador j)

-- ---------------------------------------------------------------------------
-- Estatísticas dos jogos
-- ---------------------------------------------------------------------------

-- | Golos marcados em cada fase (só as fases que já têm jogos).
golosPorFase :: [Jogo] -> [(Fase, Int)]
golosPorFase js = map golosDaFase (filter temJogos todasAsFases)
  where
    temJogos f     = not (null (jogosDaFase f js))
    golosDaFase f  = (f, totalGolos (jogosDaFase f js))

-- | Média de golos por jogo. 'Nothing' se não houver jogos.
mediaGolosPorJogo :: [Jogo] -> Maybe Double
mediaGolosPorJogo [] = Nothing
mediaGolosPorJogo js = Just (fromIntegral (totalGolos js) / fromIntegral (length js))

-- | Quantos jogos foram decididos (ou tiveram) grandes penalidades.
jogosAPenaltis :: [Jogo] -> Int
jogosAPenaltis = length . filter foiAPenaltis

-- | O jogo com maior valor de uma medida; em caso de empate fica
-- o primeiro da lista. 'Nothing' se a lista estiver vazia.
melhorJogoPor :: (Jogo -> Int) -> [Jogo] -> Maybe Jogo
melhorJogoPor medida = foldr escolher Nothing
  where
    escolher j Nothing = Just j
    escolher j (Just m)
      | medida m > medida j = Just m
      | otherwise           = Just j

-- | O jogo com mais golos.
jogoComMaisGolos :: [Jogo] -> Maybe Jogo
jogoComMaisGolos = melhorJogoPor golosDoJogo

-- | O jogo com maior diferença de golos.
maiorGoleada :: [Jogo] -> Maybe Jogo
maiorGoleada = melhorJogoPor (\j -> abs (golosA j - golosB j))

-- ---------------------------------------------------------------------------
-- Estatísticas das equipas
-- ---------------------------------------------------------------------------

-- | Equipas que já jogaram e ainda não perderam nenhum jogo.
equipasInvictas :: RegraEmpate -> [Equipa] -> [Jogo] -> [IdEquipa]
equipasInvictas r es js = filter invicta (idsDasEquipas es)
  where
    invicta e = contarJogos e js > 0 && contarDerrotas r e js == 0

-- | A fase mais avançada em que uma equipa jogou ('Nothing' se não jogou).
faseAlcancada :: IdEquipa -> [Jogo] -> Maybe Fase
faseAlcancada e = foldr maisAvancada Nothing . map fase . jogosDaEquipa e
  where
    maisAvancada f Nothing = Just f
    maisAvancada f (Just g)
      | ordemFase f >= ordemFase g = Just f
      | otherwise                  = Just g

-- | Como está (ou terminou) a participação de uma equipa no torneio.
resultadoNoTorneio :: RegraEmpate -> [Jogo] -> IdEquipa -> ResultadoNoTorneio
resultadoNoTorneio r js e
  | campeao r js == Just e = Campeao
  | otherwise =
      case faseAlcancada e js of
        Nothing -> NaoJogou
        Just f
          | foiEliminada r e js -> EliminadaEm f
          | otherwise           -> EmCompeticao

-- | Número usado para ordenar os resultados: o campeão primeiro, depois quem
-- ainda está em prova, depois os eliminados (os que foram mais longe primeiro).
ordemResultado :: ResultadoNoTorneio -> Int
ordemResultado Campeao         = 0
ordemResultado EmCompeticao    = 1
ordemResultado (EliminadaEm f) = 6 - ordemFase f
ordemResultado NaoJogou        = 9

-- | Classificação final do torneio: cada equipa com o seu resultado, da que
-- foi mais longe para a que foi menos longe. Em caso de empate mantém-se a
-- ordem das equipas.
classificacaoFinal :: RegraEmpate -> [Equipa] -> [Jogo] -> [(IdEquipa, ResultadoNoTorneio)]
classificacaoFinal r es js =
  sortBy (comparing (ordemResultado . snd))
         (map (\i -> (i, resultadoNoTorneio r js i)) (idsDasEquipas es))

-- ---------------------------------------------------------------------------
-- Resumo
-- ---------------------------------------------------------------------------

-- | Resumo estatístico de um torneio.
resumoTorneio :: Torneio -> ResumoTorneio
resumoTorneio t = ResumoTorneio
  { rtJogos          = length js
  , rtGolos          = totalGolos js
  , rtMediaGolos     = mediaGolosPorJogo js
  , rtJogosAPenaltis = jogosAPenaltis js
  , rtMaiorGoleada   = maiorGoleada js
  , rtCampeao        = campeao r js
  , rtMelhorMarcador = melhorMarcadorTorneio (equipasTorneio t)
  }
  where
    js = jogosTorneio t
    r  = regraEmpate (configuracao t)
