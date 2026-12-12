# Multi-stage build: compilers and source never reach the runtime image.
# In an air-gapped setup both base images would come from an internal,
# pre-scanned mirror (e.g. registry.internal/golang) pinned by digest.
FROM golang:1.27.5-alpine AS build
WORKDIR /src
COPY go.mod ./
RUN go mod download
COPY . .
ARG VERSION=dev
RUN CGO_ENABLED=0 go build -trimpath -ldflags "-s -w -X main.version=${VERSION}" -o /out/parts-api .

# Distroless: no shell, no package manager, runs as non-root.
FROM gcr.io/distroless/static-debian12:nonroot
COPY --from=build /out/parts-api /parts-api
USER nonroot:nonroot
EXPOSE 8080
ENTRYPOINT ["/parts-api"]
