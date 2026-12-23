IMAGE_REPO=localhost/isodevenv/editor-images
IMAGE_TAG=$(IMAGE_REPO)/zed-editor:latest
ZED_VERSION=1.19.2

.PHONY: all all-before all-after

all: all-before all-after

build:
	podman build \
		--build-arg ZED_VERSION=$(ZED_VERSION) \
		-t $(IMAGE_TAG) \
		.
