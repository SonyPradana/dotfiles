---
name: porto
description: Use when the user works with the porto notes CLI: reading, creating, searching or exporting notes, or installing the porto OpenCode skill. Also the trigger for the agent workflows porto memory, porto unlisted and porto idea. Covers login, tags, note passwords via porto-pw, private notes, supersession and wiki links.
---

# porto CLI — guide for AI agents

`porto` is a small command-line client for the notes on this site. Everything it
prints is either human text or, with `--json`, a single JSON object per line.

Base URL for this site: `https://angger.web.id`

The binary falls back to a local development URL, not this site. With no login
and no URL set, every command fails before it reaches this site: usually
`network_error`, or a `404` if something local answers. Set the base URL once
per shell:

```sh
export PORTO_API_URL=https://angger.web.id
```

`--api https://angger.web.id` overrides one command. `porto login --api
https://angger.web.id` also saves the URL in `~/.config/porto/credentials.json`, so
later commands need no flag while that token is valid. Unset it
(`unset PORTO_API_URL`) before `porto login` to a different server, or that
login saves the wrong URL.

## 1. Install (Linux)

```sh
curl -fsSL https://angger.web.id/install.sh | sh
```

Installs to `$HOME/.local/bin/porto` (override with `PORTO_INSTALL_DIR`).
The script verifies a SHA-256 checksum before installing. If `porto` is not on
`PATH` afterwards, the script prints the `export PATH=...` line to run.

To install a specific release, pin it with `PORTO_VERSION`. Only `v1.1.0` and
later have a Linux x64 build, so pin one of those on x64:

```sh
curl -fsSL https://angger.web.id/install.sh | PORTO_VERSION=v1.2.0 sh
```

`upgrade` always moves to the latest release; pinning only affects the initial
install.

## 1a. Install (Windows, x64)

```powershell
irm https://angger.web.id/install.ps1 | iex
```

Installs to `%LOCALAPPDATA%\porto\bin\porto.exe` (override with
`PORTO_INSTALL_DIR`) and adds that directory to the user `PATH`. The script
verifies a SHA-256 checksum before installing. Open a new terminal afterwards so
the updated `PATH` applies. `porto upgrade` cannot replace a running `.exe`; run
the install command again to upgrade.

To pin an older release, set `PORTO_VERSION` before running the installer:

```powershell
$env:PORTO_VERSION = "v1.2.0"
irm https://angger.web.id/install.ps1 | iex
```

## 2. Login

Login is a device-code flow. The browser may be on another machine.

```sh
porto login --api https://angger.web.id
```

The command prints a URL and a short code, then blocks while polling. The user
opens the URL, logs in with the site password, and approves the code. On
approval the token is saved to `~/.config/porto/credentials.json` (mode 600) and
the command exits 0.

Rules for an agent:

- Run the command and give the user the printed URL. Do not try to open a browser.
- The link is valid for 10 minutes. If it expires, run `porto login` again.
- The token is valid for 28 days. After that every command fails with
  `not_logged_in` and the user must log in again.
- Never print or copy the token from the credentials file.

With `--json` the command writes two lines to stdout:

```json
{"event":"device_code","code":"ABCD-EFGH","verification_url":"...","expires_in":600,"interval":2}
{"event":"login","authenticated":true,"api_url":"...","expires_at":"2027-01-03T08:17:40.397Z"}
```

## 2a. Note password

Private and `memory` notes need a password. The CLI reads it from `--password`
or from `PORTO_NOTE_PASSWORD`. Agents use the variable, supplied by a small
wrapper named `porto-pw`, so the password never appears in a command line, in
`ps` or in the chat.

Rules for an agent:

- If `PORTO_NOTE_PASSWORD` is already set, run `porto` as usual. Test it with
  `[ -n "$PORTO_NOTE_PASSWORD" ]` (PowerShell: `if ($env:PORTO_NOTE_PASSWORD)`).
  Never echo it.
- Otherwise, if `porto-pw` exists (`command -v porto-pw`; PowerShell:
  `Get-Command porto-pw`), run it in place of `porto`, with the same arguments.
  It sets the variable for that one command only.
