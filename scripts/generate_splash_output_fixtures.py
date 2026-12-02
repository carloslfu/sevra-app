#!/usr/bin/env python3
"""Freeze output behavior from pinned Splash; development-only Python."""
import argparse
import importlib.metadata
import json
from pathlib import Path
import random
import sys
from splash_reference_identity import verify

ROOT = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("model", type=Path)
parser.add_argument("--write", action="store_true")
args = parser.parse_args()
source = verify(ROOT, args.model)
assert importlib.metadata.version("tokenizers") == "0.22.2"
assert importlib.metadata.version("transformers") == "5.15.1"
sys.path.insert(0, str(source))
from transformers import AutoTokenizer
from server.backend import CallbackStreamer
from server.chat_format import INKLING2
from server.output import ReasoningSplitter, StreamingToolCallProjector, unmark
from server.tool_schema import normalize_tools

tokenizer = AutoTokenizer.from_pretrained(str(args.model.resolve()), local_files_only=True)
def encode(text):
    return tokenizer.encode(text, add_special_tokens=False)

# Every raw byte can be represented by a single BPE vocabulary item.
byte_chars = list(range(33, 127)) + list(range(161, 173)) + list(range(174, 256))
mapping = dict(zip(byte_chars, byte_chars))
for byte in range(256):
    if byte not in mapping:
        mapping[byte] = 256 + len([x for x in range(byte) if x not in byte_chars])
def raw(data):
    return [tokenizer.convert_tokens_to_ids(chr(mapping[byte])) for byte in data]
END = tokenizer.convert_tokens_to_ids("<|end_message|>")

samples = [
    ("plain", encode("Inventory is 18.\n\nCost: $12.40."), []),
    ("unicode", encode("Bogotá 日本語 العربية 🧮 👩🏽‍💻 café"), []),
    ("bytewise_unicode", raw("cafe\u0301 日本語 🧮 👩🏽‍💻\r\n".encode()), []),
    ("tool_markers", encode('<|message_model|><|content_thinking|>Consider<|end_message|><|message_model|>search<|content_invoke_tool_json|>{"name":"search","args":{"query":"quote"}}<|end_message|>'), []),
    ("special_tokens", encode("before<|message_user|><|endoftext|><|content_model_end_sampling|>after<|unused_200054|>"), []),
    ("padded_tokens", encode("before") + [201023] + encode("after"), []),
    ("unfinished_utf8", raw(b"ok\xf0\x9f"), []),
    ("invalid_utf8", raw(b"\xff\xc0\xaf\xed\xa0\x80\xe0\x80\xaf\xf4\x90\x80\x80END"), []),
    ("replacement_middle", raw("A\ufffdB".encode()), []),
    ("replacement_end", raw("A\ufffd\ufffd".encode()), []),
    ("partial_stop", raw(b"answer ST"), ["STOP"]),
    ("complete_stop", raw(b"answer STOP hidden"), ["STOP"]),
    ("overlap_stop", raw(b"answer abcdef hidden"), ["abcd", "abc"]),
    ("unicode_stop", raw("antes 🧮 después".encode()), ["🧮"]),
    ("canonical_stop", raw("cafe\u0301 end".encode()), ["café"]),
    # A tag spelled with ordinary tokens is marked; a tag's own token is not (Splash 1.7.5).
    ("spelled_tags", raw(b"Quote <|end_message|> and <|content_text|>, then <|mess") + [END] + raw(b" after <"), []),
    ("spelled_tag_stop", raw(b"say <|end_message|> then STOP hidden"), ["STOP"]),
    ("tag_after_partial_utf8", raw(b"ok\xf0\x9f") + [END] + raw(b"x"), []),
    ("tag_then_stop", raw(b"a <") + [END] + raw(b" STOP z"), ["STOP"]),
    ("empty", [], []),
]
rng = random.Random(42)
for i in range(48):
    samples.append((f"bytes_{i}", raw(bytes(rng.randrange(256) for _ in range(96))), []))
for i in range(16):
    samples.append((f"tokens_{i}", [rng.randrange(201024) for _ in range(64)], []))

cases = []
for name, tokens, stops in samples:
    emitted = []
    stream = CallbackStreamer(tokenizer, emitted.append, stop_sequences=stops, tags=INKLING2.tags)
    deltas = []
    for token in tokens:
        start = len(emitted)
        stream.put_tokens([token])
        deltas.append("".join(emitted[start:]))
    start = len(emitted)
    stream.end()
    cases.append(dict(name=name, tokens=tokens, stops=stops, deltas=deltas,
                      tail="".join(emitted[start:]), output="".join(emitted), matchedStop=stream.stop_sequence))
parameters = {
    "query": ["string"], "limit": ["integer"], "amount": ["number"], "enabled": ["boolean"],
    "metadata": ["object"], "tags": ["array"], "nothing": ["null"],
    "text_or_count": ["string", "integer"], "text_or_flag": ["string", "boolean"],
}
definitions = [{"type": "function", "function": {"name": "find_evidence", "parameters": {
    "type": "object", "properties": {k: {"type": v if len(v) > 1 else v[0]} for k, v in parameters.items()},
    "required": [], "additionalProperties": False}}}]
