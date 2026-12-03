using DataStructures

"""
$(TYPEDSIGNATURES)

Create a conditional distribution counter, which is used by score functions to 
calculate conditional frequency distributions.
"""
function counter2(data, min::Integer, max::Integer)
    data = everygram(data, min_len=min, max_len=max)
    data = split.(data)
    # A fresh accumulator is created for every new context
    temp_lm = DefaultDict{String,Accumulator{String,Int}}(() -> counter(String))
    for i in eachindex(data)
        history, word = data[i][begin:end-1], data[i][end]
        temp_lm[join(history, " ")][word] += 1
    end
    return temp_lm
end
