# Copyright 2026 James Trefry
# SPDX-License-Identifier: MIT

FROM debian:bookworm-slim

COPY tiny_api /usr/local/bin/tiny_api

ENV PORT=8080
ENV DATA_DIR=/tmp/data

EXPOSE 8080

ENTRYPOINT ["/usr/local/bin/tiny_api"]