- Otherwise ask the user which option below to set up. Never pick one for them.
  Print the setup commands for the user to run in their own terminal. Never ask
  for the password in the chat, never print or copy it, and never write it to a
  file inside a repository.
- Do not pass `--password` in an agent command or script: it shows up in `ps`
  and in shell history. Examples in this guide write `--password 'pw'` or
  `PORTO_NOTE_PASSWORD='pw' porto ...` only to show the flag or the variable.
  Never type a real password into a command.
- The variable alone does not make a note private. Keep `--private` on create.
- If porto still fails with `password_required` or `wrong_password` after you
  used `porto-pw`, stop and tell the user. Do not guess or retry. If `porto-pw`
  itself fails, report its error. Do not fall back to `--password`.
- `porto uninstall` does not delete the files below. The user removes them.

### Option A — SOPS with age

Use this when the user already keeps secrets in SOPS, with an age key at
`~/.config/sops/age/keys.txt` (the sops default). Reuse that key; do not create
a new one. Linux and WSL only. On native Windows use Option B.

The age key is a plain file, so this option protects the encrypted file when it
is synced or committed. It does not protect against another process running as
the same user.

Check `command -v sops`. If it is missing, stop and give the user the install
command. Do not install it yourself.

Setup, once, in the user's own terminal:

```sh
mkdir -p ~/.config/porto
sops edit --age <age-public-key> ~/.config/porto/secrets.sops.env
```

In the editor, make the file contain only this line, then save and quit:

```text
PORTO_NOTE_PASSWORD=<password>
```

`<age-public-key>` is the `age1...` line printed by `age-keygen -y <key-file>`.
Use a `.env` file, not YAML: an unquoted YAML value silently changes some
passwords (`0x1F` becomes `31`, a leading `#` empties it). dotenv only breaks on
a literal `\n`, so avoid that sequence in the password.

Create the wrapper next to the `porto` binary (default `~/.local/bin/porto-pw`)
and `chmod +x` it:

```sh
#!/bin/sh
PORTO_NOTE_PASSWORD=$(sops decrypt --extract \
  '["PORTO_NOTE_PASSWORD"]' \
  "$HOME/.config/porto/secrets.sops.env") || exit 1
export PORTO_NOTE_PASSWORD
exec porto "$@"
```

If the age key is somewhere else, export `SOPS_AGE_KEY_FILE`. If the secret
lives in another SOPS file, change the path in the script.

### Option B — plain file, mode 0600

Use this when SOPS is not installed and the user accepts a `0600` file in their
profile. It does not protect against another process running as the same user,
but it keeps the password out of `ps`, shell history and the chat.

Setup on Linux or WSL, once, in the user's own terminal (bash or zsh):

```sh
install -d -m 700 ~/.config/porto
printf 'Note password: '; IFS= read -rs pw; echo
(umask 077; printf '%s' "$pw" > ~/.config/porto/note-password)
unset pw
```

Create the wrapper next to the `porto` binary (default `~/.local/bin/porto-pw`)
and `chmod +x` it. Use a script, not a shell function: a function in
`~/.bashrc` is not defined in the non-interactive shells that agents often use.

```sh
#!/bin/sh
PORTO_NOTE_PASSWORD=$(cat "$HOME/.config/porto/note-password") || exit 1
export PORTO_NOTE_PASSWORD
exec porto "$@"
```

On Windows, the user puts the password in
`%USERPROFILE%\.config\porto\note-password`, restricts the file to the current
user, and adds the function to `$PROFILE`. Agents must start PowerShell without
`-NoProfile`.

```powershell
icacls "$env:USERPROFILE\.config\porto\note-password" /inheritance:r /grant:r "$env:USERNAME:(R)"
```

```powershell
function porto-pw {
  $old = $env:PORTO_NOTE_PASSWORD
  try {
    $env:PORTO_NOTE_PASSWORD = (Get-Content "$env:USERPROFILE\.config\porto\note-password" -Raw).TrimEnd("`r", "`n")
    & porto.exe @args
  } finally {
    $env:PORTO_NOTE_PASSWORD = $old
  }
}
```

