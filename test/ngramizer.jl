
@testset "NGramizer" begin

    sample_text = "this is some sample text"
    tkns = TextAnalysis.tokenize(Languages.English(), sample_text)
    ngs = TextAnalysis.ngramize(Languages.English(), tkns, 1)
    @test isequal(ngs, Dict{String,Int}(
        "some" => 1,
        "this" => 1,
        "is" => 1,
        "sample" => 1,
        "text" => 1))
    ngs = TextAnalysis.ngramize(Languages.English(), tkns, 2)
    @test isequal(ngs, Dict{String,Int}(
        "this is" => 1,
        "sample text" => 1,
        "is some" => 1,
        "some sample" => 1))
    ngs = TextAnalysis.ngramize(Languages.English(), tkns, 1, 2)
    @test isequal(ngs, Dict{String,Int}(
        "this is" => 1,
        "is some" => 1,
        "some sample" => 1,
        "sample text" => 1,
        "this" => 1,
        "is" => 1,
        "some" => 1,
        "sample" => 1,
        "text" => 1))
end

@testset "ngramize returns Dict{String,Int}" begin
    words = ["To", "be", "or", "not", "to", "be"]
    @test TextAnalysis.ngramize(Languages.English(), words, 1) isa Dict{String,Int}
    @test TextAnalysis.ngramize(Languages.English(), words, 2) isa Dict{String,Int}
    @test TextAnalysis.ngramize(Languages.English(), words, 1, 2) isa Dict{String,Int}
    sub = split("To be or not to be")
    @test TextAnalysis.ngramize(Languages.English(), sub, 1) == TextAnalysis.ngramize(Languages.English(), words, 1)
    @test TextAnalysis.ngramize(Languages.English(), sub, 1) isa Dict{String,Int}
end
