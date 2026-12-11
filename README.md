# SceneFlux MCP

SceneFlux turns a script into a finished long-form video: narration, footage, captions, and music. This repository is the public client configuration for the hosted MCP server. There is no local server to install and no key in this repository.

The server is Streamable HTTP at `https://sceneflux.ai/mcp`. Send your API key on every request:

```http
Authorization: Bearer sf_YOUR_API_KEY
```

The header name is `Authorization`. The value is the word `Bearer`, a space, and the key. Create the key in the studio under Developers (`https://sceneflux.ai/studio/integrations`). It is shown once. A browser session cookie is rejected. A new key has *Read videos and account data* and *Create and manage videos* ticked, which covers making and watching videos. Also tick *Save and edit projects* for `export_video`, and the AI script scopes for `list_references`, `write_script` and `get_script`; without them those tools answer `FORBIDDEN`.

The Claude and ChatGPT apps connect by signing in to SceneFlux instead, with no key: see [Connect by signing in](#connect-by-signing-in).

Without a key, `initialize` and every tool call answer **401** `UNAUTHENTICATED`, which is also what starts sign-in in an AI app that connects by OAuth. A lone `tools/list` with no key returns the tool list, so MCP directories can index it; running a tool still needs the key, because every tool runs as the account that owns it.

Product and accounts: [sceneflux.ai](https://sceneflux.ai). Developer page: [sceneflux.ai/developers](https://sceneflux.ai/developers). Operated by Fabric Intelligence Pty Ltd, Melbourne.

## Connect by signing in

For the Claude and ChatGPT apps. No API key is involved. Each app decides which of its plans can add a custom connector.

**Claude**

1. Open [Add SceneFlux to Claude](https://claude.ai/customize/connectors?modal=add-custom-connector&connectorName=SceneFlux&connectorUrl=https%3A%2F%2Fsceneflux.ai%2Fmcp). Claude shows its Add custom connector dialog with the name SceneFlux and the address `https://sceneflux.ai/mcp` already filled in; check them and confirm.
2. Choose Connect. Claude sends you to SceneFlux, where you sign in and see what it asks to do.
3. Choose Allow. You are sent back to Claude, and the SceneFlux tools are there in a new chat.

**ChatGPT**

1. On the web, open `chatgpt.com/plugins`, select the plus button, then Add custom MCP server.
2. Enter a name, and `https://sceneflux.ai/mcp` as the Server URL. For authentication choose OAuth.
3. Accept the risk notice and select Create as a plugin. When ChatGPT sends you to SceneFlux, sign in and choose Allow.
4. Install the plugin, then type `@` in a chat and pick it.

An app connected this way can read your videos and account, make videos, which spends your credits, and write scripts where AI scripts are switched on. It cannot run `export_video`; that needs an API key with *Save and edit projects*. To end the connection, disconnect the app in the studio under Developers (`https://sceneflux.ai/studio/integrations`).

## Connect with an API key

Replace `sf_YOUR_API_KEY` with your key in the examples below. Do not commit a real key.

### Claude Code

```sh
claude mcp add --transport http sceneflux https://sceneflux.ai/mcp \
  --header "Authorization: Bearer sf_YOUR_API_KEY"
```

Add `--scope user` to use it in every project. Check with `claude mcp list`. The same command is in `examples/claude-code.sh`.

To install this repo as a plugin instead, see [Claude Code plugin](#claude-code-plugin).

### Claude Desktop

Claude Desktop starts local stdio servers. The config in `examples/claude-desktop.json` runs the `mcp-remote` bridge (Node.js 20 or newer) and sends the header. Paste it into `claude_desktop_config.json` (Settings → Developer → Edit Config) and restart Claude Desktop.

### Cursor

Save `examples/cursor.mcp.json` as `~/.cursor/mcp.json` for every project, or as `.cursor/mcp.json` in one project. Replace the placeholder key.

### Cline

Paste `examples/cline.mcp.json` into Cline's MCP settings (`cline_mcp_settings.json`; the editor's global storage path depends on whether you use VS Code or the Cline app). Replace the placeholder key.

### VS Code (Copilot)

Put `examples/vscode.mcp.json` in `.vscode/mcp.json`. VS Code prompts for the key and sends it as `Authorization: Bearer`.

### Windsurf

Paste `examples/windsurf.mcp.json` into `~/.codeium/windsurf/mcp_config.json`. The field Windsurf uses for a remote server is `serverUrl`.

### Any other client

URL `https://sceneflux.ai/mcp`, transport Streamable HTTP, header `Authorization: Bearer <key>`. Clients that can only start a local process can use the Claude Desktop `mcp-remote` config.

The project file `.mcp.json` is the same remote server with the key read from the `SCENEFLUX_API_KEY` environment variable, for clients and directories that look for that file.

## Tools

The server is `sceneflux` version `1.0.0`. It also registers the prompt `make_video`, which walks through pricing a script, creating the video, waiting, and fetching the MP4 link.

`create_video`, `export_video`, `write_script`, and `generate_thumbnail` are the tools that spend credits. Ask the user before you call them. Reuse the same `idempotencyKey` (8 to 200 characters) when you retry a write, so a timeout does not pay twice.

<!-- tools:start -->
| Tool | Title | Effect | What it does |
| --- | --- | --- | --- |
| `get_account` | Account and credits | Read-only | The account, its available and held credits, and capabilities. |
| `get_catalog` | Catalog | Read-only | Backgrounds, templates, languages and upload rules accepted by create_quote, with how many voices and music tracks exist. Find voices with list_voices and tracks with list_music. |
| `list_languages` | Languages | Read-only | Narration languages, their accents and which voice tiers each offers. Use a code with list_voices and create_quote. |
| `list_voices` | Voices | Read-only | Voices for one language, with optional filters. Pass a voice's id to create_quote as voiceId. |
| `list_music` | Music | Read-only | Background music tracks, filtered by genre or searched. Pass a track's id to create_quote as musicTrackId. |
| `create_quote` | Price a script | Writes | Price a video from a script. Returns a quote ID valid for 15 minutes; pass it to create_video. |
| `create_video` | Create a video | Writes, destructive | Start generation from a quote. Credits are held until it finishes. Poll get_video for progress. |
| `get_video` | Video progress | Read-only | Status, progress percent and, when finished, the project ID. Once status is succeeded and hasRenderedMedia is true, call get_video_link for the MP4. |
| `get_video_link` | MP4 download link | Read-only | A short-lived (at most 10 minutes) download URL for a finished video's MP4; anyone with the URL can download it. Call again for a fresh one. Errors with PREVIEW_EXPIRED once the project has been deleted. |
| `list_videos` | Videos | Read-only | The account's videos, newest first, with title, status and progress. projectExpired is true for a video deleted with its project after 7 days. Pass status to see only those, e.g. failed. Use nextCursor as cursor for the next page. |
| `cancel_video` | Cancel a video | Writes, destructive | Cancel a running job; held credits are returned. |
| `list_projects` | Projects | Read-only | The account's editable projects, newest first. |
| `get_project` | Project composition | Read-only | Title, script, scenes, captions and music of a project's current revision. |
| `export_video` | Export a project | Writes, destructive | Render a project's current revision to a 1080p MP4, for a project that was edited in the studio after it was made. A new video needs no export: use get_video_link. Needs an API key with the projects:write permission ('Save and edit projects', not ticked by default; get_account shows capabilities.canExport); an app connected by login never has it, so on FORBIDDEN tell the user instead of retrying. The result's credits field is what this export costs; they are held while it runs and returned if it fails. Poll get_export. |
| `get_export` | Export progress and link | Read-only | Status and progress of an export from export_video. Once status is succeeded the result carries url, a short-lived (at most 10 minutes) download link for the MP4; call again for a fresh one. |
| `get_credit_history` | Credit history | Read-only | What added and used the account's credits, newest first: grants, purchases, holds for videos and exports, and credits returned. Use nextCursor as cursor for the next page. |
| `list_references` | Reference videos | Read-only | Up to 12 videos of a YouTube channel (no Shorts or live streams), or the one video of a video link, to pass to write_script. |
| `write_script` | Write a script | Writes, destructive | Write a script and title in the voice of 2-3 of a channel's videos (or one video link). Uses one of the plan's monthly AI scripts, else 4 credits; refunded if it fails. Runs in the background (1-5 minutes): poll get_script. Calling again with the same arguments within 24 hours returns the same script instead of paying for another; pass a new idempotencyKey to write another. Facts in the result must be checked before publishing. |
| `get_script` | Script | Read-only | Status of a script and, once written, its title and text. Pass the text to create_quote to make a video. |
| `generate_thumbnail` | Make a thumbnail | Writes, destructive | Make a 1280x720 YouTube thumbnail for a video title, optionally in the style of a channel's thumbnails (a channel or video link, or up to 3 video IDs). Uses one of the plan's monthly AI thumbnails, else 4 credits; refunded if it fails. Runs in the background (usually under a minute): poll get_thumbnail. Calling again with the same arguments within 24 hours returns the same thumbnail instead of paying for another; pass a new idempotencyKey to make another. |
| `get_thumbnail` | Thumbnail | Read-only | Status of a thumbnail from generate_thumbnail. Once status is succeeded, result.url is a short-lived (at most 10 minutes) download link for the 1280x720 JPEG; call again for a fresh one. |

`list_references`, `write_script`, `get_script` are offered only while the deployment has AI scripts switched on. Where they are absent, write the narration yourself and pass it to `create_quote`.

`generate_thumbnail`, `get_thumbnail` are offered only while the deployment has AI thumbnails switched on.
<!-- tools:end -->

An agent that will make a video should follow `skills/make-video/SKILL.md`.

## n8n workflow

`examples/sceneflux-script-to-video.n8n.json` is a ready workflow for n8n. It uses the REST API with your API key, not MCP: your script goes in, and the video's download link comes out. It prices the script, starts the video, waits for it and fetches the link.

1. In n8n: Workflows → Import from file, and pick the downloaded file.
2. Create a Header Auth credential named “SceneFlux API key”: name Authorization, value Bearer followed by your key. Choose it in the four HTTP nodes.
3. Put your script in the “Your script” node and run the workflow. “Result” holds the video's ID and its download link.

The file holds no key: n8n keeps yours in the credential. Running it makes a video and spends the quoted credits.

## Pricing and credits

Prices below are the published rates in the product, in US dollars before tax. The site shows Australian dollars, GST included, to visitors in Australia. The charge for a video is the quote from `create_quote`, not a guess from this table. A high-quality voice adds a per-minute surcharge that the catalog shows; a standard voice does not.

Each video costs 65 credits plus about 3.7 credits a minute of narration, and 7 credits a minute past 15 minutes. Under those rates a 9-minute video is 98 credits, a 10-minute video is 102, and a 15-minute video is 120.

| | Monthly price | Monthly credits | About how much video |
| --- | --- | --- | --- |
| Trial | $0 | 100 credits once | about one 9-minute video (not a 10-minute video) |
| Starter | $29 | 1,920 | about 16 videos of 15 minutes |
| Pro | $69 | 5,040 | about 42 videos of 15 minutes |
| Scale | $119 | 9,600 | about 80 videos of 15 minutes |

The 100 trial credits are the sign-up grant. They are withheld for a disposable address or a mailbox that already received them. Unused plan credits roll over for one billing period. Credits for a video that cannot be finished come back. Current plans: [sceneflux.ai/pricing](https://sceneflux.ai/pricing).

`write_script` uses one of the plan's monthly AI scripts, or 4 credits if the allowance is used up, and the credits come back if it fails. `generate_thumbnail` works the same way with the plan's monthly AI thumbnails.

## Claude Code plugin

This repository is a Claude Code plugin and a marketplace of one plugin.

```sh
claude plugin marketplace add sceneflux/sceneflux-mcp
claude plugin install sceneflux@sceneflux
```

Enabling it asks for the API key (`userConfig.api_key`). The plugin sends `Authorization: Bearer <key>` to `https://sceneflux.ai/mcp`. The skill `make-video` ships in `skills/make-video/`.

## Support

Questions about the server, a key or your account: [support@sceneflux.ai](mailto:support@sceneflux.ai).

## Terms and privacy

- [Terms of Service](https://sceneflux.ai/legal/terms.html)
- [Privacy Policy](https://sceneflux.ai/legal/privacy.html)
- [Media and Voice Terms](https://sceneflux.ai/legal/media.html)

You decide what you publish and you are responsible for it. The MIT licence in this repository covers these docs and config files only. It does not license the SceneFlux service or the videos it makes.