### Option C — `.env`

The smallest option. Bun loads `.env` from the working directory automatically,
for `bun run cli/index.ts` and for the compiled binary. Nothing to install and
no wrapper, but it only works when the command runs from that directory, and
that directory must not be inside a repository. A `.env` parser can expand `$`
or treat `#` as a comment, so a password with those characters may change.
Mention this option, but do not make it the default.

```sh
printf 'Note password: '; IFS= read -rs pw; echo
(umask 077; printf 'PORTO_NOTE_PASSWORD=%s\n' "$pw" >> .env)
unset pw
```

### Precedence

1. `--password`
2. `PORTO_NOTE_PASSWORD` in the environment
3. `.env` in the working directory (Bun)

## 3. Commands

All commands accept `--json` (`-j`) for machine output.

| Command                          | Purpose                                                             |
| -------------------------------- | ------------------------------------------------------------------- |
| `porto whoami`                   | Check the saved token and its expiry                                |
| `porto logout`                   | Revoke the token on the server and delete it locally                |
| `porto notes`                    | List public notes                                                   |
| `porto notes --all`              | List every note, including private, expired and maxed (needs login) |
| `porto notes --history`          | Also list notes that were superseded                                |
| `porto notes --tags app1`        | List notes tagged `app1` (see Tags)                                 |
| `porto tags`                     | List every visible tag with its note count                          |
| `porto tags --all`               | Count tags over every note, `unlisted` included (needs login)       |
| `porto notes --tags memory`      | List active private memory notes (needs login)                      |
| `porto note <slug>`              | Render one note in the terminal, or print raw Markdown when piped   |
| `porto note create ...`          | Create a note                                                       |
| `porto note delete <slug\|id>`   | Delete a note (needs login)                                         |
| `porto search <query>`           | Search note titles and public bodies                                |
| `porto search --tags memory`     | Search private memory titles and bodies (needs password)            |
| `porto search --history`         | Also match superseded notes, flagged with `superseded_by`           |
| `porto export [--dir DIR]`       | Write every note to `DIR` as Obsidian-ready Markdown                |
| `porto skill install opencode`   | Install this guide as an OpenCode skill (global)                    |
| `porto upgrade`                  | Replace the binary with the published build (checksum verified)     |
| `porto uninstall`                | Revoke the token, then delete credentials and the binary            |
| `porto skill uninstall opencode` | Remove only the installed OpenCode skill                            |

Common flags: `--limit N` (max 50), `--after ID` (pagination cursor),
`--tags TAGS` (tag filter, see Tags), `--password PW` (private or memory note
password), `--api URL` (override the base URL), `--raw` (force raw Markdown
instead of terminal rendering).

### OpenCode skill

`porto skill install opencode` downloads this guide from `https://angger.web.id/ai.md`
and writes it to the global OpenCode skill directory:
writes it to the global OpenCode skill directory:
`~/.config/opencode/skills/porto/SKILL.md` (`%APPDATA%\opencode\skills` on
Windows). It prepends the frontmatter OpenCode needs, so the skill is available
in every project after OpenCode restarts. The installed copy is this whole
guide, including the note-password rules in 2a, so run it again after this
guide changes to keep the skill current. If the downloaded guide is identical
to the installed file, nothing is rewritten and the command reports
`updated:false`. Both commands change the user's global OpenCode directory, so
an agent runs them only when the user asks.

`porto skill uninstall opencode` removes only that `porto` skill directory.
Plain `porto uninstall` still revokes the token and deletes the binary.

### Read

On a terminal, `porto note <slug>` renders the Markdown with colors, tables and
wrapped lines. Piped or redirected output stays raw Markdown, so redirecting
`porto note <slug> > note.md` writes the original file. Use `--raw` to force raw
Markdown on a terminal. `NO_COLOR` keeps the rendered layout but removes colors.
Wiki links show the target note's title (`[[slug]]`) or the custom label
(`[[slug|label]]`); a private or `memory` target shows `Protected Note`.
Unresolved links and links inside code stay literal.

