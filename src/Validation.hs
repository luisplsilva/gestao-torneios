-- |
-- Módulo      : Validation
-- Descrição   : Validação de jogos e torneios com 'Either'.
--
-- Cada validação devolve @Right@ quando está tudo bem e @Left erro@ quando
-- algo está mal, com um 'ErroTorneio' que diz exatamente o que falhou.
-- Todas as funções são puras.
module Validation
  ( procurarEquipaE
  , validarJogo
  , registarJogo
  , registarTodos
  , validarTorneio
  , proximaRondaPorJogar
  ) where

import Domain
import Model

-- | Como 'procurarEquipaPorId', mas com um erro em vez de 'Nothing'
-- (converte um @Maybe@ num @Either@).
procurarEquipaE :: IdEquipa -> [Equipa] -> Either ErroTorneio Equipa
procurarEquipaE i es =
  maybe (Left (EquipaInexistente i)) Right (procurarEquipaPorId i es)

-- | Devolve o primeiro erro de uma lista de verificações, ou @Right ()@ se
-- todas passarem. Como as listas são preguiçosas, as verificações seguintes
-- só são feitas se as anteriores passarem.
primeiroErro :: [Either ErroTorneio ()] -> Either ErroTorneio ()
primeiroErro []                = Right ()
primeiroErro (Left e : _)      = Left e
primeiroErro (Right () : resto) = primeiroErro resto

-- ---------------------------------------------------------------------------
-- Verificações de um jogo
-- ---------------------------------------------------------------------------

-- | Os golos não podem ser negativos.
validarGolos :: Jogo -> Either ErroTorneio ()
validarGolos j
  | golosA j < 0 || golosB j < 0 = Left GolosNegativos
  | otherwise                    = Right ()

-- | Uma equipa não joga contra si própria.
validarEquipasDiferentes :: Jogo -> Either ErroTorneio ()
validarEquipasDiferentes j
  | equipaA j == equipaB j = Left (EquipaContraSiPropria (equipaA j))
  | otherwise              = Right ()

-- | As duas equipas têm de estar inscritas no torneio.
validarEquipasExistem :: [Equipa] -> Jogo -> Either ErroTorneio ()
validarEquipasExistem es j = primeiroErro (map existe [equipaA j, equipaB j])
  where
    existe i = either Left (const (Right ())) (procurarEquipaE i es)

-- | As penalidades, se existirem, não podem ser negativas e só se jogam
-- quando o jogo acaba empatado.
validarPenaltis :: Jogo -> Either ErroTorneio ()
validarPenaltis j =
  case penaltis j of
    Nothing -> Right ()
    Just (pa, pb)
      | pa < 0 || pb < 0 || golosA j /= golosB j -> Left PenaltisInvalidos
      | otherwise                                -> Right ()

-- | Tem de ser possível saber quem avança, com a regra de empate escolhida.
validarDecidido :: RegraEmpate -> Jogo -> Either ErroTorneio ()
validarDecidido r j =
  case vencedor r j of
    Nothing -> Left EmpateSemDecisao
    Just _  -> Right ()

-- | As fases que existem num torneio, conforme o número de equipas.
fasesDoTorneio :: Torneio -> [Fase]
fasesDoTorneio t = maybe [] fasesDesde (faseInicial (numeroEquipas (configuracao t)))

-- | A fase do jogo tem de existir neste torneio (por exemplo, um torneio de
-- 8 equipas não tem oitavos de final).
validarFase :: Torneio -> Jogo -> Either ErroTorneio ()
validarFase t j
  | fase j `elem` fasesDoTorneio t = Right ()
  | otherwise                      = Left (FaseInvalida (fase j))

-- | Equipas que podem jogar uma fase: na primeira fase, todas as inscritas;
-- nas seguintes, só as que venceram a fase anterior.
equipasPermitidas :: Torneio -> Fase -> [IdEquipa]
equipasPermitidas t f
  | faseInicial (numeroEquipas (configuracao t)) == Just f =
      idsDasEquipas (equipasTorneio t)
  | otherwise =
      case faseAnterior f of
        Nothing       -> []
        Just anterior ->
          vencedoresDaFase (regraEmpate (configuracao t)) anterior (jogosTorneio t)

-- | Cada equipa tem de se ter apurado para a fase em que joga.
validarApuramento :: Torneio -> Jogo -> Either ErroTorneio ()
validarApuramento t j = primeiroErro (map verificar [equipaA j, equipaB j])
  where
    permitidos = equipasPermitidas t (fase j)
    verificar e
      | e `elem` permitidos = Right ()
      | otherwise           = Left (EquipaNaoApurada e (fase j))