_, policy = normalize_tools(definitions, "auto", True)
M, T, TH, E, J = '<|message_model|>', '<|content_text|>', '<|content_thinking|>', '<|end_message|>', '<|content_invoke_tool_json|>'
def call(arguments, close=True, name='find_evidence'):
    return M + name + J + '{"name":"' + name + '","args":' + arguments + '}' + (E if close else '')
def text(value):
    return M + T + value + E
one = call('{"limit":4,"query":"invoice 1042"}')
output_samples = [
    ("plain", text("A plain answer.\n"), False, True),
    ("no_tools", one, False, False),
    ("one_call", one, False, True),
    ("empty_arguments", call('{}'), False, True),
    ("empty_parameter", call('{"query":""}'), False, True),
    ("two_calls", one + '\n\n' + call('{"query":"supplier quote"}'), False, True),
    ("framing", ' \n' + one + '\n \t', False, True),
    ("text_call_text", text('Looking.') + one + text('Found it.'), False, True),
    ("no_close", call('{"query":"quote"}', False), False, True),
    ("typed", call('{"amount":1.25,"enabled":true,"limit":-2,"metadata":{"name":"Bogotá 🧮","flag":false},"nothing":null,"tags":["a",2,null]}'), False, True),
    ("spaced", call('{ "limit" : 4 , "query" : "spaced" }'), False, True),
    ("string_literals", call('{"query":"\\"true\\"\\nFalse\\n1.25"}'), False, True),
    ("union_integer", call('{"text_or_count":1}'), False, True),
    ("union_float", call('{"text_or_count":1.0}'), False, True),
    ("union_boolean", call('{"text_or_flag":true}'), False, True),
    ("union_string", call('{"text_or_count":"quote"}'), False, True),
    ("unicode_argument", call('{"query":"cafe\u0301 日本語 👩🏽‍💻\\nquote \\\""}'), False, True),
    ("escaped_argument", call('{"query":"tab\\tline\\u00e9\\ud83e\\uddee"}'), False, True),
    ("reasoning_answer", M + TH + 'Check the stock.' + E + text('18 units.'), False, True),
    ("reasoning_tool", M + TH + 'Look for evidence.' + E + one, False, True),
    ("reasoning_returns", text('First.') + M + TH + 'Again.' + E + text('Second.'), False, True),
    ("reasoning_open", M + TH + 'Still considering <|mess', False, True),
    ("stray_close", E + text('Ready.') + E, False, True),
    ("tool_error", M + '<|content_tool_error|>' + 'Failed.' + E, False, True),
    ("structured", text('{"text":"ready"}'), True, True),
    ("structured_reasoning", M + TH + 'Plan.' + E + text('{"text":"ready"}'), True, False),
    ("partial_tag_text", M + T + 'Literal <|mess', False, True),
    ("whitespace", '\n \t', False, True),
    ("no_tools_reasoning", M + TH + 'Think.' + E + text('Answer.'), False, False),
    ("empty", '', False, True),
    # As the stream marks a tag the model spelled (Splash 1.7.5): text, reasoning and arguments.
    ("spelled_tags", M + TH + 'Quote <\ufdd0|end_message|>.' + E + text('Say <\ufdd0|content_text|>.'), False, True),
    ("spelled_tag_argument", call('{"query":"<\ufdd0|end_message|> x"}'), False, True),
]
projections = []
for name, output, structured, has_tools in output_samples:
    splitter = ReasoningSplitter(False, tool_calls=has_tools, chat_format=INKLING2)
    projector = StreamingToolCallProjector(policy if has_tools else None, 'fixture', structured, INKLING2.call_syntax, INKLING2.think_close)
    reasoning = []
    def accept(parts):
        for kind, text in parts:
            if kind == 'reasoning_content':
                reasoning.append(text)
            else:
                projector.put(text)
    for char in output:
        accept(splitter.put(char))
    accept(splitter.finish())
    content, calls_out, _ = projector.finish(False)
    # Without the marks, as Splash's server returns them (unmark).
    content, calls_out = unmark(content), unmark(calls_out)
    projections.append(dict(name=name, output=output, structured=structured, tools=has_tools,
                            text=content, reasoning=unmark(''.join(reasoning)), calls=[
        dict(name=c['function']['name'], arguments=json.loads(c['function']['arguments'])) for c in calls_out]))
data = dict(schemaVersion=1, upstreamCommit=json.loads((ROOT / "integration/splash.json").read_text())["commit"],
            tokenizers="0.22.2", transformers="5.15.1", decoders=cases,
            tools=[dict(name='find_evidence', parameters=parameters)], projections=projections)
path = ROOT / "IntegrationTests/Text/output-fixtures.json"
text = json.dumps(data, ensure_ascii=False, indent=2) + "\n"
if args.write:
    path.write_text(text)
elif path.read_text() != text:
    raise RuntimeError("Pinned reference output fixtures changed")
print(json.dumps({"decoderCases": len(cases), "projectionCases": len(projections)}))