### Create

```sh
porto note create --title "Release notes" --content "..." --json
printf '# From stdin\n' | porto note create --title "From stdin" --json
porto note create --file ./note.md --expires-days 7 --json
porto note create --title "Secret" --content "..." --private --password 'pw' --json
porto note create --title "Secret v2" --content "..." --private \
  --password 'old-pw' --supersedes 9d3cc6bb --json
porto note create --title "Deploy log" --content "..." --tags app1,porto --json
```

- `--content`, `--file`, or stdin. One is required.
- `--private` encrypts the note at rest; it needs a password
  (`--password` or `PORTO_NOTE_PASSWORD`). A password passed only through
  `PORTO_NOTE_PASSWORD` does not make an ordinary create private: without
  `--private` or `--password` the note is public.
- `--max-views N` hides the note after N opens. `--expires-days N` expires it.
- `--supersedes SLUG` makes the new note the replacement for `SLUG`. If you do
  not pass `--tags`, the new note inherits the old note's tags.
- Replacing a private note needs its old password. Without it the server fails
  with `private_supersede_requires_password`; a wrong password fails with
  `wrong_password`. This prevents an accident from publishing private text.
- `--new-password PW` is for the user only. Agents must never pass it. It
  re-encrypts the replacement with a new password while `--password` still has
  to open the old note. Without `--new-password`, the replacement keeps the old
  password.

### Read a private note

```sh
porto note <slug> --password 'pw' --json
PORTO_NOTE_PASSWORD='pw' porto note <slug> --json
```

Without a password the command fails with `password_required`. On a terminal it
prompts for the password; in a pipe it never prompts.

### Notes are immutable

There is no update command, on purpose. A note never changes after creation.
To correct or extend one, supersede it with a new note:

```sh
porto note create --title "Wezterm setup (2026)" --content "..." \
  --supersedes 9d3cc6bb --json
```

- The old note keeps its slug, its content and every `[[slug]]` link to it.
- The old note's page gains a header pointing at the new note, and the new
  note's page says which note it replaces. Both link to a history page.
- Search and `porto notes` hide superseded notes by default. Add `--history`
  to see them; each result carries `superseded_by` and `latest_slug`.
- `GET /api/notes/<old>` still returns the old content plus `superseded_by`,
  `latest_slug` and `supersession_depth`. Resolve the latest version yourself
  with `latest_slug`; there is no server-side redirect.
- A note can only be superseded once (linear history), and an ordinary history
  is limited to 10 versions. `already_superseded` and
  `supersession_depth_exceeded` are the errors to expect. Notes tagged `memory`
  are exempt from the 10-version limit, so an agent can keep a long memory log.
- Deleting a note removes its supersession link, so the other note becomes an
  ordinary note again. Never delete a note to "replace" it: the slug dies with
  it and every `[[slug]]` link to it becomes dead.

### Wiki links and backlinks

Notes link to each other with wiki syntax, the same syntax Obsidian uses:

```markdown
See [[1da0b3e8]] for the setup, or [[1da0b3e8|the setup guide]] for a label.
```

- `[[slug]]` renders as a link to that note on the site.
- `[[slug|label]]` renders with custom text.
- A link to a slug that does not exist renders as a dead link, so verify the
  slug with `porto search` before you write one.
- A link to a private or `memory` note shows `Protected Note` instead of the
  real title. The JSON `links` map returns the same string, so neither the page
  nor the API leaks a protected title.
- The site shows backlinks: each note lists the notes that mention it.
  Backlinks only exist for public, active notes, so private notes cannot be
  discovered that way.

Backlinks are inbound wiki links: a note appears there only because another
note's body writes `[[slug]]`. They say nothing about which version is current,
and a superseded note still counts as a source until it is deleted. The JSON API
does not expose backlinks; read the note HTML if you need them. Use `history`
and `latest_slug` for version relationships, not backlinks.

