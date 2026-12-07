# vibe-demo-app

The application repo of the **"vibecoded app auto-deployed on NKP"** demo.
It changes at every demo. Everything that builds and deploys it belongs to the
platform repo [`__PLATFORM_REPO__`](https://github.com/__PLATFORM_REPO__), which
the AI cannot modify.

## Who owns what

```
app/             the application (written by the AI)               <- AI
contract.yaml    what the app asks from the platform               <- AI + user
deploy/          Kubernetes manifests, generated from the contract <- platform CI ONLY
.github/         ci.yml calls the platform golden path             <- platform
AGENTS.md        the procedure the AI follows                      <- platform
CONTRACT.md      the contract rules                                <- platform
opencode.json    the commands the AI is allowed to run             <- platform
```

## Flow

1. The AI (Opencode, LLM served by Nutanix Enterprise AI) announces itself with
   `vibe status coding`, optionally starts from a platform profile
   (`vibe profile static-web`), downloads photos (`vibe images`), writes `app/`
   and fills `contract.yaml` with the user.
2. `vibe validate` checks the contract; after the user's "yes", `vibe push`
   commits and pushes.
3. `ci.yml` calls the platform golden path: validate the contract again, build
   `ghcr.io/<owner>/vibe-demo-app:<sha>`, render `deploy/`, commit
   `deploy: <sha> [skip ci]`.
4. The NKP project namespace `__NAMESPACE__` has a GitOps Source on `./deploy`:
   Flux applies it. The app is served by a LoadBalancer Service, and
   `/version.txt` returns the commit SHA.
5. `vibe diag --wait` follows the six steps; the Pipeline Monitor shows them live.

## The `vibe` commands the AI may use

| Command | Purpose |
|---|---|
| `vibe status coding` | tell the dashboard the AI starts coding |
| `vibe profile [name]` | list the platform profiles / start from one |
| `vibe images "<subject>" --count 3` | free photos from Wikimedia Commons into `app/images/` |
| `vibe validate` | check `contract.yaml` against the platform rules |
| `vibe push "<message>"` | commit and push (asks the user first) |
| `vibe diag --wait` | follow the deployment until the app is live |
| `vibe raz -y` | reset to "Demo on hold" - only when the user asks |

Anything else is refused by `opencode.json`.

## Running the demo

From the platform repo, one command checks everything, resets if needed,
starts the dashboard and opens Opencode here:

```bash
cd <platform repo> && ./DemoLaunch.sh
```

Or by hand, from this folder: `opencode`. Then ask, for example: *"Build a
landing page for our Nutanix event in Paris on March 15 with a countdown, and
deploy it."* Between two demos, tell the agent *"reset the demo"*.

## The `baseline` tag

`baseline` is the "Demo on hold" state. `vibe raz` resets `main` to it, and
`setup/05-refresh-baseline.sh` (platform repo) moves it when the agent files
change. Do not delete or move it by hand.

**Always run Opencode in this folder** - the one set as `APP_REPO_DIR` in the
platform `.env`. From any other copy, `vibe` stops with `WRONG FOLDER`.
