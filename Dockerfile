FROM --platform=$BUILDPLATFORM golang:1.27.4-trixie@sha256:b54b2639de8c1bfe538ec5ffc45f29b1932235ac5f6d63c059853646677112d9 AS builder
ARG TARGETOS TARGETARCH

WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download && go mod verify
COPY . .
RUN CGO_ENABLED=0 GOOS=$TARGETOS GOARCH=$TARGETARCH go build -trimpath -ldflags="-s -w" -o /out/simplemusicserver . && mkdir -p /out/data

FROM litestream/litestream:0.5.20@sha256:476fc859510fdf28362ba41919ac43e74d3a60ece4adba7db188d0e1f534587e AS litestream

FROM gcr.io/distroless/static-debian13:nonroot@sha256:18f4cc26c9ffa7f20a359298be7deadac5c607c8e03a02b8119f1a5fc2f82c99

COPY --from=builder /out/simplemusicserver /app/simplemusicserver
COPY --from=builder /src/assets /app/assets
COPY --from=builder --chown=nonroot:nonroot /out/data /data
COPY --from=litestream /usr/local/bin/litestream /usr/local/bin/litestream
COPY litestream.yml /etc/litestream.yml

USER nonroot:nonroot
WORKDIR /app
VOLUME /data
EXPOSE 8000

ENTRYPOINT ["/usr/local/bin/litestream", "replicate", "-restore-if-db-not-exists", "-exec", "/app/simplemusicserver -cfg /config/config.toml -addr :8000"]