Use this to build a graph: create an index note, then link every new note from
it. That is cheaper and more reliable than re-reading every note to find things.

### Search

```sh
porto search "wezterm" --json
porto search "wezterm" --all --json
PORTO_NOTE_PASSWORD='pw' porto search "deploy log" --tags memory --json
```

Search matches note **titles** and **public bodies**. Encrypted notes keep no
plaintext body in the database, so their bodies are never indexed. Results
include a short `snippet` around the match in the body; a title-only match has
an empty or leading snippet.

Private content is searched only through `--tags memory`, the agent-memory view.
That search decrypts memory notes with `--password` or `PORTO_NOTE_PASSWORD`,
matches their titles and bodies, and returns the real memory titles. It does not
need `--all`. Without a password it fails with `password_required`. With a wrong
password the memory notes are skipped and the response reports
`skipped_private`. Ordinary private notes are never decrypted by search.

`--all` is only about visibility. For a logged-in owner it can match the titles
of hidden notes, including ordinary private ones, but never their bodies.

Superseded notes are hidden by default: their titles stay searchable only with
`--history`, where each result carries `superseded_by`. Read `latest_slug` from
`porto note <slug> --json` to reach the current version.

### Tags

Tags are labels and filters. Two tags have special agent meaning: `memory` for
cross-session memory and `unlisted` for output that should stay out of the
default feed. `ai` is an ordinary label on its own.

Notes can carry up to 10 tags. Tags are lowercase: letters, digits, `.`, `_`,
`-`, max 32 characters each. A note with no tags is **untagged**.

The default list and search hide two markers:

- `memory` is hidden even from `--all` and `--tags '*'`. Only a deliberate
  `--tags memory` view shows it. It is owner-only: without a login the view is
  empty.
- `unlisted` is hidden by default. Any explicit tag view shows matching notes,
  unlisted included.

`memory` is a visibility marker, not an access rule. A `memory` note must still
be private, so opening its URL without the password shows `Protected Note` and
a password form; it does not return 404. A `memory` note always needs
`--private` (or an explicit `--password`), and a superseding note that inherits
the `memory` tag needs `--private` too. Without a password the server rejects it
with `memory_requires_private`.

`ai` alone is an ordinary public label. Combine it with `unlisted`
(`--tags ai,unlisted`) to keep agent output out of the default feed while still
finding it with `--tags ai`.

```sh
porto notes                            # every ordinary note except unlisted
porto notes --tags app1 --json         # notes tagged app1, unlisted included
porto notes --tags memory --json       # active memory notes, needs login
porto search "deploy" --tags app1,porto --json
porto notes --tags '*' --json          # every note, but still no memory
porto tags                             # every visible tag and its note count
porto tags --all --json                # owner view, unlisted included
```

`porto tags` counts the tags you can already list: `unlisted` appears only with
`--all` (login required), and `memory` is never counted because it is an opt-in
marker rather than a browsable topic. `--history` counts superseded notes too.
The same data comes from `GET /api/tags` (`?all=1`, `?history=1`).

- Several tags are OR-ed: `--tags app1,porto` returns notes with either tag.
- `--tags '*'` (quoted, so the shell does not expand it) removes the filter,
  except the `memory` marker, which stays opt-in.
- `--all` and `--tags` are independent: `--all` is about visibility (private,
  expired, maxed), `--tags` is about topic. To see everything ordinary:
  `porto notes --all --tags '*'`.
- `porto export` always exports every ordinary note, and includes `memory` notes
  when the password matches.
- The website works the same way: `/notes` hides `unlisted` and `memory` even
  for an admin. `/notes?tags=app1` shows notes tagged `app1`, and
  `/notes?tags=memory` is the only way to see memory notes. `ai,unlisted` notes
  are visible at `/notes?tags=ai`.
- `unlisted` hides, it does not encrypt: anyone can open `/notes?tags=unlisted`.
  Use `--private` for secrets.
- Notes are immutable, so tags are set at creation. To change visibility,
  supersede the note with `--tags` set as you want them.

