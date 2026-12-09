#!/bin/sh
set -eu
PHX_SERVER=false /app/bin/nerdminerrace eval "Nerdminerrace.Release.migrate()"
exec /app/bin/nerdminerrace start
