# Lambda Calculus Interpreter — README

**Author:** Adrian Vancea

**Language:** Haskell

**Run:** `runhaskell main.hs`

---

# Overview

This repository contains my implementation of a small **lambda calculus interpreter** in Haskell.
It provides:

* a `Lambda` AST (including `Macro` nodes),
* a parser (based on the provided `Parser` newtype),
* a correct β-reducer that avoids variable-capture via alpha-renaming,
* two reduction strategies (Normal and Applicative) implemented as single-step functions plus a `simplify` driver that returns all intermediate steps,
* support for named macros / bindings in a `Context`,
* a small default standard library of combinators, Booleans, pairs and Church numerals,
* a REPL to evaluate expressions and manage the context.

Everything is implemented by me — the code and design choices below reflect that.

---

# Repository layout (important files)

* `Lambda.hs` — `Lambda` type, helpers (`vars`, `freeVars`, `newVar`), `reduce` (with alpha-renaming), `isNormalForm`, `normalStep`, `applicativeStep`, `simplify`.
* `Parser.hs` — parser built with the `Parser` type from the skeleton:
  `newtype Parser a = Parser { parse :: String -> Maybe (a, String) }`. Parses variables, lambdas (`\x.body` or `λx.body`), applications and macro tokens.
* `Binding.hs` — `Context` type, `Line` (either `Eval Lambda` or `Binding String Lambda`), `simplifyCtx` plus helpers (`normalCtx`, `applicativeCtx`).
* `Default.hs` — default context: combinators (I, K, C, Y …), Booleans (`TRUE`, `FALSE`, `AND`, `OR`, `NOT`, `XOR`), pair encodings (`PAIR`, `FST`, `SND`) and Church numerals (`N0`, `N1`, `N2`, `SUCC`, `PRED`, `ADD`, `SUB`, `MULT`).
* `main.hs` — small REPL that uses the Normal strategy by default and lets you add bindings or evaluate expressions interactively.
* `lambda-interpreter.zip` — the provided skeleton (if present).

---

# Implementation

## AST and basics

```haskell
data Lambda = Var String
            | App Lambda Lambda
            | Abs String Lambda
            | Macro String
```

* `vars :: Lambda -> [String]` — collects all variable names (no duplicates).
* `freeVars :: Lambda -> [String]` — returns the set of free variables.
* `newVar :: [String] -> String` — generates the lexicographically smallest identifier (a, b, …, z, aa, ...) not present in the provided list. Used for alpha-renaming.

## Correct substitution and β-reduction

* `reduce :: String -> Lambda -> Lambda -> Lambda` — substitutes occurrences of a variable name with an expression, and prevents variable-capture by renaming bound variables when necessary (alpha-renaming). This keeps semantics intact for tricky terms where naive textual substitution would capture free variables.

## Single-step strategies and full reduction

* `normalStep :: Lambda -> Lambda` — reduces the leftmost-outermost (normal-order) redex.
* `applicativeStep :: Lambda -> Lambda` — reduces the leftmost-innermost (applicative-order) redex.
* `simplify :: (Lambda -> Lambda) -> Lambda -> [Lambda]` — repeatedly applies the given single-step function and returns the list of intermediate terms up to normal form. Useful for showing evaluation traces.

## Parser

* Implemented using the provided `Parser` type and instances (`Functor`, `Applicative`, `Monad`, `Alternative`).
* Grammar handled:

  * variable = `[a-z]+`
  * lambda = `\x.body` or `λx.body`
  * application = `( <lambda> <lambda> )`
  * macro tokens parsed where appropriate (uppercase + digits).
* The parser conforms to the skeleton — I did not change the parser framework.

## Macros and evaluation context

* `Context = [(String, Lambda)]`
* `simplifyCtx :: Context -> (Lambda -> Lambda) -> Lambda -> Either String [Lambda]`:

  * Expands macro names using the provided context (textual substitution of macros).
  * If a macro is missing, returns `Left "Unbound macro: NAME"`.
  * Then uses `simplify` with the chosen strategy to evaluate the expanded term and returns the evaluation trace as `Right [Lambda]`.

## Default library

