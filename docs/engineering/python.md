# Python design and review

Japanese: [日本語](python-jp.md)

## 1. Validate at the boundary

In [minecraft_auth.py](../../minecraft_auth.py), treat decoded HTTP responses, keyring JSON, CLI/GUI selections and caller-supplied launch arguments as external data. Validate shape, required fields, types, ranges and domain constraints before use. Distinguish missing, empty, malformed and unknown values according to the existing contract. Do not accept a boolean as an integer merely because Python permits it. Keep explicitly supported defaults and failure behavior; a change to accepted wire data or stored schema requires a separate compatibility decision and tests.

Use object at an unvalidated JSON boundary; narrow with runtime checks and return a typed value. Type annotations, cast and NewType do not validate input. Confine Any to genuine third-party boundaries or existing code being migrated. Avoid unchecked casts, broad ignores and arbitrary coercion as fixes for type diagnostics. Keep service errors sanitized; never attach response bodies, headers, tokens, keyring contents or secret-bearing record representations to a diagnostic.

## 2. Model valid states and decisions

Use Literal or Enum for closed states/actions, TypedDict for known JSON shapes, NamedTuple or frozen dataclass for stable result records, and unions of different records when cases carry different data. Use NewType only where confusing equal-representation IDs would cause real errors; validate first. For Python 3.10, use an explicit exhaustive check or a compatible local Never/NoReturn helper where necessary; do not import typing.assert_never or other APIs unavailable in 3.10 without an approved compatibility solution.

Useful local candidates, not requirements to rewrite the module: validated account-record schema 1, parsed service results, cached-session/refresh/reauthentication decisions, CLI actions. Preserve the distinction between an empty Minecraft session after refresh rotation and a usable session. Prefer simple functions and existing representations when sufficient. Keep schema 1, saved account identity and documented CLI compatible unless a migration is explicitly approved; do not infer that typing the record changes its persisted shape.

## 3. Separate policy from effects without changing ordering

Keep validation, UUID normalization, expiry/response decisions and argument construction testable independently of network, clock, Secret Service, GUI and process execution. Pass the minimum validated data needed; inject a clock or narrowly scoped collaborator where tests benefit. Do not build a framework of wrappers around the single module without a concrete need.

Preserve these invariants in the existing implementation:
- First login validates the profile and cancellation before storage. Reauthentication must match the saved account; a transient service failure must not silently trigger a new login or replace the account.
- Preserve the deliberate refresh-token rotation write before downstream exchange. If saving fails, stop downstream work and launch; do not roll back to an already rotated credential. Verify the final profile identity before saving it. Preserve cache verification and expiry/polling semantics, including cancellation.
- Account operations stay under the existing ownership/permission-checked lock; release it and the D-Bus connection before launching the game. Keep the persistent default Secret Service collection contract, duplicate detection, save confirmation and no plaintext fallback. Status does not sign in; logout is local only.
- Preserve protected Java argument handoff, rejection of caller credential overrides, absolute executable requirement, Java-specific quoting, cleanup and exit status. Do not weaken credential isolation or replace it with shell interpolation, plaintext files or secret-bearing command lines. Keep UI messages locally authored and cancellation distinct from errors.

Recheck assumptions that may change before a write or launch; preserve short-circuiting, cleanup and error propagation. A pure plan is not proof that an external action succeeded.

## 4. Review and prove behavior

| Changed responsibility | Existing evidence to inspect / extend |
| --- | --- |
| Authentication responses, polling and error handling | tests/test_auth.py: device pending/slowdown/expiry, HTTP error redaction, sanitized unexpected errors |
| Storage, profile and refresh decisions | tests/test_auth.py covers required and extra fields, duplicate rejection with a mock collection, first-login validation, cancellation/mismatch, rotation before downstream failure, save failure, cached session, transient and revoked refresh. tests/keyring.py checks a disposable persistent keyring, one item after rotation, a locked collection and no plaintext fallback. |
| Lock, launch and quoting | tests/test_auth.py: lock and release, real Java argument/exit-code probe, override rejection; tests/ArgumentProbe.java |
| Desktop messages and cancellation | tests/gui.py under Xvfb; synthetic inputs only |

Review both successful and rejected input, missing/wrong-type fields, time boundaries, cancellation, failure before/after persistence, and resource release. Test the actual affected path, not only a mocked happy path. New test cases must use synthetic data and isolate environment, network and credential store. Explicitly distinguish current coverage from proposed coverage.

Ruff targets py310 (E/F/I/UP/B/S/ANN with the existing scoped exceptions). Pyright uses Python 3.10 and standard mode for `minecraft_auth.py` and `tests`, with strict mode for `tests/gui.py`, `tests/keyring.py` and `tests/test_auth.py`. Retain coverage of new source and test files in the configured checks and Nix filesets. Keep global settings intact in unrelated changes. See [CI checks](ci.md) and [Nix design and review](nix.md). Report any unverified real-account, platform or GUI coverage.
