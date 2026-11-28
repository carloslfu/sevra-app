"""Development-only worker around the unchanged pinned Splash frontend/backend.

No HTTP listener. JSON stdin/stdout is benchmark orchestration, not a product API.
"""
import copy
import json
from pathlib import Path
import sys
import time

ROOT = Path(__file__).resolve().parents[1]


def emit(value):
    print(json.dumps(value, ensure_ascii=False), flush=True)


def required_first(value):
    if isinstance(value, list):
        return [required_first(v) for v in value]
    if not isinstance(value, dict):
        return value
    result = {k: required_first(v) for k, v in value.items()}
    if 'properties' in result:
        props = result['properties']
        names = [k for k in result.get('required', []) if k in props]
        names += sorted(k for k in props if k not in names)
        result['properties'] = {k: props[k] for k in names}
    return result


def workbook_grammar(grammar):
    """Apply the workbook's nested property order without changing its prompt."""
    if grammar.startswith('{'):
        container = json.loads(grammar)
        for item in container['grammars']:
            item['lark_grammar'] = workbook_grammar(item['lark_grammar'])
        return json.dumps(container, separators=(',', ':'))
    decoder = json.JSONDecoder()
    pieces = []
    remaining = grammar
    while '%json ' in remaining:
        prefix, remaining = remaining.split('%json ', 1)
        schema, end = decoder.raw_decode(remaining)
        pieces.append(prefix + '%json ' + json.dumps(required_first(schema), separators=(',', ':')))
        remaining = remaining[end:]
    return ''.join(pieces) + remaining


def diagnostic_settings(config):
    """Validate evaluation-only observation controls before model startup."""
    mode = config.get('diagnosticMaskMode', 'hash')
    if mode not in ['hash', 'delay']:
        raise ValueError('Unknown diagnostic mask mode')
    delay = config.get('diagnosticMaskDelaySeconds', 0)
    if not isinstance(delay, (float, int)) or isinstance(delay, bool) or not 0 <= delay <= 0.01:
        raise ValueError('Invalid diagnostic mask delay')
    if mode == 'hash' and delay != 0:
        raise ValueError('A delay requires the explicit delay diagnostic mode')
    if mode == 'delay' and (not config.get('diagnosticMasks') or delay <= 0):
        raise ValueError('A delay requires enabled diagnostics and a positive interval')
    return mode, delay


