# Copyright 2026 James Trefry
# SPDX-License-Identifier: MIT

# Cloud Run image for an API built on this framework. Build the API's x86-64
# Linux binary, copy it next to this file, then:
#   docker build --platform linux/amd64 --build-arg BINARY=my_api -t my-api .

FROM debian:bookworm-slim

ARG BINARY=app
COPY ${BINARY} /usr/local/bin/app

# Cloud Run reaches the container over its network and terminates HTTPS.
ENV BIND_ADDRESS=0.0.0.0
ENV PORT=8080
ENV DATA_DIR=/tmp/data

# Run as an unprivileged user, not root.
USER 65532:65532

EXPOSE 8080

ENTRYPOINT ["/usr/local/bin/app"]
