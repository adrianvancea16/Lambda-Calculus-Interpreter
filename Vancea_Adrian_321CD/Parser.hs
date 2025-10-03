module Parser (parseLambda, parseLine) where

import Control.Monad
import Control.Applicative

import Data.Char (isAlpha, isAlphaNum)


import Lambda
import Binding

newtype Parser a = Parser { parse :: String -> Maybe (a, String) }



instance Functor Parser where
    fmap f (Parser p) = Parser $ \s ->
        case p s of
            Nothing -> Nothing
            Just (x, rest) -> Just (f x, rest)

instance Applicative Parser where
    pure x = Parser $ \s -> Just (x, s)
    Parser pf <*> Parser px = Parser $ \s ->
        case pf s of
            Nothing -> Nothing
            Just (f, rest) -> parse (f <$> Parser px) rest

instance Monad Parser where
    Parser px >>= f = Parser $ \s ->
        case px s of
            Nothing -> Nothing
            Just (x, rest) -> parse (f x) rest

instance Alternative Parser where
    empty = Parser $ \_ -> Nothing
    Parser p1 <|> Parser p2 = Parser $ \s ->
        case p1 s of
            Nothing -> p2 s
            success -> success

------------------------------
charP :: Char -> Parser Char
charP c = Parser $ \s ->
    case s of
        (x:xs) | x == c -> Just (c, xs)
        _ -> Nothing

satisfy :: (Char -> Bool) -> Parser Char
satisfy f = Parser $ \s ->
    case s of
        (x:xs) | f x -> Just (x, xs)
        _ -> Nothing

ws :: Parser String
ws = many $ charP ' '

stringP :: String -> Parser String
stringP = traverse charP

---------------------------------------

varP :: Parser String
varP = some (satisfy isAlpha)


parseVar :: Parser Lambda
parseVar = Var <$> varP

parseLam :: Parser Lambda
parseLam = do
    charP '\\' <|> charP 'λ'
    ws
    v <- varP
    ws
    charP '.'
    ws
    body <- parseLambdaP
    return $ Abs v body

parseApp :: Parser Lambda
parseApp = do
    charP '('
    ws
    e1 <- parseLambdaP
    ws
    e2 <- parseLambdaP
    ws
    charP ')'
    return $ App e1 e2


parseLambdaP :: Parser Lambda
parseLambdaP = parseLam <|> parseApp <|> parseVar



-- 2.1. / 3.2.
parseLambda :: String -> Lambda
parseLambda input =
    case parse parseLambdaP input of
        Just (expr, rest) | all (==' ') rest -> expr
                          | otherwise       -> error $ "Unused input: '" ++ rest ++ "'"
        Nothing -> error "Failed to parse lambda expression"

--3.3
parseLine :: String -> Either String Line
parseLine input =
    case break (=='=') input of
        (lhs, '=':rhs) ->  -- binding
            let name = takeWhile (/=' ') (trim lhs)
                rest = dropWhile (/='/') (drop 1 (dropWhile (/='=') input))
            in if all isAlpha name && not (null name)
               then Right $ Binding name (safeParse rest)
               else Left $ "Invalid binding name: " ++ name
        _ ->
            Right $ Eval (safeParse input)
  where
    safeParse s =
        case parse parseLambdaP (trim s) of
            Just (e, rest) | all (==' ') rest -> e
                           | otherwise       -> error $ "Unused input: '" ++ rest ++ "'"
            Nothing -> error "Failed to parse lambda expression"
    trim = f . f
      where f = reverse . dropWhile (==' ')
