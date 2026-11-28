import SevraCore
import SevraSplash
import SevraSplashText

/// Bounded request policies, not a user preference. Excel translation/review have a separate allowance.
/// Inkling 2 reasons on every turn, briefly even at effort none, so every request reasons first
/// (the grammar's `think` rule) and each policy is the effort the template tells the model and
/// the most reasoning tokens the engine lets it write, after which it closes the reasoning.
package enum NativeReasoning: Int, Sendable {
  case off = 0
  case bounded64 = 64
  case bounded128 = 128
  case bounded512 = 512
  case bounded2048 = 2048

  package var enabled: Bool { self != .off }
  package var effort: SplashReasoningEffort {
    switch self {
    case .off: .none
    case .bounded64: .minimal
    case .bounded128: .low
    case .bounded512: .medium
    case .bounded2048: .high
    }
  }
  /// The reasoning's tokens, its opening tags included. Off still leaves the short reasoning
  /// the model writes at effort none.
  package var tokens: Int { max(rawValue, 64) }

  package func budget(outputTokens: Int) throws -> SplashWire.Thinking {
    try require(
      outputTokens >= tokens + 4 + 256, "context_limit",
      "This request has insufficient space for bounded reasoning and a complete tool response.")
    return thinking
  }

  /// The engine's reasoning budget for this policy, for a reply that leaves room for it.
  package var thinking: SplashWire.Thinking {
    // Under grammar masks, the native engine waits for a complete UTF-8 character before
    // selecting the close. Reserve three continuation-byte tokens plus the close before the tool
    // allowance. The total output limit still bounds the whole response, including that small
    // overrun. The reasoning's close, `<|end_message|>`, is the first one the reply writes.
    let close = SplashTextFrontend.Tag.endMessage
    return .init(tokens: UInt32(tokens), end: [close], alsoEnds: close)
  }

  /// The tokens of the reasoning, up to its close.
  package func generatedTokens(_ tokens: [UInt32]) throws -> Int {
    guard let end = tokens.firstIndex(of: SplashTextFrontend.Tag.endMessage) else {
      throw SevraError("reasoning_incomplete", "Reasoning did not close before the tool response.")
    }
    return end
  }
}
