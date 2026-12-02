#!/bin/sh
# Claude Code. Add --scope user to use the server in every project.
# Replace sf_YOUR_API_KEY. The header value is the word Bearer, a space, and the key.
claude mcp add --transport http sceneflux https://sceneflux.ai/mcp \
  --header "Authorization: Bearer sf_YOUR_API_KEY"
