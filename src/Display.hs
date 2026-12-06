-- |
-- Módulo      : Display
-- Descrição   : Funções puras que transformam os dados em texto.
--
-- Estas funções só constroem 'String's; quem as imprime é o @Main@. Assim,
-- o IO fica separado do núcleo funcional e a formatação pode ser testada.
module Display
  ( repetir
  , alinharEsquerda
  , alinharDireita
  , nomeDaFase
  , mostrarJogo
  , mostrarEstatisticas
  , mostrarRanking
  , mostrarResultado
  , formatarMedia
  , descreverErro
  ) where

import Numeric (showFFloat)

import Domain (nomeDaEquipa)
import Model

-- | Repete um carácter @n@ vezes (lista vazia se @n <= 0@).
repetir :: Int -> Char -> String
repetir n c
  | n <= 0    = []
  | otherwise = c : repetir (n - 1) c

-- | Preenche com espaços à direita até ter largura @n@.
alinharEsquerda :: Int -> String -> String
alinharEsquerda n s = s ++ repetir (n - length s) ' '

-- | Preenche com espaços à esquerda até ter largura @n@.
alinharDireita :: Int -> String -> String
alinharDireita n s = repetir (n - length s) ' ' ++ s

-- | Nome de uma fase, em texto.
nomeDaFase :: Fase -> String
nomeDaFase OitavosFinal = "Oitavos de final"
nomeDaFase QuartosFinal = "Quartos de final"
nomeDaFase MeiaFinal    = "Meias-finais"
nomeDaFase Final        = "Final"

-- | Texto de um jogo, por exemplo
-- @Quartos de final: Aguias FC 3 - 0 Corvos FC@.
mostrarJogo :: [Equipa] -> Jogo -> String
mostrarJogo es jogo =
  nomeDaFase (fase jogo) ++ ": "
    ++ nomeDaEquipa (equipaA jogo) es ++ " "
    ++ show (golosA jogo) ++ " - " ++ show (golosB jogo) ++ " "
    ++ nomeDaEquipa (equipaB jogo) es
    ++ textoPenaltis (penaltis jogo)

-- | Auxiliar de 'mostrarJogo': texto das penalidades (vazio se não houve).
textoPenaltis :: Maybe (Int, Int) -> String
textoPenaltis Nothing         = ""
textoPenaltis (Just (pa, pb)) = " (penaltis " ++ show pa ++ "-" ++ show pb ++ ")"

-- | Junta as colunas numéricas de uma linha, cada uma com largura 3.
colunas :: [String] -> String
colunas = concatMap (\c -> " " ++ alinharDireita 3 c)

-- | Constrói uma linha da tabela: nome e colunas numéricas.
formatarLinha :: String -> [String] -> String
formatarLinha nome nums = alinharEsquerda 12 nome ++ colunas nums

-- | Texto de uma linha de estatísticas de equipa.
mostrarLinha :: [Equipa] -> EstatisticasEquipa -> String
mostrarLinha es e =
  formatarLinha (nomeDaEquipa (estEquipa e) es)
    [ show (estJogos e)
    , show (estVitorias e)
    , show (estDerrotas e)
    , show (estGolosMarcados e)
    , show (estGolosSofridos e)
    ]

-- | Estatísticas das equipas como lista de linhas de texto (cabeçalho incluído).
mostrarEstatisticas :: [Equipa] -> [EstatisticasEquipa] -> [String]
mostrarEstatisticas es ests =
  formatarLinha "Equipa" ["J", "V", "D", "GM", "GS"] : map (mostrarLinha es) ests

-- | Um ranking de jogadores como linhas de texto, por exemplo
-- @1. Tiago Ramos - 6@. O primeiro argumento é a medida mostrada.
mostrarRanking :: (Jogador -> Int) -> [Jogador] -> [String]
mostrarRanking medida = zipWith linha [1 :: Int ..]
  where
    linha pos j = show pos ++ ". " ++ nomeJogador j ++ " - " ++ show (medida j)

-- | Texto do resultado de uma equipa no torneio.
mostrarResultado :: ResultadoNoTorneio -> String
mostrarResultado Campeao         = "Campeao"
mostrarResultado (EliminadaEm f) = "Eliminada em: " ++ nomeDaFase f
mostrarResultado EmCompeticao    = "Ainda em prova"
mostrarResultado NaoJogou        = "Nao jogou"

-- | Média com duas casas decimais, ou @n/a@ se não existir.
formatarMedia :: Maybe Double -> String
formatarMedia Nothing  = "n/a"
formatarMedia (Just m) = showFFloat (Just 2) m ""

-- | Explica um erro de validação em texto.
descreverErro :: ErroTorneio -> String
descreverErro GolosNegativos = "golos negativos"
descreverErro (EquipaContraSiPropria i) =
  "a equipa " ++ show i ++ " nao pode jogar contra si propria"
descreverErro (EquipaInexistente i) =
  "a equipa " ++ show i ++ " nao existe no torneio"
descreverErro PenaltisInvalidos =
  "penaltis invalidos (negativos, ou o jogo nao acabou empatado)"
descreverErro EmpateSemDecisao =
  "jogo empatado sem forma de decidir quem avanca"
descreverErro (FaseInvalida f) =
  "a fase " ++ nomeDaFase f ++ " nao existe neste torneio"
descreverErro (EquipaNaoApurada i f) =
  "a equipa " ++ show i ++ " nao se apurou para: " ++ nomeDaFase f
descreverErro (EquipaJaJogouNaFase i f) =
  "a equipa " ++ show i ++ " ja jogou em: " ++ nomeDaFase f
descreverErro ConfiguracaoInvalida =
  "configuracao invalida (o numero de equipas deve ser 2, 4, 8 ou 16)"
descreverErro (NumeroEquipasIncorreto esperado obtido) =
  "esperadas " ++ show esperado ++ " equipas, mas existem " ++ show obtido
descreverErro (FaseIncompleta f) =
  "faltam jogos na fase: " ++ nomeDaFase f
descreverErro TorneioTerminado = "o torneio ja terminou"