-- | Uma equipa só joga uma vez em cada fase.
validarNaoRepetida :: Torneio -> Jogo -> Either ErroTorneio ()
validarNaoRepetida t j = primeiroErro (map verificar [equipaA j, equipaB j])
  where
    daFase = jogosDaFase (fase j) (jogosTorneio t)
    verificar e
      | contarJogos e daFase > 0 = Left (EquipaJaJogouNaFase e (fase j))
      | otherwise                = Right ()

-- | Todas as verificações de um jogo, pela ordem em que são feitas.
verificacoes :: Torneio -> Jogo -> [Either ErroTorneio ()]
verificacoes t j =
  [ validarGolos j
  , validarEquipasDiferentes j
  , validarEquipasExistem (equipasTorneio t) j
  , validarPenaltis j
  , validarDecidido (regraEmpate (configuracao t)) j
  , validarFase t j
  , validarApuramento t j
  , validarNaoRepetida t j
  ]

-- ---------------------------------------------------------------------------
-- Validar e registar
-- ---------------------------------------------------------------------------

-- | Valida um jogo no contexto de um torneio (equipas, regra de empate e
-- jogos já registados). Devolve o primeiro erro encontrado.
validarJogo :: Torneio -> Jogo -> Either ErroTorneio Jogo
validarJogo t j =
  case primeiroErro (verificacoes t j) of
    Left e   -> Left e
    Right () -> Right j

-- | Valida um jogo e, se estiver correto, acrescenta-o ao torneio.
registarJogo :: Torneio -> Jogo -> Either ErroTorneio Torneio
registarJogo t j =
  case validarJogo t j of
    Left e   -> Left e
    Right ok -> Right (t { jogosTorneio = jogosTorneio t ++ [ok] })

-- | Regista vários jogos, por ordem. Pára no primeiro erro.
registarTodos :: Torneio -> [Jogo] -> Either ErroTorneio Torneio
registarTodos t []       = Right t
registarTodos t (j : js) =
  case registarJogo t j of
    Left e   -> Left e
    Right t' -> registarTodos t' js

-- | Valida um torneio inteiro: configuração, número de equipas e todos os
-- jogos (registados um a um, pela ordem em que estão).
validarTorneio :: Torneio -> Either ErroTorneio Torneio
validarTorneio t
  | not (configuracaoValida cfg) = Left ConfiguracaoInvalida
  | inscritas /= numeroEquipas cfg =
      Left (NumeroEquipasIncorreto (numeroEquipas cfg) inscritas)
  | otherwise = registarTodos (t { jogosTorneio = [] }) (jogosTorneio t)
  where
    cfg       = configuracao t
    inscritas = length (equipasTorneio t)

-- ---------------------------------------------------------------------------
-- Próxima ronda
-- ---------------------------------------------------------------------------

-- | A próxima fase por jogar e os jogos que a compõem. Na primeira fase,
-- emparelha por seeds; nas seguintes, emparelha os vencedores da fase
-- anterior. Erros: configuração inválida, fase com jogos em falta, ou
-- torneio já terminado.
proximaRondaPorJogar :: Torneio -> Either ErroTorneio (Fase, [(IdEquipa, IdEquipa)])
proximaRondaPorJogar t =
  case faseInicial (numeroEquipas (configuracao t)) of
    Nothing      -> Left ConfiguracaoInvalida
    Just inicial -> procurarFaseAJogar t inicial (fasesDesde inicial)

-- | Auxiliar de 'proximaRondaPorJogar': percorre as fases até encontrar a
-- primeira que ainda não foi jogada.
procurarFaseAJogar :: Torneio -> Fase -> [Fase]
                   -> Either ErroTorneio (Fase, [(IdEquipa, IdEquipa)])
procurarFaseAJogar _ _ [] = Left TorneioTerminado
procurarFaseAJogar t inicial (f : fs)
  | jogados == esperados = procurarFaseAJogar t inicial fs
  | jogados > 0          = Left (FaseIncompleta f)
  | f == inicial         = Right (f, primeiraRonda (equipasTorneio t))
  | otherwise            = Right (f, jogosDaFaseSeguinte)
  where
    js        = jogosTorneio t
    jogados   = length (jogosDaFase f js)
    esperados = equipasNaFase f `div` 2
    jogosDaFaseSeguinte =
      maybe [] (\anterior -> proximaRonda (regraEmpate (configuracao t)) anterior js)
               (faseAnterior f)
