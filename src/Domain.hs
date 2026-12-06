-- |
-- Módulo      : Domain
-- Descrição   : Regras do domínio (funções puras) de um torneio eliminatório.
--
-- Todas as funções deste módulo são puras (não fazem IO).
--
-- Evolução da Fase 1 para a Fase 2: as funções sobre listas, que na Fase 1
-- eram definidas por recursão explícita, foram reescritas com funções de
-- ordem superior (@map@, @filter@, @sum@, @any@, @foldr@, ...) e composição
-- de funções (@.@). A recursão manteve-se onde é a solução natural
-- (fases, emparelhamentos, potências de 2).
module Domain
  ( -- * Fases e configuração
    equipasNaFase
  , proximaFase
  , faseAnterior
  , ordemFase
  , todasAsFases
  , fasesDesde
  , faseInicial
  , potenciaDeDois
  , numeroDeRondas
  , configuracaoValida
    -- * Um jogo
  , participa
  , golosMarcadosNoJogo
  , golosSofridosNoJogo
  , golosDoJogo
  , foiAPenaltis
  , vencedor
  , perdedor
  , jogoValido
    -- * Listas de jogos
  , jogosDaFase
  , jogosDaEquipa
  , jogosValidos
  , contarJogos
  , totalGolos
  , golosMarcadosEquipa
  , golosSofridosEquipa
  , contarVitorias
  , contarDerrotas
  , foiEliminada
  , vencedoresDaFase
  , campeao
    -- * Estatísticas de equipa
  , estatisticasEquipa
  , tabelaEstatisticas
    -- * Emparelhamentos (chaveamento)
  , emparelhar
  , emparelharSeeds
  , idsDasEquipas
  , primeiraRonda
  , proximaRonda
    -- * Pesquisa
  , procurarEquipaPorId
  , procurarEquipaPorNome
  , nomeDaEquipa
  , procurarJogador
    -- * Estatísticas individuais
  , golosPlantel
  , assistenciasPlantel
  , cartoesPlantel
  , golosEquipa
  , contarPorPosicao
  , melhorMarcador
  , melhorMarcadorTorneio
  ) where

import Data.List (find)
import Data.Maybe (isJust, listToMaybe, mapMaybe)

import Model

-- ---------------------------------------------------------------------------
-- Fases e configuração
-- ---------------------------------------------------------------------------

-- | Número de equipas que jogam numa fase.
equipasNaFase :: Fase -> Int
equipasNaFase OitavosFinal = 16
equipasNaFase QuartosFinal = 8
equipasNaFase MeiaFinal    = 4
equipasNaFase Final        = 2

-- | A fase que vem a seguir (a final não tem fase seguinte).
proximaFase :: Fase -> Maybe Fase
proximaFase OitavosFinal = Just QuartosFinal
proximaFase QuartosFinal = Just MeiaFinal
proximaFase MeiaFinal    = Just Final
proximaFase Final        = Nothing

-- | A fase que vem antes (os oitavos de final não têm fase anterior).
faseAnterior :: Fase -> Maybe Fase
faseAnterior OitavosFinal = Nothing
faseAnterior QuartosFinal = Just OitavosFinal
faseAnterior MeiaFinal    = Just QuartosFinal
faseAnterior Final        = Just MeiaFinal

-- | Posição de uma fase no torneio (1 = primeira ... 4 = final). Serve para
-- comparar fases.
ordemFase :: Fase -> Int
ordemFase OitavosFinal = 1
ordemFase QuartosFinal = 2
ordemFase MeiaFinal    = 3
ordemFase Final        = 4

-- | Todas as fases possíveis, por ordem.
todasAsFases :: [Fase]
todasAsFases = fasesDesde OitavosFinal

-- | Todas as fases, desde uma fase até à final.
--
-- >>> fasesDesde QuartosFinal
-- [QuartosFinal,MeiaFinal,Final]
fasesDesde :: Fase -> [Fase]
fasesDesde f =
  case proximaFase f of
    Nothing -> [f]
    Just p  -> f : fasesDesde p

-- | Fase em que um torneio começa, conforme o número de equipas.
faseInicial :: Int -> Maybe Fase
faseInicial 16 = Just OitavosFinal
faseInicial 8  = Just QuartosFinal
faseInicial 4  = Just MeiaFinal
faseInicial 2  = Just Final
faseInicial _  = Nothing

