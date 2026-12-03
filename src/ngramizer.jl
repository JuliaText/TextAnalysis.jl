"""
    ngramize(lang, tokens, n)

Compute the n-grams of `tokens` of order `n`.

# Example

```julia-repl
julia> ngramize(Languages.English(), ["To", "be", "or", "not", "to"], 3)
Dict{String, Int64} with 3 entries:
  "be or not" => 1
  "or not to" => 1
  "To be or"  => 1
```
"""
function ngramize(@nospecialize(lang::Language), words::Vector{T}, nlist::Integer...) where {T<:AbstractString}
    # `T === String` is known at compile time, so the return type is always `Dict{String,Int}`
    (T === String) && (length(nlist) == 1) && (first(nlist) == 1) && return onegramize(lang, words)

    n_words = length(words)

    tokens = Dict{String,Int}()

    for n in nlist
        for index in 1:(n_words-n+1)
            token = join(words[index:(index+n-1)], " ")
            tokens[token] = get(tokens, token, 0) + 1
        end
    end
    return tokens
end

ngramize(@nospecialize(lang::Language), str::AbstractString, n::Integer) = ngramize(lang, tokenize(lang, str), n)

"""
    onegramize(lang, tokens)

Create the unigrams dictionary for input tokens.

# Example

```julia-repl
julia> onegramize(Languages.English(), ["To", "be", "or", "not", "to", "be"])
Dict{String,Int64} with 5 entries:
  "or"  => 1
  "not" => 1
  "to"  => 1
  "To"  => 1
  "be"  => 2
```
"""
function onegramize(@nospecialize(lang::Language), words::Vector{T}) where {T<:AbstractString}
    tokens = Dict{T,Int}()

    for word in words
        tokens[word] = get(tokens, word, 0) + 1
    end

    return tokens
end
