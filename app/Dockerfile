# Multi-stage build: compilers and source never reach the runtime image.
# In an air-gapped setup both base images would come from an internal,
# pre-scanned mirror (e.g. registry.internal/golang) pinned by digest.
# Build stage runs on the CI machine's own architecture and cross-compiles for the
# target (amd64/arm64): fast, no CPU emulation needed.
FROM --platform=$BUILDPLATFORM golang:1.27.5-alpine AS build
WORKDIR /src
COPY go.mod ./
RUN go mod download
COPY . .
ARG VERSION=dev
ARG TARGETOS TARGETARCH
RUN CGO_ENABLED=0 GOOS=$TARGETOS GOARCH=$TARGETARCH go build -trimpath -ldflags "-s -w -X main.version=${VERSION}" -o /out/parts-api .

# Distroless: no shell, no package manager, runs as non-root.
FROM gcr.io/distroless/static-debian12:nonroot
COPY --from=build /out/parts-api /parts-api
# Numeric UID (= "nonroot" in distroless) so Kubernetes can verify runAsNonRoot.
USER 65532:65532
EXPOSE 8080
ENTRYPOINT ["/parts-api"]