### Agent rules for tags

Use these rules unless the user says something else:

- When the user asks you to write a note and does not name the visibility, ask
  first: `memory` (cross-session, `--private`, password through `porto-pw`, see
  2a) or `unlisted` (`--tags ai,unlisted`). Do not guess. If the user already
  named one, use it without asking.
- Cross-session memory: create with `--tags memory --private`. Keep a stable
  memory log by superseding the previous memory note. Memory notes are exempt
  from the 10-version limit.
- Other agent output that the user did not ask you to write as a note: create
  with `--tags ai,unlisted`, so it is labeled `ai` but hidden from the default
  list and search.
- `--tags ai` alone only when the user asks for an informative note that should
  appear in the default list.
- To expose an existing note, supersede it with `--tags ai` (or
  `--tags ai,unlisted` when it must stay hidden). Notes are immutable, so this
  creates a replacement instead of editing the old note.
- Create notes with neither `ai` nor `memory` only when the user asks for an
  ordinary note.
- A private note being replaced needs its password. A `memory` replacement needs
  `--private`; inheriting the old memory tag does not remove that requirement.
- Never pass `--new-password` or rotate a note password. Password changes belong
  to the user. If the user asks, print the command with `--new-password` and let
  the user run it.

### Agent workflows

The phrases `porto memory`, `porto unlisted` and `porto idea` are agent
triggers, not CLI subcommands. The CLI has no `porto memory` command; use the
commands below. All three modes start the same way: read the notes on the topic
before writing anything.

- Search first: `porto search "<topic>"` and `porto notes --tags "*"`.
- Read the current note for the topic, not just the title.
- Supersede the existing note on the same topic. Do not create a near-duplicate.
- Write only durable knowledge: the decision, the reason, the gotcha, and the
  wiki links. Never a chat recap. Never a secret.
- Verify every `[[slug]]` resolves before you finish.
- For a private or `memory` note, supply the password only as 2a describes.

#### `porto memory` — read, then write

1. `porto-pw search "<topic>" --tags memory --json`, then read the current
   memory note for the topic with `porto-pw note <slug> --json`. Memory notes are
   private, so a plain `porto note <slug>` fails with `password_required`.
2. Supersede it with `--supersedes <slug> --tags memory --private`, or create a
   new note with `--tags memory --private` when the topic is new.
3. Keep it short. One note per topic, updated in place by superseding.

#### `porto unlisted` — read, then write

1. `porto search "<topic>" --tags ai --json` (or `--tags "*"`), then read the
   current note for the topic.
2. Supersede it with `--supersedes <slug> --tags ai,unlisted`, or create a new
   note with `--tags ai,unlisted`.
3. No `--private`, no password. Verify the result is `private:false`.

#### `porto idea` — read only

1. `porto search` and `porto notes --tags "*"`, then read the notes that touch
   the topic.
2. Synthesize: the idea, how the notes disagree, what is missing, and the wiki
   links that would connect them.
3. Do not write a note. If the user agrees, ask whether to keep it as `memory`
   or `unlisted`, then follow that mode.

### Export

```sh
porto export --dir ./vault --json
porto export --dir ./vault --password 'pw' --json
```

Writes one file per note as `YYYY-MM-DD Title.md` (Obsidian style) plus
`index.json`. Each file has YAML frontmatter with `slug`, `title`, `tags`,
`created` and `aliases: [slug]`, so `[[slug]]` links resolve inside the vault.
Private notes, including `memory` notes, are skipped unless `--password`
matches; the index records them with an empty `file`. With the right password,
the export is a complete backup of the memory log as well.

Export never increases `views` or `opens`, and never burns `max_views`.

## 4. JSON shapes

Tags (`porto tags --json`, `GET /api/tags`):

```json
{
  "tags": [
    { "tag": "app1", "count": 3 },
    { "tag": "porto", "count": 1 }
  ]
}
```

Sorted by count descending, then tag name. `memory` is never included.

List (`porto notes --json`):

