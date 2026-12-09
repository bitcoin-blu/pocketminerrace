FROM hexpm/elixir:1.18.4-erlang-27.3.4.16-debian-bookworm-20260824-slim AS build

RUN apt-get update && apt-get install -y --no-install-recommends build-essential git ca-certificates \
  && rm -rf /var/lib/apt/lists/*

WORKDIR /app
ENV MIX_ENV=prod
ENV ERL_FLAGS="+JMsingle true"

RUN mix local.hex --force && mix local.rebar --force

COPY mix.exs mix.lock ./
RUN mix deps.get --only prod
COPY config config
COPY lib lib
COPY priv priv
COPY assets assets
RUN mix compile
RUN mix assets.setup
RUN mix assets.deploy
RUN mix release

FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends libstdc++6 openssl libncurses6 ca-certificates \
  && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY --from=build /app/_build/prod/rel/nerdminerrace ./
COPY rel/entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

ENV PHX_SERVER=true
ENV PORT=4000
ENV LANG=C.UTF-8
ENV ELIXIR_ERL_OPTIONS="+fnu"
EXPOSE 4000
ENTRYPOINT ["/entrypoint.sh"]
