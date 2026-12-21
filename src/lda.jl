##############################################################################
#
# LDA
#
##############################################################################

module Lda

mutable struct TopicBasedDocument
    topic::Vector{Int}
    text::Vector{Int}
    topicidcount::Vector{Int}
end
TopicBasedDocument(ntopics) = TopicBasedDocument(Vector{Int}(), Vector{Int}(), zeros(Int, ntopics))

mutable struct Topic
    count::Int
    wordcount::Dict{Int,Int}
end
Topic() = Topic(0, Dict{Int,Int}())

end

# Minimal progress display for Gibbs sampling.
# Output goes to `stderr` only when it is a terminal. The `isa` check gives the compiler
# a concrete IO type, so the code can be compiled by `juliac --trim`.
mutable struct LdaProgress
    const total::Int
    const enabled::Bool
    done::Int
    last_update::UInt64
end
LdaProgress(total::Int, enabled::Bool) = LdaProgress(total, enabled, 0, time_ns())

function _next!(p::LdaProgress)
    p.done += 1
    p.enabled || return nothing
    io = stderr
    io isa Base.TTY || return nothing
    now = time_ns()
    finished = p.done >= p.total
    if finished || now - p.last_update > 100_000_000  # update at most every 0.1 s
        p.last_update = now
        print(io, "\rLDA Gibbs sampling: ", p.done, "/", p.total, " iterations")
        finished && println(io)
    end
    return nothing
end

"""
    ϕ, θ = lda(dtm::DocumentTermMatrix, ntopics::Int, iterations::Int, α::Float64, β::Float64; kwargs...)

Perform [Latent Dirichlet allocation](https://en.wikipedia.org/wiki/Latent_Dirichlet_allocation).

# Arguments
- `dtm::DocumentTermMatrix`: Document-term matrix containing the corpus
- `ntopics::Int`: Number of topics to extract
- `iterations::Int`: Number of Gibbs sampling iterations
- `α::Float64`: Dirichlet distribution hyperparameter for topic distribution per document. 
  `α < 1` yields a sparse topic mixture, `α > 1` yields a more uniform topic mixture
- `β::Float64`: Dirichlet distribution hyperparameter for word distribution per topic.
  `β < 1` yields a sparse word mixture, `β > 1` yields a more uniform word mixture

# Keyword Arguments
- `showprogress::Bool`: Show the progress of Gibbs sampling when `stderr` is a terminal (default: `true`)

# Returns
- `ϕ`: `ntopics × nwords` sparse matrix of word probabilities per topic
- `θ`: `ntopics × ndocs` dense matrix of topic probabilities per document
"""
function lda(
    dtm::DocumentTermMatrix, ntopics::Int, iteration::Int,
    alpha::Float64, beta::Float64; showprogress::Bool=true
)

    number_of_documents, number_of_words = size(dtm.dtm)
    docs = [Lda.TopicBasedDocument(ntopics) for _ in 1:number_of_documents]
    topics = Vector{Lda.Topic}(undef, ntopics)
    for i in 1:ntopics
        topics[i] = Lda.Topic()
    end

    for wordid in 1:number_of_words
        nzdocs_idxs = nzrange(dtm.dtm, wordid)
        for docid in dtm.dtm.rowval[nzdocs_idxs]
            for _ in 1:dtm.dtm[docid, wordid]
                topicid = rand(1:ntopics)
                update_target_topic = topics[topicid]
                update_target_topic.count += 1
                update_target_topic.wordcount[wordid] = get(update_target_topic.wordcount, wordid, 0) + 1
                topics[topicid] = update_target_topic
                topic_base_document = docs[docid]
                push!(topic_base_document.topic, topicid)
                push!(topic_base_document.text, wordid)
                topic_base_document.topicidcount[topicid] += 1
            end
        end
    end

    probs = Vector{Float64}(undef, ntopics)

    # Gibbs sampling
    progress = LdaProgress(iteration, showprogress)
    for _ in 1:iteration
        for doc in docs
            for (i, word) in enumerate(doc.text)
                topicid_current = doc.topic[i]
                doc.topicidcount[topicid_current] -= 1
                topics[topicid_current].count -= 1
                topics[topicid_current].wordcount[word] -= 1
                document_lenth = length(doc.text) - 1

                for target_topicid in 1:ntopics
                    topicprob = (doc.topicidcount[target_topicid] + beta) / (document_lenth + beta * ntopics)
                    topic = topics[target_topicid]
                    wordprob = (get(topic.wordcount, word, 0) + alpha) / (topic.count + alpha * number_of_words)
                    probs[target_topicid] = topicprob * wordprob
                end
                normalize_probs = sum(probs)

                # select new topic
                select = rand()
                sum_of_prob = 0.0
                new_topicid = 1
                for (selected_topicid, prob) in enumerate(probs)
                    sum_of_prob += prob / normalize_probs
                    if select < sum_of_prob
                        new_topicid = selected_topicid
                        break
                    end
                end
                doc.topic[i] = new_topicid
                doc.topicidcount[new_topicid] = get(doc.topicidcount, new_topicid, 0) + 1
                topics[new_topicid].count += 1
                topics[new_topicid].wordcount[word] = get(topics[new_topicid].wordcount, word, 0) + 1
            end
        end
        _next!(progress)
    end

    # ϕ
    # topic x word sparse matrix.
    ϕ = spzeros(ntopics, number_of_words)
    θ = Matrix{Float64}(undef, ntopics, number_of_documents)
    for (docid, doc) in enumerate(docs), topicid in 1:ntopics
        θ[topicid, docid] = doc.topicidcount[topicid]
    end
    θ ./= sum(θ, dims=1)
    for topic in 1:ntopics
        t = topics[topic]
        for (word, count) in t.wordcount
            if 0 < t.count
                ϕ[topic, word] = count / t.count
            end
        end
    end
    return ϕ, θ
end
