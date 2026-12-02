# E2EE `enc:v2:` envelope

Read compatibility for OpenTodo's timestamp-bound ciphertext. **OTDA still writes
`enc:v1:`**; this document is the switch-over reference for the release that
changes writes.

## Format

```text
v1: "enc:v1:" + b64url( nonce(12) || AES-256-GCM(plaintext) || tag(16) )
    AAD = utf8(entity + "\0" + entityId + "\0" + field)

v2: "enc:v2:" + b64url( stamp(8, big-endian) || nonce(12) || AES-256-GCM(plaintext) || tag(16) )
    AAD = utf8("opentodo/e2ee/v2\0" + entity + "\0" + entityId + "\0" + field + "\0") || stamp
```

The **stamp** is the operation timestamp (`ts`) that carries the value. A v2
ciphertext is only valid with the operation whose `ts` equals that stamp. Replays
under an earlier or later operation, a moved field, a corrupted tag and a v2 body
labelled v1 all fail decryption.

## Where it lives

| File | Responsibility |
| --- | --- |
| `lib/src/e2ee/crypto.dart` | `prefixV2`, `encryptValueV2`, v2 branch in `decryptValue`; v2 AAD and 8-byte stamp. |
| `lib/src/e2ee/session.dart` | `open(..., ts:)`, `openOp` reads `op['ts']`; `openLocalReplica` reads the stored row's `ts`. |
| `test/e2ee_crypto_test.dart` | OpenTodo's v2 vectors, mismatched-stamp refusal and missing-stamp refusal. |

`seal()` and every outgoing write still call `encryptValue` (v1). `encryptValueV2`
exists and is tested but is **not called by production code**.

## Why read-only first

OpenTodo 1.12+ says its apps still write v1; a later release switches them to v2
and rewrites existing values. If OTDA switches writes first, older OpenTodo
clients that only read v1 could show `[Cannot decrypt]`. The safe order is:

1. Read v1 + v2 (this change).
2. Wait for OpenTodo's write switch.
3. Switch OTDA's `seal` path to `encryptValueV2`.
4. Re-encrypt existing values only when upstream does, or as an explicit migration.

## Switching writes later

- Pass the operation timestamp into the seal path. The sync engine already knows
  the op `ts`; `seal` currently takes only entity/id/field/value, so add `int ts`.
- Replace `encryptValue(...)` with `encryptValueV2(..., ts: op.ts)` in `seal`.
- Keep the v1 decrypt branch indefinitely: old rows, backups and older devices
  still hold v1.
- A v2 value must be rejected when the incoming op's `ts` differs; do not
  "repair" it by using the stamp as the winner.
- Keep writing in the same field batch as the op; the server validates the stamp
  against the operation and may return `409 stale_ciphertext`.

## Test vectors

The vectors are copied from OpenTodo's `web/src/lib/e2ee.vectors.json`:

- stamp `1`, `1764000000000`, `9007199254740991` (the JavaScript-safe maximum);
- mismatched stamps and missing stamps must return `cannot_decrypt`;
- v1 vectors must keep working unchanged.

Run:

```powershell
flutter test test/e2ee_crypto_test.dart
```

## Boundaries

- This is **not** an attachment format change. Attachments remain `OTAT1` with
  their own chunk authentication.
- It does not change key wrapping, recovery keys or the server's key record.
- It does not make v2 the write format.
