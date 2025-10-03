module Binding where

import Lambda

type Context = [(String, Lambda)]

data Line = Eval Lambda 
          | Binding String Lambda deriving (Eq)

instance Show Line where
    show (Eval l) = show l
    show (Binding s l) = s ++ " = " ++ show l

-- 3.1.
simplifyCtx :: Context -> (Lambda -> Lambda) -> Lambda -> Either String [Lambda]
simplifyCtx ctx step expr = go expr []
  where
    expand :: Lambda -> Either String Lambda
    expand (Var x)        = Right (Var x)
    expand (Abs x body)   = Abs x <$> expand body
    expand (App f a)      = App <$> expand f <*> expand a 
    expand (Macro name)   = case lookup name ctx of
                              Just body -> expand body
                              Nothing   -> Left $ "Unbound macro: " ++ name

    go :: Lambda -> [Lambda] -> Either String [Lambda]
    go cur acc = do
      expanded <- expand cur
      let next = step expanded
      if next == expanded
        then Right (acc ++ [expanded])
        else go next (acc ++ [expanded])

normalCtx :: Context -> Lambda -> Either String [Lambda]
normalCtx ctx = simplifyCtx ctx normalStep

applicativeCtx :: Context -> Lambda -> Either String [Lambda]
applicativeCtx ctx = simplifyCtx ctx applicativeStep
