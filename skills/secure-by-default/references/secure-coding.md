# Secure coding defaults

Apply while writing. The scanners verify afterwards; they do not replace these.

## Input and output
- Treat every external value as hostile: HTTP params, headers, files, env, queue messages, LLM output.
- Validate with an allow-list (type, length, format) at the boundary; reject, don't sanitize-and-hope.
- Encode for the sink: HTML-escape on render, parameterize SQL, argv arrays for processes, path-join then verify the result stays inside the base directory.
- Never build SQL, shell, LDAP, XPath, or template strings by concatenation.
- Never `eval`/`exec`/`pickle.loads`/`yaml.load`/`Marshal.load`/`unserialize` on untrusted data. Use `yaml.safe_load`, JSON, or a schema-validated format.
- Outbound requests built from user input: allow-list hosts, block private and link-local ranges (SSRF), disable redirects you did not expect.

## Auth and secrets
- Secrets come from the environment or a secret manager, never source, images, logs, or client bundles.
- Hash passwords with Argon2id, scrypt, or bcrypt. Use the platform CSPRNG for tokens (`secrets`, `crypto.randomBytes`, `crypto/rand`).
- Authorize on the server for every request and object (check ownership, not just login).
- No MD5/SHA-1 for security, no ECB, no hardcoded IVs or keys, TLS verification always on.
- Session cookies: `HttpOnly`, `Secure`, `SameSite`. State-changing routes need CSRF protection.

## Runtime and config
- Least privilege: non-root containers, minimal IAM, read-only file systems where possible.
- Debug modes, stack traces, and admin consoles off by default; bind to `127.0.0.1` unless exposure is the point.
- Log events, not secrets or full PII. Fail closed on errors.
- Dependencies: pin via lockfile, prefer maintained packages, add one only when the standard library cannot do the job.

## Per language quick hits
- **Python**: `subprocess.run([...])` without `shell=True`; `defusedxml` for XML; Jinja autoescape on.
- **JS/TS**: no `innerHTML`/`dangerouslySetInnerHTML` with user data; `child_process.execFile`, not `exec`; validate with a schema library.
- **Go**: `exec.Command` with fixed program and arg list; `html/template`, not `text/template`; check every `err`.
- **Java/Kotlin**: `PreparedStatement`; disable XML external entities; no Java native deserialization of untrusted input.
- **Ruby/Rails**: strong parameters; no `send`/`constantize` with user input; `html_safe` only on trusted strings.
- **PHP**: PDO prepared statements; `htmlspecialchars` on output; never `include` user-controlled paths.
- **Rust**: keep `unsafe` minimal and commented; validate lengths before indexing FFI buffers.
- **C/C++**: bounds-checked APIs, no `gets`/`strcpy`/`sprintf`; build with `-fstack-protector-strong -D_FORTIFY_SOURCE=2` and PIE.
- **C#**: parameterized `SqlCommand`/EF; no `BinaryFormatter`; `[ValidateAntiForgeryToken]`.
