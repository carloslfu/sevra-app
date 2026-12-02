/// Model output as Inkling 2 writes it (Splash 1.7.5's `INKLING2` format), for checks that
/// feed a grammar or parser what the model would write.
enum ModelOutput {
  /// A reasoning block. Sevra's grammars have the model reason first, always.
  static func reasoned(_ text: String) -> String {
    "<|message_model|><|content_thinking|>" + text + "<|end_message|>"
  }
  /// A block of the answer's text.
  static func text(_ text: String) -> String {
    "<|message_model|><|content_text|>" + text + "<|end_message|>"
  }
  /// A call of `name` with its arguments object, written as JSON with its keys sorted.
  static func call(_ name: String, _ arguments: String) -> String {
    "<|message_model|>\(name)<|content_invoke_tool_json|>{\"name\":\"\(name)\",\"args\":"
      + arguments + "}<|end_message|>"
  }
}