-- | Indica se um número é uma potência de 2 (1, 2, 4, 8, 16, ...).
-- Num torneio eliminatório o número de equipas tem de ser uma potência de 2,
-- para que cada ronda reduza as equipas exatamente para metade.
potenciaDeDois :: Int -> Bool
potenciaDeDois n
  | n < 1     = False
  | n == 1    = True
  | odd n     = False
  | otherwise = potenciaDeDois (n `div` 2)

-- | Número de rondas de um torneio com @n@ equipas (8 equipas -> 3 rondas).
numeroDeRondas :: Int -> Int
numeroDeRondas n
  | n <= 1    = 0
  | otherwise = 1 + numeroDeRondas (n `div` 2)

-- | Uma configuração é válida se o número de equipas for uma potência de 2
-- entre 2 e 16.
configuracaoValida :: Configuracao -> Bool
configuracaoValida c =
  potenciaDeDois (numeroEquipas c)
    && numeroEquipas c >= 2
    && numeroEquipas c <= 16

-- ---------------------------------------------------------------------------
-- Um jogo
-- ---------------------------------------------------------------------------

-- | Indica se uma equipa participa num jogo.
participa :: IdEquipa -> Jogo -> Bool
participa e jogo = e == equipaA jogo || e == equipaB jogo

-- | Golos marcados por uma equipa num jogo (0 se não participou).
golosMarcadosNoJogo :: IdEquipa -> Jogo -> Int
golosMarcadosNoJogo e jogo
  | e == equipaA jogo = golosA jogo
  | e == equipaB jogo = golosB jogo
  | otherwise         = 0

-- | Golos sofridos por uma equipa num jogo (0 se não participou).
golosSofridosNoJogo :: IdEquipa -> Jogo -> Int
golosSofridosNoJogo e jogo
  | e == equipaA jogo = golosB jogo
  | e == equipaB jogo = golosA jogo
  | otherwise         = 0

-- | Total de golos (das duas equipas) num jogo, sem contar penalidades.
golosDoJogo :: Jogo -> Int
golosDoJogo jogo = golosA jogo + golosB jogo

-- | Indica se um jogo teve grandes penalidades registadas.
foiAPenaltis :: Jogo -> Bool
foiAPenaltis = isJust . penaltis

-- | A equipa que passa à ronda seguinte. Se houver empate, a decisão depende
-- da regra escolhida pelo administrador. Devolve 'Nothing' quando não é
-- possível decidir (por exemplo, empate com a regra 'Penaltis' mas sem
-- penalidades registadas, ou penalidades empatadas).
vencedor :: RegraEmpate -> Jogo -> Maybe IdEquipa
vencedor regra jogo
  | golosA jogo > golosB jogo = Just (equipaA jogo)
  | golosA jogo < golosB jogo = Just (equipaB jogo)
  | otherwise                 = desempatar regra jogo

-- | Auxiliar de 'vencedor': decide um jogo empatado.
desempatar :: RegraEmpate -> Jogo -> Maybe IdEquipa
desempatar Penaltis jogo =
  case penaltis jogo of
    Nothing -> Nothing
    Just (pa, pb)
      | pa > pb   -> Just (equipaA jogo)
      | pb > pa   -> Just (equipaB jogo)
      | otherwise -> Nothing
desempatar AvancaEquipaA jogo    = Just (equipaA jogo)
desempatar AvancaMelhorSeed jogo = Just (min (equipaA jogo) (equipaB jogo))

-- | A equipa que fica eliminada num jogo.
perdedor :: RegraEmpate -> Jogo -> Maybe IdEquipa
perdedor regra jogo =
  case vencedor regra jogo of
    Nothing -> Nothing
    Just v
      | v == equipaA jogo -> Just (equipaB jogo)
      | otherwise         -> Just (equipaA jogo)

-- | Um jogo é válido se tiver golos não negativos, duas equipas diferentes
-- e, caso tenha penalidades, se estas forem não negativas e o jogo tiver
-- acabado empatado.
jogoValido :: Jogo -> Bool
jogoValido jogo =
  golosA jogo >= 0
    && golosB jogo >= 0
    && equipaA jogo /= equipaB jogo
    && penaltisValidos jogo

-- | Auxiliar de 'jogoValido'.
penaltisValidos :: Jogo -> Bool
penaltisValidos jogo =
  case penaltis jogo of
    Nothing       -> True
    Just (pa, pb) -> pa >= 0 && pb >= 0 && golosA jogo == golosB jogo