```json
{
  "notes": [
    {
      "id": 1,
      "slug": "4dbe8031",
      "title": "CLI test",
      "tags": [],
      "private": false,
      "expired": false,
      "maxed": false
    }
  ],
  "has_more": false,
  "next": null
}
```

Note (`porto note <slug> --json`):

```json
{
  "id": 1,
  "slug": "4dbe8031",
  "title": "CLI test",
  "content": "hello",
  "note_text": "",
  "tags": [],
  "private": false,
  "max_views": 0,
  "views": 0,
  "opens": 0,
  "expires_at": null,
  "created_at": "2026-12-06 08:16:01",
  "file_name": null,
  "file_size": 0,
  "links": {
    "9d3cc6bb": "my wezterm config"
  }
}
```

Create and read return the same note shape. Delete returns
`{"deleted":true,"slug":"..."}`. `whoami` returns
`{"authenticated":true,"label":"porto-cli","expires_at":"..."}`.

Upgrade and uninstall:

```json
{"updated":true,"version":null,"sha256":"f9ff..."}
{"updated":false,"version":null,"sha256":"f9ff..."}
{"uninstalled":true,"path":"/home/user/.local/bin/porto","credentials":true}
```

Install and skill remove:

```json
{"installed":true,"updated":true,"path":"/home/user/.config/opencode/skills/porto/SKILL.md","base":"https://..."}
{"removed":true,"path":"/home/user/.config/opencode/skills/porto"}
```

Search returns
`{"query":"...","notes":[...],"skipped_private":0}`. Each search entry has the
same shape as a list entry plus a `snippet`. `skipped_private` counts `memory`
notes that the supplied password could not open. Export returns
`{"dir":"...","written":3,"skipped":0,"total":3}`.

## 5. Errors and exit codes

Errors go to stderr. With `--json` they are JSON:

```json
{
  "error": "not_logged_in",
  "message": "Not logged in to ... Run: porto login --api ..."
}
```

| Exit | Meaning                                                  |
| ---- | -------------------------------------------------------- |
| 0    | Success                                                  |
| 1    | Runtime error (network, auth, not found, wrong password) |
| 2    | Bad arguments or missing input                           |

Error codes: `not_logged_in`, `unauthorized`, `password_required`,
`wrong_password`, `note_not_found`, `rate_limited`, `missing_content`,
`missing_password`, `memory_requires_private`,
`private_supersede_requires_password`, `already_superseded`,
`supersession_depth_exceeded`, `confirmation_required`, `invalid_arguments`,
`unknown_command`, `network_error`.

`network_error` almost always means the base URL is unset or still points at a
local development server. Set `PORTO_API_URL` or pass `--api`.

`porto note delete` asks for confirmation on a terminal. In scripts and agents
pass `--yes`; without a terminal and without `--yes` it fails with
`confirmation_required`. `porto uninstall` behaves the same way.

## 6. Upgrade and uninstall

```sh
porto upgrade      # download the published build, verify sha256, replace itself
porto uninstall    # revoke the token, delete credentials and the binary
```

Both refuse to run unless the executable is named `porto`, so `go run ./cli`
cannot overwrite or delete anything.

`upgrade` compares the local binary hash against `/build/SHA256SUMS`. If they
match it prints `Already up to date.` and exits 0. Otherwise it downloads
`/build/porto-<os>-<arch>`, verifies the checksum, and swaps the file in place.
A checksum mismatch aborts and leaves the old binary untouched. The flat paths
alias the latest release; pinned installs still upgrade to it.

`uninstall` revokes the token on the server (ignored if the server is
unreachable), then removes `~/.config/porto/credentials.json` and the binary.

### Automatic update check

Every command checks `/build/latest.json` at most once per 6 hours and warns on
stderr when a newer build is published:

```text
porto: new version 1.0.1 available (you have 1.0.0). Run: porto upgrade
```

The check runs alongside the command, so a warm cache adds no delay. The result
is cached in `~/.config/porto/update-check.json`; failures are cached too, so a
down server costs at most one 3-second timeout per 6 hours.

