#!/usr/bin/env python3
"""Generate exact native-mask goldens with pinned Splash reference Python only."""
import argparse
import hashlib
import importlib.metadata
import json
from pathlib import Path
import subprocess
import sys
from splash_reference_identity import verify
from splash_mask_trees import chain, step, tree

ROOT = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("model", type=Path)
parser.add_argument("--write", action="store_true")
args = parser.parse_args()
pin = json.loads((ROOT / "integration/splash.json").read_text())
upstream = verify(ROOT, args.model)
assert importlib.metadata.version("llguidance") == "1.8.0"
sys.path.insert(0, str(upstream))
from transformers import AutoTokenizer
from server.chat_format import INKLING2
from server.constraints import ConstraintFactory
from server.protocol import NO_PARENT
from server.tool_schema import json_grammar, tool_grammar, normalize_tools

tokenizer = AutoTokenizer.from_pretrained(str(args.model.resolve()), local_files_only=True)
from server.protocol import ReadyEvent
# CPU fixture contract; live qualification separately validates actual Ready metadata.
ready = ReadyEvent(1, 32768, False, 201024, 33, (200006,))
factory = ConstraintFactory(ConstraintFactory.table(tokenizer, INKLING2, ready.vocabulary_size), ready)
simple = {"type": "object", "properties": {"answer": {"const": "ready"}},
          "required": ["answer"], "additionalProperties": False}
rich = {"type": "object", "properties": {"label": {"type": "string"}, "values": {
    "type": "array", "items": {"type": ["number", "boolean", "null"]}}},
    "required": ["label", "values"], "additionalProperties": False}
tools = [{"type": "function", "function": {"name": "find_evidence", "strict": True,
    "parameters": {"type": "object", "properties": {"query": {"type": "string"},
    "limit": {"type": "integer"}}, "required": ["query", "limit"], "additionalProperties": False}}}]
_, policy = normalize_tools(tools, "required", False)
# Splash #790: under an array of at most three arrays of at most two integers, after "[[1" the
# branches ",2],[3" and "],[2,3" each end inside an integer after as many lexemes, but only the
# first lets a "," follow. A walk that rolls back leaves the second branch's mask cached.
nested = {"type": "array", "maxItems": 3,
          "items": {"type": "array", "maxItems": 2, "items": {"type": "integer"}}}
# Inkling 2 frames an answer's text, and opens its reasoning itself (Splash's INKLING2 format).
TEXT_OPEN, CLOSE = "<|message_model|><|content_text|>", "<|end_message|>"
cases = [
    ("json", json_grammar(simple, False, chat_format=INKLING2), TEXT_OPEN + '{"answer":"ready"}' + CLOSE),
    ("unicode", json_grammar(rich, False, chat_format=INKLING2),
     TEXT_OPEN + '{"label":"Bogotá, 日本語, 🧮 and \\"quote\\"","values":[1.25,-2,true,null]}' + CLOSE),
    ("reasoning_json", json_grammar(simple, False, chat_format=INKLING2),
     '<|message_model|><|content_thinking|>The requested value is ready.<|end_message|>\n\n'
     + TEXT_OPEN + '{"answer":"ready"}' + CLOSE),
    ("strict_tool", tool_grammar(policy, False, chat_format=INKLING2),
     '<|message_model|>find_evidence<|content_invoke_tool_json|>'
     '{"name":"find_evidence","args":{"query":"invoice 1042","limit":4}}<|end_message|>'),
    ("issue_790", json_grammar(nested, False, chat_format=INKLING2), TEXT_OPEN + "[[1,2],[3]]" + CLOSE),
]


def issue_790_steps(constraint, tokens, index):
    """The #790 tree after "[[", and after "[[1,2],[3" a mask for the "," the retained branch
    admits."""
    encode = lambda text: tokenizer.encode(text, add_special_tokens=False)
    retained, other = encode("1,2],[3"), encode("],[2,3")
    frame = encode(TEXT_OPEN)
    if tokens[:index] == frame + encode("[["):
        assert tokens[index:index + len(retained)] == retained
        simulation = retained + other
        parents = chain(retained, NO_PARENT) + [0] + list(range(len(retained), len(simulation) - 1))
        return [step(constraint, tokens[:index], simulation, parents)]
    if tokens[:index] == frame + encode("[[1,2],[3"):
        return [step(constraint, tokens[:index], encode(","), [NO_PARENT])]
    return []

result = []
for name, grammar, output in cases:
    tokens = tokenizer.encode(output, add_special_tokens=False)
    constraint = factory.create(grammar)
    steps = []
    for index in range(len(tokens) + 1):
        if index:
            constraint.commit(tokens[index-1:index])
        simulation = tokens[index:index+8]
        steps.append(step(constraint, tokens[:index], simulation, chain(simulation, NO_PARENT)))
        shape = tree(factory, grammar, tokens, index, ready, NO_PARENT)
        if shape:
            steps.append(step(constraint, tokens[:index], *shape))
        if name == "issue_790":
            steps += issue_790_steps(constraint, tokens, index)
    constraint.finish()
    assert constraint.matcher.is_accepting()
    for eos in ready.stop_token_ids:
        terminated = factory.create(grammar)
        terminated.commit(tokens)
        terminated.finish()
        terminated.commit([eos])
        terminated.finish()
        assert terminated.matcher.is_accepting()
    invalid = factory.create(grammar)
    for simulation in [[ready.vocabulary_size], [tokens[0], ready.vocabulary_size, 1],
                       tokenizer.encode("incorrect", add_special_tokens=False)[:8]]:
        steps.insert(0, step(invalid, [], simulation, chain(simulation, NO_PARENT)))
    result.append({"name": name, "grammar": grammar, "type": "lark" if isinstance(grammar, str) and grammar.startswith("%llguidance") else "llguidance",
                   "output": output, "tokens": tokens, "steps": steps})
import struct
vocabulary = []
for token in range(ready.vocabulary_size):
    value = factory.tokenizer.decode_bytes([token])
    if factory.tokenizer.is_special_token(token):
        value = b'\xff' + value
    vocabulary.append(value)
lengths = b''.join(struct.pack('<I', len(x)) for x in vocabulary)
vocabulary_hash = hashlib.sha256(lengths + b''.join(vocabulary)).hexdigest()
text = json.dumps({"schemaVersion": 1, "splashCommit": pin["commit"], "llguidance": "1.8.0", "byteVocabularySHA256": vocabulary_hash, "cases": result}, ensure_ascii=False, indent=2) + "\n"
path = ROOT / "IntegrationTests/Grammar/fixtures.json"
if args.write:
    path.write_text(text)
elif path.read_text() != text:
    raise RuntimeError("Native grammar reference fixture changed")
print(json.dumps({"cases": len(result), "maskRequests": sum(len(x["steps"]) for x in result),
                  "treeRequests": sum(s["parents"] != chain(s["simulation"], NO_PARENT)
                                      for x in result for s in x["steps"])}))