-- ---------------------------------------------------------------------------
-- Listas de jogos (funções de ordem superior)
-- ---------------------------------------------------------------------------

-- | Jogos de uma determinada fase.
jogosDaFase :: Fase -> [Jogo] -> [Jogo]
jogosDaFase f = filter ((== f) . fase)

-- | Jogos em que uma equipa participou.
jogosDaEquipa :: IdEquipa -> [Jogo] -> [Jogo]
jogosDaEquipa e = filter (participa e)

-- | Mantém apenas os jogos válidos.
jogosValidos :: [Jogo] -> [Jogo]
jogosValidos = filter jogoValido

-- | Número de jogos em que uma equipa participou.
contarJogos :: IdEquipa -> [Jogo] -> Int
contarJogos e = length . jogosDaEquipa e

-- | Total de golos marcados numa lista de jogos (sem contar penalidades).
totalGolos :: [Jogo] -> Int
totalGolos = sum . map golosDoJogo

-- | Total de golos marcados por uma equipa.
golosMarcadosEquipa :: IdEquipa -> [Jogo] -> Int
golosMarcadosEquipa e = sum . map (golosMarcadosNoJogo e)

-- | Total de golos sofridos por uma equipa.
golosSofridosEquipa :: IdEquipa -> [Jogo] -> Int
golosSofridosEquipa e = sum . map (golosSofridosNoJogo e)

-- | Número de jogos que uma equipa ganhou.
contarVitorias :: RegraEmpate -> IdEquipa -> [Jogo] -> Int
contarVitorias r e = length . filter ((== Just e) . vencedor r)

-- | Número de jogos que uma equipa perdeu.
contarDerrotas :: RegraEmpate -> IdEquipa -> [Jogo] -> Int
contarDerrotas r e = length . filter ((== Just e) . perdedor r)

-- | Num torneio eliminatório, uma equipa fica eliminada quando perde um jogo.
foiEliminada :: RegraEmpate -> IdEquipa -> [Jogo] -> Bool
foiEliminada r e = any ((== Just e) . perdedor r)

-- | Equipas que venceram os jogos de uma fase (por ordem dos jogos).
-- São elas que jogam a fase seguinte. Os jogos que não se conseguem decidir
-- são ignorados.
vencedoresDaFase :: RegraEmpate -> Fase -> [Jogo] -> [IdEquipa]
vencedoresDaFase r f = mapMaybe (vencedor r) . jogosDaFase f

-- | O campeão é o vencedor da final. 'Nothing' se a final ainda não foi
-- jogada (ou não se consegue decidir).
campeao :: RegraEmpate -> [Jogo] -> Maybe IdEquipa
campeao r = listToMaybe . mapMaybe (vencedor r) . jogosDaFase Final

-- ---------------------------------------------------------------------------
-- Estatísticas de equipa
-- ---------------------------------------------------------------------------

-- | Estatísticas de uma equipa, calculadas a partir dos jogos.
estatisticasEquipa :: RegraEmpate -> IdEquipa -> [Jogo] -> EstatisticasEquipa
estatisticasEquipa r e js = EstatisticasEquipa
  { estEquipa        = e
  , estJogos         = contarJogos e js
  , estVitorias      = contarVitorias r e js
  , estDerrotas      = contarDerrotas r e js
  , estGolosMarcados = golosMarcadosEquipa e js
  , estGolosSofridos = golosSofridosEquipa e js
  }

-- | Estatísticas de todas as equipas (uma linha por equipa).
tabelaEstatisticas :: RegraEmpate -> [Equipa] -> [Jogo] -> [EstatisticasEquipa]
tabelaEstatisticas r es js = map (\e -> estatisticasEquipa r e js) (idsDasEquipas es)

-- ---------------------------------------------------------------------------
-- Emparelhamentos (chaveamento)
-- ---------------------------------------------------------------------------

-- | Junta os elementos de uma lista dois a dois, pela ordem em que estão.
-- Se sobrar um elemento, é ignorado.
--
-- >>> emparelhar [1, 2, 3, 4 :: Int]
-- [(1,2),(3,4)]
emparelhar :: [a] -> [(a, a)]
emparelhar (x : y : resto) = (x, y) : emparelhar resto
emparelhar _               = []

