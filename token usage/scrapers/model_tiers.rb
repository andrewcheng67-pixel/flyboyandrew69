# Heavy / mid / light model tiers (Peter, 28-Dec-2026: "let us know which models are in each, and Andrew will show how the token usage mixes between them").
#   OpenAI and Anthropic  Robin Zhu's list, 29-Dec-2026: Astra/Sol/Fable/Opus vs. Terra/Sonnet vs. Luna/Haiku. Older GPT models have no such name and stay out.
#   Open-weight           OUR PROPOSAL, for Robin to check: where the model sits in its own lab's lineup.
#     Light  the lab's small, fast version (Flash, Lite, Mini, Nano, Lightning, Air, Small) or a model of roughly 40B parameters or less
#     Mid    a standard or mid-size model that the same lab sells below a Pro or Ultra version
#     Heavy  the lab's top model: Pro, Ultra, Large, or the full-size model where the lab has no Pro version (GLM, Kimi, Tencent Hy, MiniMax M, Step)
module Tiers
  CLOSED = { 'heavy' => /astra|\bsol\b|-sol|fable|opus/, 'mid' => /terra|sonnet/, 'light' => /luna|haiku/ }.freeze
  LIGHT = /flash|lite|mini(?!max)|nano|lightning|-air|small|tiny|-xs|laguna-s|gemma|nemo\z|gpt-oss-20b|embed|decider|llama-3\.[12]-(1|3|8)b|(^|[-\/])([1-9]|[1-3]\d)b(-|\z)/.freeze
  MID = /mimo-v2(\.\d)?(-omni)?\z|super|gpt-oss-120b|laguna-m|inkling-2\z|-80b|-70b|-72b|medium/.freeze
  def self.closed(model)
    return nil unless model =~ /\A(openai|anthropic)\// && model !~ /gpt-oss/
    t = CLOSED.find { |_, rx| model.split('/').last =~ rx }
    t && t[0]
  end
  def self.open(model)
    m = model.sub(/:free\z/, '')
    return 'light' if m =~ LIGHT && m !~ /nemotron-3(\.\d)?-(super|ultra)/
    m =~ MID ? 'mid' : 'heavy'
  end
end