* Provided a `defaultContext` with useful macros:

  * combinators: `M`, `I`, `K`, `KI`, `C`, `Y`, ...
  * booleans: `TRUE`, `FALSE`, `AND`, `OR`, `NOT`, `XOR`
  * pairs: `PAIR`, `FST`, `SND`
  * Church numerals and arithmetic: `N0`, `N1`, `N2`, `SUCC`, `PRED`, `ADD`, `SUB`, `MULT`

---

# How variable-capture / alpha-renaming is handled

Substitution is implemented carefully:

1. If substituting `x` with expression `e2` inside an abstraction `Abs y body` and `y == x`, the body is left unchanged (the bound `y` shadows `x`).
2. If `y /= x` but `y` occurs in `freeVars e2`, then substituting naively would capture free occurrences from `e2`. To avoid that I:

   * generate a fresh name `y'` with `newVar` considering the variables already used in the current term and `e2`,
   * rename `y` -> `y'` in the body,
   * continue substitution on the renamed body.
3. Otherwise, substitute recursively.

This prevents examples like `((\x.\y.(x y)) (\x.y))` from incorrectly capturing `y`.

---

# REPL usage (quick)

Start:

```bash
runhaskell main.hs
```

Commands inside REPL:

* `:q` — quit
* `:r` — reset context to `defaultContext`
* `:ctx` — show current context
* Type a lambda expression to evaluate it, e.g. `(\x.x) y`
* Bind a macro: `ID = \x.x` (adds `ID` to context)
* You can evaluate with or without macros — `simplifyCtx` will expand macros and return either an error or the trace.

---

# Examples (what to expect)

* Identity:

  ```
  > \x.x
  λx.x
  ```

* Beta-reduction trace with Normal strategy:

  ```
  > simplify normalStep ((\x.\y.(x y)) (\x.y))
  [ ((\x.\y.(x y)) (\x.y)), (\a.(\x.(y a))) , ... ]
  ```

  (The output shows alpha-renaming to avoid capture; names may vary since fresh names are generated.)

* Using default library:

  ```
  > TRUE
  λt.λf.t

  > simplifyCtx defaultContext normalStep (App (App (Macro "AND") (Macro "TRUE")) (Macro "FALSE"))
  Right [App (App (Macro "AND") (Macro "TRUE")) (Macro "FALSE"), App (App bAnd bTrue) bFalse, ... , bFalse]
  ```

---

# Design decisions and tradeoffs

* I kept macros as a distinct AST node (`Macro String`) so macro expansion remains explicit and separate from variable semantics.
* Parser uses the skeleton `Parser` type; I intentionally did not alter the parser framework.
* `reduce` makes structural copies during substitution (simple and correct). This is not optimized for very large terms but it is straightforward and correct for the assignment scope.
* Error handling in parsing uses the skeleton’s approach (some parsing failures call `error`); this is a simple choice consistent with the provided code, but could be improved by returning `Either` with better error messages.

---

# Known limitations and possible improvements

* Parser errors currently use `error` in places — improve by returning `Either String` to present friendly syntax errors.
* Substitution/ reduction is not optimized (no sharing / memoization); for large terms you might see performance and memory overhead.
* Fresh-name generation is simple but could be made more human-friendly or deterministic for debugging.
* REPL and pretty-printing of intermediate terms could be improved (nicer formatting for large terms).

---

# Testing suggestions

* Test variable-capture cases explicitly to verify alpha-renaming:

  ```
  ((\x.\y.(x y)) (\x.y))
  ```
* Test both reduction strategies on the same term and compare traces.
* Test macro expansion error:

  ```
  simplifyCtx [] normalStep (Macro "UNKNOWN")
  -- should return Left "Unbound macro: UNKNOWN"
  ```
* Test default library combinators and Church numerals for functional correctness (e.g., `SUCC N1 -> N2`).

---

# Closing

This README documents the interpreter I implemented: parser, evaluator with safe substitution, two reduction strategies, macro support, and a small default library. If you want, I can:

* produce a ready-to-commit `README.md` file (I can paste the file contents or create it locally),
* add a few example inputs for the REPL,
* or convert parsing errors to `Either` for friendlier error messages.