- `--json` output never gets the warning (stdout stays valid JSON).
- `--version` and `upgrade` skip the cache and hit the endpoint immediately.
- `uninstall` does not check.
- `PORTO_NO_UPDATE_CHECK=1` disables the check entirely.

`/build/latest.json` returns
`{"version":"1.2.0","builds":{"porto-linux-arm64":"<sha256>","porto-linux-x64":"<sha256>","porto-windows-x64.exe":"<sha256>"},"versions":["v1.0.0","v1.1.0","v1.2.0"]}`.
`builds` describes the latest release; older files stay at
`/build/v<version>/<file>`.

## 7. Raw HTTP API

The CLI is a thin wrapper over these endpoints. Use them directly when a shell
is not available. All paths below are relative to `https://angger.web.id`; prepend it
when calling from another host.

| Method | Path                                             | Auth                                           |
| ------ | ------------------------------------------------ | ---------------------------------------------- |
| POST   | `/api/auth/device`                               | none, returns `code` + `verification_url`      |
| GET    | `/api/auth/device?code=CODE`                     | none, returns `pending`/`approved` + token     |
| GET    | `/api/auth/me`                                   | Bearer                                         |
| POST   | `/api/auth/logout`                               | Bearer                                         |
| GET    | `/api/notes?limit=&after=&all=1&history=1&tags=` | optional Bearer (`all=1` needs it)             |
| GET    | `/api/tags?all=1&history=1`                      | optional Bearer (`all=1` needs it)             |
| GET    | `/api/notes/search?q=&all=1&history=1&tags=`     | optional Bearer, `X-Note-Password` for memory  |
| POST   | `/api/notes`                                     | Bearer, JSON body                              |
| GET    | `/api/notes/<slug>`                              | optional Bearer, `X-Note-Password` for private |
| DELETE | `/api/notes/<slug\|id>`                          | Bearer                                         |

Authenticated requests send `Authorization: Bearer <token>`.

Create body:

```json
{
  "title": "...",
  "content": "...",
  "note_text": "",
  "tags": ["app1", "porto"],
  "password": "...",
  "new_password": "...",
  "max_views": 0,
  "expires_days": 0,
  "supersedes": "old-slug"
}
```

`content` is required. `tags` is optional: an array or a comma-separated string.
`password` makes the note private and must open the note named by `supersedes`.
`new_password` re-encrypts a replacement with a new password while the old
password still verifies. Agents must never send `new_password`; password changes
belong to the user. `supersedes` is optional and must name an existing note that
was never superseded. A note tagged `memory` must include a password. When
`supersedes` names a private note, `password` must open that old note; the API
returns `private_supersede_requires_password` or `wrong_password` otherwise.

`GET /api/notes/<slug>` returns `supersedes`, `superseded_by`, `latest_slug`,
`supersession_depth` (0 for the oldest note) and `history` (oldest first, empty
unless the chain has two or more notes).

## 8. Suggested flow

1. Set the base URL (see the top of this guide), then run `porto whoami --json`.
   If it fails with `not_logged_in`, run `porto login --api https://angger.web.id` and
   hand the URL to the user.
2. `porto search "<topic>" --all --json` before writing. Reuse an existing note
   instead of creating a near-duplicate. Add `--tags memory` and run
   the command with `porto-pw` (see 2a) when you need the agent memory log.
3. Create with the tag that matches the task. If the user asked for a note and
   did not name the visibility, ask first (see Agent rules for tags):
   - Cross-session memory: `--tags memory --private`.
   - Other agent output: `--tags ai,unlisted`.
   - A visible, informative note: `--tags ai` only when the user asks for that.
   - An ordinary note without `ai` or `memory`: only when the user asks.
     Read `slug` from the result, then add `[[slug]]` links to related notes in
     the body.
4. Share `https://angger.web.id/note/<slug>` with the user. Private and memory links
   show `Protected Note` until the password is entered.
5. `porto export --dir ./vault` when the user wants a local, greppable copy.
   Run it with `porto-pw` (see 2a) to include private and memory notes.