-- | Emparelha por seeds: o primeiro com o último, o segundo com o penúltimo,
-- e assim sucessivamente. É assim que se faz a primeira ronda, para que as
-- melhores equipas só se encontrem nas rondas finais.
--
-- >>> emparelharSeeds [1 .. 8 :: Int]
-- [(1,8),(2,7),(3,6),(4,5)]
emparelharSeeds :: [a] -> [(a, a)]
emparelharSeeds []       = []
emparelharSeeds [_]      = []
emparelharSeeds (x : xs) = (x, last xs) : emparelharSeeds (init xs)

-- | Ids de uma lista de equipas, pela mesma ordem.
idsDasEquipas :: [Equipa] -> [IdEquipa]
idsDasEquipas = map idEquipa

-- | Jogos da primeira ronda. As equipas têm de estar ordenadas por seed
-- (o id mais baixo primeiro).
primeiraRonda :: [Equipa] -> [(IdEquipa, IdEquipa)]
primeiraRonda = emparelharSeeds . idsDasEquipas

-- | Jogos da ronda seguinte: os vencedores de uma fase, emparelhados dois a
-- dois pela ordem em que os jogos foram feitos.
proximaRonda :: RegraEmpate -> Fase -> [Jogo] -> [(IdEquipa, IdEquipa)]
proximaRonda r f = emparelhar . vencedoresDaFase r f

-- ---------------------------------------------------------------------------
-- Pesquisa
-- ---------------------------------------------------------------------------

-- | Procura uma equipa pelo seu id.
procurarEquipaPorId :: IdEquipa -> [Equipa] -> Maybe Equipa
procurarEquipaPorId i = find ((== i) . idEquipa)

-- | Procura uma equipa pelo seu nome (comparação exata).
procurarEquipaPorNome :: String -> [Equipa] -> Maybe Equipa
procurarEquipaPorNome nome = find ((== nome) . nomeEquipa)

-- | Nome de uma equipa a partir do seu id.
nomeDaEquipa :: IdEquipa -> [Equipa] -> String
nomeDaEquipa i es =
  case procurarEquipaPorId i es of
    Just equipa -> nomeEquipa equipa
    Nothing     -> "Equipa desconhecida"

-- | Procura um jogador pelo nome, em todas as equipas.
procurarJogador :: String -> [Equipa] -> Maybe Jogador
procurarJogador nome = find ((== nome) . nomeJogador) . concatMap plantel

-- ---------------------------------------------------------------------------
-- Estatísticas individuais
-- ---------------------------------------------------------------------------

-- | Soma dos golos dos jogadores de um plantel.
golosPlantel :: [Jogador] -> Int
golosPlantel = sum . map golosJogador

-- | Soma das assistências dos jogadores de um plantel.
assistenciasPlantel :: [Jogador] -> Int
assistenciasPlantel = sum . map assistenciasJogador

-- | Soma dos cartões (amarelos e vermelhos) dos jogadores de um plantel.
cartoesPlantel :: [Jogador] -> Int
cartoesPlantel = sum . map (\j -> amarelosJogador j + vermelhosJogador j)

-- | Golos marcados pelos jogadores de uma equipa.
golosEquipa :: Equipa -> Int
golosEquipa = golosPlantel . plantel

-- | Número de jogadores de um plantel que jogam numa dada posição.
contarPorPosicao :: Posicao -> [Jogador] -> Int
contarPorPosicao p = length . filter ((== p) . posicaoJogador)

-- | Escolhe o jogador com mais golos entre dois (ou o que existir).
-- Em caso de empate fica o primeiro.
melhorDe :: Maybe Jogador -> Maybe Jogador -> Maybe Jogador
melhorDe Nothing b = b
melhorDe a Nothing = a
melhorDe (Just a) (Just b)
  | golosJogador b > golosJogador a = Just b
  | otherwise                       = Just a

-- | Melhor marcador de um plantel ('Nothing' se estiver vazio).
-- Em caso de empate fica o primeiro da lista.
melhorMarcador :: [Jogador] -> Maybe Jogador
melhorMarcador = foldr (melhorDe . Just) Nothing

-- | Melhor marcador de todo o torneio.
melhorMarcadorTorneio :: [Equipa] -> Maybe Jogador
melhorMarcadorTorneio = foldr (melhorDe . melhorMarcador . plantel) Nothing