def main():
    import os
    import base64
    import dataclasses
    import hashlib
    import struct
    config = json.loads(Path(sys.argv[1]).read_text())
    mask_mode, delay = diagnostic_settings(config)
    from splash_reference_identity import verify
    sys.path.insert(0, str(verify(ROOT, Path(config['assembly']) / 'tokenizer')))
    lease = None
    if config.get('workerOwnsLease'):
        import fcntl
        lease = (Path.home() / 'Library/Application Support/Sevra/inference.lock').open('a+')
        fcntl.flock(lease.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
    began = time.monotonic()
    from transformers import AutoTokenizer
    from server.backend import NativeBackend
    from server.chat_format import INKLING2
    from server.chat_templates import ChatTemplates
    from server.constraints import ConstraintFactory, validate_tokenizer, check_capabilities
    from server.frontend import Frontend
    from server.runtime import MultiplexedRuntime
    from server.server import FrontendHandler
    from server.thinking import ThinkingCodec
    from server import protocol as wire
    from server.dialects.responses import ResponseStore

    class WorkbookConstraintFactory(ConstraintFactory):
        def create(self, grammar, **kwargs):
            # Match Sevra's declared nested schema order only at the grammar
            # boundary. Reordering the request also changes its chat prompt.
            normalized = workbook_grammar(grammar)
            if config.get("diagnosticMasks"):
                self.last_grammar = normalized
            return super().create(normalized, **kwargs)

    class ObservedBackend(NativeBackend):
        # Observation only; all preparation, admission, masks, decoding,
        # finalization and tool validation remain upstream code.
        def _generation_request(self, job):
            if config.get('diagnosticRequestCacheIsolation'):
                self.cache_sequence = getattr(self, 'cache_sequence', 0) + 1
                # I2 isolates raw wire cache identity only. The unchanged
                # frontend's string hashing is outside this diagnostic.
                job.cache_salt = (0x5345565241493200 << 64) | self.cache_sequence
            request = super()._generation_request(job)
            if config.get('workflowQualification'):
                frame = dataclasses.replace(request.frame, request_id=1,
                    absolute_deadline_unix_micros=1, remaining_deadline_micros=180_000_000)
                self.request_frame = base64.b64encode(wire.serialize_message(frame)).decode('ascii')
            return request

        def _mask_provider(self, job):
            provide = super()._mask_provider(job)
            if provide is None or not config.get('diagnosticMasks'):
                return provide
            def observed(event):
                masks = provide(event)
                if mask_mode == 'delay':
                    time.sleep(delay)
                    return masks
                committed = list(self.tokens)
                width = event.words_per_mask * 4
                for index in range(len(event.simulation_tokens) + 1):
                    prefix = committed + list(event.simulation_tokens[:index])
                    prefix_bytes = struct.pack('<' + 'I' * len(prefix), *prefix)
                    row = masks[index * width:(index + 1) * width]
                    self.mask_trace.append({'tokenCount': len(prefix),
                        'committedCount': len(committed), 'simulationTokens': list(event.simulation_tokens[:index]),
                        'prefixSHA256': hashlib.sha256(prefix_bytes).hexdigest(),
                        'maskSHA256': hashlib.sha256(row).hexdigest()})
                return masks
            return observed

        def _on_event(self, state, event):
            if isinstance(event, wire.TokensEvent):
                if self.first_token is None:
                    self.first_token = time.monotonic()
                self.tokens.extend(event.tokens)
            return super()._on_event(state, event)

    class Collector:
        collect = FrontendHandler.collect
        _finalize_content = FrontendHandler._finalize_content

        def next_event(self, job, on_idle=None):
            kind, value = job.events.get(timeout=max(0.001, job.deadline - time.monotonic()))
            if kind == 'error':
                raise value
            return kind, value

    tokenizer = AutoTokenizer.from_pretrained(
        str(Path(config['assembly']) / 'tokenizer'), local_files_only=True, trust_remote_code=False)
    validate_tokenizer(tokenizer, INKLING2)
    templates = ChatTemplates(tokenizer)
    runtime = MultiplexedRuntime([
        config['engine'], 'serve-native', config['assembly'], str(config['contextTokens']),
        str(config['memoryBytes']), '--persistent-cache', 'off', '--idle-sleep', 'allow',
        '--verify-rows', 'all', '--kv-format', 'int8', '--state-format', 'fp32', '--ane', 'on',
        '--activations', config.get('activations', 'bf16')], startup_timeout=360, pending_limit=64)
    backend = ObservedBackend(runtime, tokenizer, request_logger=lambda *args, **kw: None)
    try:
        runtime.wait_ready()
        served = runtime.capabilities
        check_capabilities(tokenizer, INKLING2, served)
        frontend = Frontend(tokenizer, backend, 'benchmark', 180,
            constraint_factory=WorkbookConstraintFactory(tokenizer, served), chat_templates=templates,
            chat_format=INKLING2, thinking_codec=ThinkingCodec(), response_store=ResponseStore())
        emit({'ready': True, 'pid': os.getpid(), 'helperPID': runtime._process.pid,
              'setupSeconds': time.monotonic() - began})
        for line in sys.stdin:
            command = json.loads(line)
            if command.get('op') == 'close':
                backend.close()
                emit({'closed': True})
                break
            index = command.get('case', -1)
            # Development-only whole-workbook harness supplies the live host
            # envelope. The frozen R1 case path remains unchanged.
            case = ({'id': command['id'], 'body': command['body']}
                    if command.get('op') == 'workflow' else config['cases'][index])
            body = copy.deepcopy(case['body'])
            started = time.monotonic()
            job = frontend.prepare(body, deadline=started + 180)
            if command.get('op') == 'workflow' and len(job.prompt_tokens) > 24000:
                raise ValueError('Workflow qualification exceeds its declared 24000-token prompt bound')
            if 'expectedPrompt' in case and (list(job.prompt_tokens) != case['expectedPrompt']
                    or job.generation_prompt_tokens != case['expectedGenerationTokens']):
                raise ValueError('Historical request prompt differs before inference')
            prepared = time.monotonic()
            backend.tokens, backend.first_token, backend.mask_trace = [], None, []
            backend.submit(job)
            collected = Collector().collect(job)
            elapsed = time.monotonic() - started
            result = collected.result
            calls = [{'name': c['function']['name'],
                      'arguments': json.loads(c['function']['arguments'])}
                     for c in collected.tool_calls]
            emit({'case': index, 'id': case['id'], 'completeSeconds': elapsed,
                  'prepareSeconds': prepared - started,
                  'firstTokenSeconds': None if backend.first_token is None else backend.first_token - started,
                  'engineRequestSeconds': result.request_wall_ms / 1000,
                  'prefillSeconds': result.start_to_first_token_ms / 1000,
                  'decodeSeconds': result.first_token_to_done_ms / 1000,
                  'promptTokens': job.prompt_tokens, 'generationTokens': job.generation_prompt_tokens,
                  'matchedPromptTokens': result.cache.matched_tokens,
                  'deduplicatedKVTokens': result.cache.deduplicated_tokens,
                  'diagnosticRequestCacheIsolation': config.get('diagnosticRequestCacheIsolation', False),
                  'tokens': backend.tokens, 'text': collected.content,
                  **({'requestFrame': backend.request_frame} if config.get('workflowQualification') else {}),
                  **({'maskTrace': backend.mask_trace, 'grammar': frontend.constraint_factory.last_grammar}
                     if config.get('diagnosticMasks') and mask_mode == 'hash'
                     and config.get('diagnosticEmitMasks', True) else {}),
                  'reasoning': collected.reasoning, 'calls': calls,
                  'finish': {'stop': 0, 'length': 1, 'cancelled': 2}[result.reason],
                  'bounded': result.bounded, 'drafted': result.drafted_tokens,
                  'accepted': result.accepted_draft_tokens,
                  # R1 samples status on both sides after request timing. W1's
                  # native app path does not issue it; adding an unused probe
                  # here changes command history and complete bridge latency.
                  **({} if config.get('workflowQualification') else {'status': backend.status()})})
    finally:
        backend.close()


if __name__ == '__main__':
    try:
        main()
    except BaseException as error:
        emit({'error': str(error)})
        raise
