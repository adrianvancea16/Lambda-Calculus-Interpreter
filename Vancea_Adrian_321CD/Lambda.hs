module Lambda where

import Data.List (nub, (\\))

data Lambda = Var String
            | App Lambda Lambda
            | Abs String Lambda
            | Macro String

instance Show Lambda where
    show (Var x) = x
    show (App e1 e2) = "(" ++ show e1 ++ " " ++ show e2 ++ ")"
    show (Abs x e) = "λ" ++ x ++ "." ++ show e
    show (Macro x) = x

instance Eq Lambda where
    e1 == e2 = eq e1 e2 ([],[],[])
      where
        eq (Var x) (Var y) (env,xb,yb) = elem (x,y) env || (not $ elem x xb || elem y yb)
        eq (App e1 e2) (App f1 f2) env = eq e1 f1 env && eq e2 f2 env
        eq (Abs x e) (Abs y f) (env,xb,yb) = eq e f ((x,y):env,x:xb,y:yb)
        eq (Macro x) (Macro y) _ = x == y
        eq _ _ _ = False

-- 1.1.
vars :: Lambda -> [String]
vars (Var x)= [x]
vars (App l1 l2) = nub (vars l1 ++ vars l2)
vars (Abs x l1) = nub (x : vars l1)

-- 1.2.
freeVars :: Lambda -> [String]
freeVars (Var x) = [x]
freeVars (App l1 l2) = nub (freeVars l1 ++ freeVars l2)
freeVars (Abs x l1) = nub ( filter (/= x) (freeVars l1))

-- 1.3.
newVar :: [String] -> String
newVar xs = head ( list \\ xs)
  where
    list = [[c] | c <- ['a'..'z']] ++ [s ++ [c] | s <- list, c <- ['a'..'z']]

-- 1.4.
isNormalForm :: Lambda -> Bool
isNormalForm (Var _)    = True
isNormalForm (Macro _)  = True
isNormalForm (Abs _ l1) = isNormalForm l1
isNormalForm (App (Abs _ _) _) = False
isNormalForm (App l1 l2) = isNormalForm l1 && isNormalForm l2 

-- 1.5.
reduce :: String -> Lambda -> Lambda -> Lambda
reduce x e1 e2 = aux x e1 e2
  where 
    aux var expr repl =
      case expr of
        Var y -> if y == var then repl else Var y
        App f arg -> App (aux var f repl ) (aux var arg repl)
        Abs y body
          | y == var -> Abs y body
          | y `elem` freeVars repl ->
            let newY = newVar (vars expr ++ freeVars repl)
                renamedBody = aux y body (Var newY)
            in Abs newY (aux var renamedBody repl)
          | otherwise -> Abs y (aux var body repl)
        Macro m -> Macro m

-- 1.6.
normalStep :: Lambda -> Lambda
normalStep expr =
  case expr of
    App (Abs x body) arg -> reduce x body arg
    App f arg ->
      if isNormalForm f
        then App f (normalStep arg)
        else App (normalStep f) arg
    Abs x body -> Abs x (normalStep body)
    _ -> expr

-- 1.7.
applicativeStep :: Lambda -> Lambda
applicativeStep expr =
  case expr of
    App f arg ->
      if not (isNormalForm f)
        then App (applicativeStep f) arg
      else if not (isNormalForm arg)
        then App f (applicativeStep arg)
      else case f of
        Abs x body -> reduce x body arg
        _ -> expr
    Abs x body -> 
      if isNormalForm body
        then expr
        else Abs x (applicativeStep body)
    _ -> expr

-- 1.8.
simplify :: (Lambda -> Lambda) -> Lambda -> [Lambda]
simplify step expr
  | isNormalForm expr = [expr]
  | otherwise         = expr : simplify step (step expr)

normal :: Lambda -> [Lambda]
normal = simplify normalStep

applicative :: Lambda -> [Lambda]
applicative = simplify applicativeStep
