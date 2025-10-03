module Default where

import Lambda
import Binding

-- Variables (for convenience)
vx = Var "x"
vy = Var "y"
vz = Var "z"
vf = Var "f"
vg = Var "g"
vh = Var "h"
vm = Var "m"
vn = Var "n"

-- Basic combinators
m = Abs "x" $ App vx vx
i = Abs "x" $ vx
k = Abs "x" $ Abs "y" $ vx
ki = Abs "x" $ Abs "y" $ vy
c = Abs "x" $ Abs "y" $ Abs "z" $ App (App vx vz) vy
y = Abs "f" $ App fix fix
  where fix = Abs "x" $ App vf (App vx vx)

-- 4.1. Boolean encodings
-- Boolean encodings
bTrue  = Abs "t" $ Abs "f" $ Var "t"
bFalse = Abs "t" $ Abs "f" $ Var "f"
bAnd   = Abs "p" $ Abs "q" $ App (App (Var "p") (Var "q")) bFalse
bOr    = Abs "p" $ Abs "q" $ App (App (Var "p") bTrue) (Var "q")
bNot   = Abs "b" $ App (App (Var "b") bFalse) bTrue
bXor   = Abs "a" $ Abs "b" $ App (App (Var "a") (App bNot (Var "b"))) (Var "b")  


-- 4.2. Pair encodings
pair   = Abs "a" $ Abs "b" $ Abs "f" $ App (App (Var "f") (Var "a")) (Var "b")
first  = Abs "p" $ App (Var "p") (Abs "a" $ Abs "b" $ Var "a")
second = Abs "p" $ App (Var "p") (Abs "a" $ Abs "b" $ Var "b")


-- 4.3. Natural number encodings
n0     = Abs "f" $ Abs "x" $ Var "x"
n1     = Abs "f" $ Abs "x" $ App (Var "f") (Var "x")
n2     = Abs "f" $ Abs "x" $ App (Var "f") (App (Var "f") (Var "x"))
nSucc  = Abs "n" $ Abs "f" $ Abs "x" $ App (Var "f") (App (App (Var "n") (Var "f")) (Var "x"))  
         -- λn.λf.λx. f (n f x)
nAdd   = Abs "m" $ Abs "n" $ Abs "f" $ Abs "x" $ 
         App (App (Var "m") (Var "f")) (App (App (Var "n") (Var "f")) (Var "x"))  
         -- λm.λn.λf.λx. m f (n f x)
nMult  = Abs "m" $ Abs "n" $ Abs "f" $ App (Var "m") (App (Var "n") (Var "f")) 
         -- λm.λn.λf. m (n f)
nPred  = Abs "n" $ Abs "f" $ Abs "x" $ 
         App (App (App (Var "n") 
               (Abs "g" $ Abs "h" $ App (Var "h") (App (Var "g") (Var "f")))) 
               (Abs "u" $ Var "x")) 
               (Abs "u" $ Var "u")

nSub   = Abs "m" $ Abs "n" $ App (App (Var "n") nPred) (Var "m")


-- Default Context
defaultContext :: Context
defaultContext = 
    [ ("M", m)
    , ("I", i)
    , ("K", k)
    , ("KI", ki)
    , ("C", c)
    , ("Y", y)
    , ("TRUE", bTrue)
    , ("FALSE", bFalse)
    , ("AND", bAnd)
    , ("OR", bOr)
    , ("NOT", bNot)
    , ("XOR", bXor)
    , ("PAIR", pair)
    , ("FST", first)
    , ("SND", second)
    , ("N0", n0)
    , ("N1", n1)
    , ("N2", n2)
    , ("SUCC", nSucc)
    , ("PRED", nPred)
    ,("ADD", nAdd)
    , ("SUB", nSub)
    , ("MULT", nMult)
    ]
