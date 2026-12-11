---
name: make-video
description: Makes a narrated long-form video from a script or a theme with the SceneFlux MCP tools and returns an MP4 link. Use when the user asks to turn a script, theme, outline, or topic into a documentary, explainer, or narrated video, or mentions SceneFlux, credits for a video, or downloading a finished MP4.
license: MIT
compatibility: Requires the SceneFlux remote MCP server (https://sceneflux.ai/mcp) and an API key sent as Authorization Bearer.
metadata:
  author: Fabric Intelligence Pty Ltd
  version: "1.0"
---

# Make a video with SceneFlux

SceneFlux turns a narration script into a finished long-form video: voice, footage, captions, and music. You do not render it yourself. You call the tools, wait, and give the user the download link.

Spend credits only after the user agrees. A quote is not a charge. `create_video`, `export_video`, `write_script`, and `generate_thumbnail` are the calls that spend credits.

## Before you start

1. Call `get_account`. Note `credits.available`. If the account cannot create videos, say so and stop.
2. If `list_languages` is available, use a language code from it. The default language is `en`.
3. The three script tools (`list_references`, `write_script`, `get_script`) exist only when the account's deployment has AI scripts on. If they are not in your tool list, write the narration yourself.

## From a theme, when the user has no script

Write the narration yourself unless the user asked for a script in the voice of a specific YouTube channel.

When they did, and the script tools are available:

1. `list_references` with the channel or video URL they gave.
2. `write_script` with 1 to 3 of those video ids, a length of 5, 10, 15, 20, 30, 45, or 50 minutes, and the topic if they named one. This uses one of the plan's monthly AI scripts, or 4 credits. Tell them that cost and wait for a yes.
3. Poll `get_script` until it is written. The same arguments within 24 hours return the same script; pass a new `idempotencyKey` only when they want another one.
4. Facts in that script must be checked before anyone publishes the video. Say that to the user.

Otherwise write a narration of the length they asked for, in their language, and treat it as the script in the next section. Do not invent a YouTube channel.

## From a script

1. `list_voices` with the script's language. Pick a voice that fits, or ask. A standard voice is included in the video price. A high-quality voice adds a per-minute surcharge; the catalog shows it. Optional: `list_music` and pass `musicTrackId`.
2. `create_quote` with the script, `language`, `voiceId`, and any music. The quote id lasts 15 minutes. Tell the user `creditsMin` and `creditsMax`. `creditsMax` is what is held. The job is charged for the narration's real length, never above that, and the rest comes back. Compare `creditsMax` with the available credits from `get_account`.
3. Stop until the user says to spend the credits.
4. `create_video` with the quote id and a new `idempotencyKey` of at least 8 characters. Reuse that same key if the call times out, so only one video is made.
5. Poll `get_video` with the job id about every 20 seconds until status is `succeeded`, `failed`, or `cancelled`. A video usually takes a few minutes. Report status and percent now and then. Do not start a second video while you wait.
6. When status is `succeeded` and `hasRenderedMedia` is true, call `get_video_link` and give the user the `url`. The link lasts at most 10 minutes. Call `get_video_link` again for a fresh one. A new video does not need `export_video`.
7. On `failed` or `cancelled`, tell the user the error code and message. Held credits are returned.

`export_video` is only for a project that was edited in the studio after it was made. It needs an API key with `projects:write`. A key from a signed-in app does not have that scope: on `FORBIDDEN`, tell the user instead of retrying. Poll `get_export` and use its `url` when status is `succeeded`.

If the user wants a YouTube thumbnail and `generate_thumbnail` is in your tool list, call it with the video's title and its `projectId`. It uses one of the plan's monthly AI thumbnails, or 4 credits: tell them that and wait for a yes. Poll `get_thumbnail` and give them `result.url`, a JPEG link that lasts at most 10 minutes.

## What a video costs

These figures are the published rates (65 credits plus about 3.7 a minute, and 7 a minute past 15 minutes). `create_quote` is the price that will be charged; use it, not a guess.

- Every video starts at 65 credits. One minute is 69, nine minutes is 98, ten minutes is 102, and fifteen minutes is 120. A clip of a few seconds is still about 65.
- 100 trial credits cover about one 9-minute video with a standard voice. They do not cover a 10-minute video.
- Say the quote's range before you call `create_video`.

## Done when

The user has a working MP4 url, or a clear reason the video was not made (not enough credits, they declined the quote, or the job failed and the credits came back). Projects are deleted 7 days after the last render, so tell them to download within that time.
